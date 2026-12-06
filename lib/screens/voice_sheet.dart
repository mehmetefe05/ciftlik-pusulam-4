import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Sesli kayıt: "12 numaralı hayvana bugün 5 kilo arpa verildi"
/// veya "12 numaralı hayvan 480 kilo geldi". Kayıt yapılmadan önce her zaman onay istenir.
Future<void> showVoiceSheet(BuildContext context) =>
    showAppSheet<void>(context, title: 'Sesle Hızlı Kayıt', builder: (_) => const _VoiceSheet());

enum _Kind { feeding, weighing, unknown }

class _Parsed {
  final _Kind kind;
  final Animal? animal;
  final Feed? feed;
  final double? kg;
  final String problem;
  const _Parsed(this.kind, {this.animal, this.feed, this.kg, this.problem = ''});
}

const _wordNumbers = {
  'bir': 1, 'iki': 2, 'üç': 3, 'dört': 4, 'beş': 5, 'altı': 6, 'yedi': 7, 'sekiz': 8, 'dokuz': 9, 'on': 10,
  'onbeş': 15, 'yirmi': 20, 'otuz': 30, 'kırk': 40, 'elli': 50, 'altmış': 60, 'yetmiş': 70, 'seksen': 80, 'doksan': 90, 'yüz': 100,
};

String _lowerTr(String s) => s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

_Parsed parseVoice(AppStore s, String text) {
  var t = _lowerTr(text);
  _wordNumbers.forEach((w, n) => t = t.replaceAll(RegExp('(?<![a-zçğıöşü])$w(?![a-zçğıöşü])'), '$n'));

  // Hayvan: tam küpe no ya da "12 numaralı / 12 nolu"
  Animal? animal;
  final full = RegExp(r'tr[\s-]*(\d+)[\s-]*(\d+)').firstMatch(t);
  if (full != null) {
    animal = s.animalByTag('TR-${full.group(1)}-${full.group(2)}');
  }
  if (animal == null) {
    final short = RegExp(r"(\d+)\s*(numaral[ıi]|nolu|no'?lu|numara|no)").firstMatch(t);
    if (short != null) animal = s.animalByShortNumber(short.group(1)!);
  }

  // Miktar
  final kgMatch = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kilo|kg|kilogram)').firstMatch(t);
  final kg = kgMatch == null ? null : parseNum(kgMatch.group(1));

  // Yem adı
  Feed? feed;
  for (final f in s.feeds) {
    final first = _lowerTr(f.name).split(' ').first;
    if (t.contains(first)) {
      feed = f;
      break;
    }
  }

  final isWeighing = RegExp(r'(geldi|tart[ıi]|a[gğ][ıi]rl[ıi])').hasMatch(t) && feed == null;
  if (animal == null) return const _Parsed(_Kind.unknown, problem: 'Hangi hayvan olduğunu anlayamadım. Küpe numarasını söyleyin.');
  if (kg == null || kg <= 0) return _Parsed(_Kind.unknown, animal: animal, problem: 'Miktarı anlayamadım. "… kilo" diye söyleyin.');
  if (isWeighing) return _Parsed(_Kind.weighing, animal: animal, kg: kg);
  if (feed == null) return _Parsed(_Kind.unknown, animal: animal, kg: kg, problem: 'Hangi yem olduğunu anlayamadım.');
  return _Parsed(_Kind.feeding, animal: animal, feed: feed, kg: kg);
}

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet();

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  final _speech = SpeechToText();
  final _text = TextEditingController();
  bool _available = false;
  bool _listening = false;
  bool _initDone = false;
  bool _saved = false;
  String _savedText = '';
  _Parsed? _parsed;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() => _listening = false);
            _evaluate();
          }
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
    } catch (_) {
      _available = false;
    }
    if (mounted) setState(() => _initDone = true);
  }

  @override
  void dispose() {
    _speech.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _listen() async {
    setState(() {
      _listening = true;
      _parsed = null;
      _text.clear();
    });
    await _speech.listen(
      localeId: 'tr_TR',
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
      onResult: (SpeechRecognitionResult r) {
        if (!mounted) return;
        setState(() => _text.text = r.recognizedWords);
        if (r.finalResult) _evaluate();
      },
    );
  }

  Future<void> _stop() async {
    await _speech.stop();
    if (mounted) setState(() => _listening = false);
    _evaluate();
  }

  void _evaluate() {
    if (_text.text.trim().isEmpty) return;
    setState(() => _parsed = parseVoice(StoreScope.read(context), _text.text));
  }

  Future<void> _confirm() async {
    final p = _parsed!;
    final s = StoreScope.read(context);
    if (p.kind == _Kind.feeding) {
      await s.feedSingle(p.animal!, p.feed!, p.kg!);
      _savedText = '${p.animal!.tag}: ${fmtKg(p.kg!)} ${p.feed!.name.toLowerCase()} kaydedildi, stoktan düşüldü.';
    } else if (p.kind == _Kind.weighing) {
      await s.addWeighing(p.animal!.id!, toIso(today()), p.kg!, note: 'Sesli kayıt');
      _savedText = '${p.animal!.tag}: ${fmtKg(p.kg!)} tartım kaydedildi.';
    }
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_saved) {
      return Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle),
            child: const Icon(Icons.check, color: C.cream, size: 36),
          ),
          const SizedBox(height: 12),
          const Text('Kaydedildi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(_savedText, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Kapat')),
          ),
        ],
      );
    }

    final p = _parsed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: GestureDetector(
            onTap: !_available ? null : (_listening ? _stop : _listen),
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(color: _listening ? C.red : C.leafBg, shape: BoxShape.circle),
              child: Center(child: AppIcon(Ic.mic, size: 42, color: _listening ? Colors.white : C.green, stroke: 2)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          !_initDone
              ? 'Hazırlanıyor…'
              : !_available
                  ? 'Bu telefonda konuşma tanıma kullanılamıyor. Cümleyi aşağıya yazabilirsiniz.'
                  : _listening
                      ? 'Dinliyorum… Bitince durmak için dokunun.'
                      : 'Konuşmak için mikrofona dokunun.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Örnek: "12 numaralı hayvana 5 kilo arpa verildi" veya "12 numaralı hayvan 480 kilo geldi"',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: C.muted),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          minLines: 1,
          maxLines: 3,
          onSubmitted: (_) => _evaluate(),
          decoration: InputDecoration(
            hintText: 'Duyulan cümle (düzeltebilirsiniz)',
            suffixIcon: IconButton(tooltip: 'Anla', icon: const Icon(Icons.arrow_forward), onPressed: _evaluate),
          ),
        ),
        if (p != null) ...[
          const SizedBox(height: 14),
          if (p.kind == _Kind.unknown)
            InfoBanner(p.problem, kind: BannerKind.error, icon: Ic.warn)
          else ...[
            const Text('Şu kayıt oluşturulacak:', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _box('Hayvan', p.animal!.tag, C.leafBg, C.green)),
                const SizedBox(width: 8),
                Expanded(
                  child: _box(p.kind == _Kind.feeding ? 'Yem' : 'İşlem', p.kind == _Kind.feeding ? p.feed!.name : 'Tartım', C.brownBg, C.brown),
                ),
                const SizedBox(width: 8),
                Expanded(child: _box('Miktar', fmtKg(p.kg!), C.blueBg, C.blue)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: () => setState(() => _parsed = null), child: const Text('İptal')),
                ),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: _confirm, child: const Text('Onayla'))),
              ],
            ),
          ],
        ],
      ],
    );
  }

  Widget _box(String label, String value, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(value, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}
