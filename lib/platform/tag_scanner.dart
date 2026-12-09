// Kamerayla küpe okuma: telefonun kamerasıyla fotoğraf çekilir, yazı ve barkod
// telefonun içinde (internetsiz, ücretsiz) Google ML Kit ile okunur. Görüntü telefondan çıkmaz.
// Okunan numara her zaman onay ekranında gösterilir; kullanıcı düzeltip onaylar.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Karşılaştırma için: büyük harf, harf ve rakam dışındakiler atılır ("TR-06 0001" → "TR060001").
String normTag(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Okunan metinden küpe adaylarını çıkarır (en olası önce).
List<String> tagCandidates(String text, List<String> barcodes) {
  final out = <String>[];
  void add(String v) {
    final n = normTag(v);
    if (n.length >= 3 && !out.contains(n)) out.add(n);
  }

  for (final b in barcodes) {
    add(b);
  }
  final up = text.toUpperCase();
  // Türkiye küpesi: TR + il kodu + numara, araya boşluk/çizgi girebilir
  for (final m in RegExp(r'T\s*R[\s\-.:]*((?:\d[\s\-.]*){4,14})').allMatches(up)) {
    add('TR${m.group(1)!.replaceAll(RegExp(r'\D'), '')}');
  }
  // Diğer harf+rakam ya da uzun rakam dizileri
  for (final m in RegExp(r'\b[A-Z]{0,3}[\s\-]?\d[\d\s\-]{2,14}\d\b').allMatches(up)) {
    add(m.group(0)!);
  }
  return out;
}

/// Adaylar arasında kayıtlı bir hayvanla eşleşeni bulur (tam eşleşme; olmazsa sondaki rakamlar).
Animal? matchAnimal(AppStore s, List<String> candidates, {bool activeOnly = true}) {
  final pool = activeOnly ? s.activeAnimals : s.animals;
  final byNorm = {for (final a in pool) normTag(a.tag): a};
  for (final c in candidates) {
    final a = byNorm[c];
    if (a != null) return a;
  }
  // Küpede "TR 06 00012345", kayıtta "12345" gibi kısaltılmış olabilir: son 4+ rakam tek hayvana uyuyorsa
  for (final c in candidates) {
    final digits = c.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) continue;
    final hits = pool.where((a) {
      final d = normTag(a.tag).replaceAll(RegExp(r'\D'), '');
      return d.length >= 4 && (digits.endsWith(d) || d.endsWith(digits));
    }).toList();
    if (hits.length == 1) return hits.first;
  }
  return null;
}

class ScanResult {
  final String tag; // kullanıcının onayladığı numara
  final Animal? animal; // kayıtlı hayvanla eşleştiyse
  const ScanResult(this.tag, this.animal);
}

/// Kamerayı açar, küpeyi okur ve onay penceresi gösterir. İptal edilirse null.
Future<ScanResult?> scanEarTag(BuildContext context, {bool activeOnly = true}) async {
  final s = StoreScope.read(context);
  XFile? shot;
  try {
    shot = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1600, imageQuality: 90);
  } catch (_) {
    if (context.mounted) showSnack(context, t('Kamera açılamadı.'));
    return null;
  }
  if (shot == null || !context.mounted) return null;

  var candidates = <String>[];
  final input = InputImage.fromFilePath(shot.path);
  final textRec = TextRecognizer(script: TextRecognitionScript.latin);
  final barRec = BarcodeScanner();
  try {
    final results = await Future.wait([textRec.processImage(input), barRec.processImage(input)]);
    final text = (results[0] as RecognizedText).text;
    final codes = [for (final b in results[1] as List<Barcode>) if ((b.rawValue ?? '').isNotEmpty) b.rawValue!];
    candidates = tagCandidates(text, codes);
  } catch (_) {
    // okunamadıysa kullanıcı elle yazar
  } finally {
    await textRec.close();
    await barRec.close();
  }
  if (!context.mounted) return null;
  final match = matchAnimal(s, candidates, activeOnly: activeOnly);
  return showAppSheet<ScanResult>(
    context,
    title: t('Okunan küpe numarası'),
    builder: (_) => _ConfirmScan(
      image: File(shot!.path),
      candidates: candidates,
      initial: match?.tag ?? (candidates.isEmpty ? '' : candidates.first),
      activeOnly: activeOnly,
    ),
  );
}

class _ConfirmScan extends StatefulWidget {
  final File image;
  final List<String> candidates;
  final String initial;
  final bool activeOnly;
  const _ConfirmScan({required this.image, required this.candidates, required this.initial, required this.activeOnly});

  @override
  State<_ConfirmScan> createState() => _ConfirmScanState();
}

class _ConfirmScanState extends State<_ConfirmScan> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final typed = normTag(_ctrl.text);
    final a = typed.isEmpty ? null : matchAnimal(s, [typed], activeOnly: widget.activeOnly);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(height: 120, child: Image.file(widget.image, fit: BoxFit.cover)),
        ),
        const SizedBox(height: 10),
        if (widget.candidates.isEmpty)
          Text(t('Numara okunamadı. Küpeyi silip daha yakından, gölgesiz çekin ya da numarayı elle yazın.'),
              style: const TextStyle(fontSize: 13, color: C.warnInk)),
        Field(label: t('Küpe numarası'), controller: _ctrl, onChanged: (_) => setState(() {})),
        if (widget.candidates.length > 1) ...[
          const SizedBox(height: 6),
          Text(t('Başka okunanlar:'), style: const TextStyle(fontSize: 12, color: C.muted)),
          Wrap(spacing: 6, children: [
            for (final c in widget.candidates.take(5))
              ActionChip(label: Text(c), onPressed: () => setState(() => _ctrl.text = c)),
          ]),
        ],
        const SizedBox(height: 10),
        if (a != null)
          Row(children: [
            IconTile(Ic.forSpecies(a.species), fg: C.green, bg: C.leafBg, box: 40, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(tf('Kayıtlı hayvan: {x}', {'x': a.label}), style: const TextStyle(fontWeight: FontWeight.w800, color: C.green)),
            ),
          ])
        else if (typed.isNotEmpty)
          Text(t('Bu numarayla kayıtlı hayvan yok.'), style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: typed.isEmpty ? null : () => Navigator.of(context).pop(ScanResult(a?.tag ?? _ctrl.text.trim().toUpperCase(), a)),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: Text(t('Onayla')),
        ),
      ],
    );
  }
}

/// Arama kutularının yanına konan kamera düğmesi.
class ScanTagButton extends StatelessWidget {
  final ValueChanged<ScanResult> onResult;
  final bool activeOnly;
  const ScanTagButton({super.key, required this.onResult, this.activeOnly = true});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: t('Küpeyi kamerayla oku'),
        icon: const Icon(Icons.photo_camera_outlined, color: C.green),
        onPressed: () async {
          final r = await scanEarTag(context, activeOnly: activeOnly);
          if (r != null) onResult(r);
        },
      );
}
