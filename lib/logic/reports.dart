// Raporlar: çiftlik raporu (PDF), bütün kayıtlar (Excel) ve küpe etiketleri (QR, PDF).
// Hepsi telefonda üretilir ve paylaşım menüsüyle gönderilir (WhatsApp, e-posta, Drive, yazdır…).
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/models.dart';
import '../data/reproduction.dart';
import '../data/store.dart';
import 'format.dart';
import 'i18n.dart';

class Reports {
  static pw.ThemeData? _theme;

  static Future<pw.ThemeData> _pdfTheme() async {
    if (_theme != null) return _theme!;
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    return _theme = pw.ThemeData.withFont(base: regular, bold: bold);
  }

  static Future<void> _share(List<int> bytes, String name, String mime) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mime)], subject: name));
  }

  static String _farm(AppStore s) => s.farmerName.isEmpty ? t('Çiftlik Pusulam') : s.farmerName;

  static pw.Widget _header(AppStore s, String title) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF2F5233))),
          pw.Text('${_farm(s)} · ${fmtDate(today())}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.SizedBox(height: 8),
        ],
      );

  static pw.Widget _section(String title) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 12, bottom: 4),
        child: pw.Text(title, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      );

  static pw.Widget _table(List<String> headers, List<List<String>> rows) => pw.TableHelper.fromTextArray(
        headers: headers,
        data: rows,
        headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF2F5233)),
        cellStyle: const pw.TextStyle(fontSize: 8.5),
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF6F1E7)),
      );

  static String _age(Animal a) {
    if (a.birthDate == null || a.birthDate!.isEmpty) return '—';
    final m = daysBetween(fromIso(a.birthDate!), today()) / 30.4375;
    return m < 24 ? tf('{n} aylık', {'n': m.floor()}) : tf('{n} yaş', {'n': (m / 12).floor()});
  }

  static String _reproText(AppStore s, Animal a) {
    if (a.sex != 'Dişi') return '';
    final r = s.reproInfo(a);
    return switch (r.state) {
      ReproState.pregnant => r.expectedBirth == null ? t('Gebe') : tf('Gebe, doğum ~{d}', {'d': fmtDate(r.expectedBirth!)}),
      ReproState.inseminated => tf('Tohumlandı {d}', {'d': r.insemination == null ? '—' : fmtDate(r.insemination!)}),
      ReproState.postpartum => t('Doğum sonrası'),
      ReproState.open => t('Boş'),
      ReproState.young => t('Genç'),
    };
  }

  /// Çiftlik raporu: özet, hayvan listesi, bekleyen aşılar, arınma süreleri, üreme durumu, son 12 ay kâr/zarar.
  static Future<void> farmReport(AppStore s) async {
    final doc = pw.Document(theme: await _pdfTheme(), title: t('Çiftlik raporu'), author: _farm(s));
    final active = s.activeAnimals;
    final p = s.profitFor(today().subtract(const Duration(days: 364)), today());
    final females = active.where((a) => a.sex == 'Dişi').toList();
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('${t('Çiftlik Pusulam ile hazırlandı')} · ${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
      ),
      build: (ctx) => [
        _header(s, t('Çiftlik raporu')),
        _section(t('Özet')),
        _table([t('Tür'), t('Aktif'), t('Dişi'), t('Erkek')], [
          for (final sp in Species.all)
            if (active.any((a) => a.species == sp))
              [
                Species.label(sp),
                '${active.where((a) => a.species == sp).length}',
                '${active.where((a) => a.species == sp && a.sex == 'Dişi').length}',
                '${active.where((a) => a.species == sp && a.sex != 'Dişi').length}',
              ],
        ]),
        _section(t('Son 12 ay kâr / zarar')),
        _table([t('Kalem'), t('Tutar')], [
          [t('Hayvan satışı / kesim'), fmtMoney(p.sales)],
          [t('Süt geliri'), fmtMoney(p.milk)],
          [t('Hayvan alımı'), fmtMoney(p.purchases)],
          [p.feedEstimated > 0.5 ? t('Yem (kısmen tahmini)') : t('Yem'), fmtMoney(p.feed)],
          [t('Veteriner, aşı, ilaç'), fmtMoney(p.vet)],
          [t('Diğer giderler'), fmtMoney(p.other + p.slaughterFees)],
          [t('Net'), fmtSignedMoney(p.net)],
        ]),
        _section(tf('Hayvan listesi ({n})', {'n': active.length})),
        _table([t('Küpe'), t('Tür'), t('Irk'), t('Cinsiyet'), t('Yaş'), t('Grup'), t('Son kilo'), t('Üreme')], [
          for (final a in active)
            [
              a.label,
              Species.label(a.species),
              a.breed.isEmpty ? '—' : a.breed,
              t(a.sex),
              _age(a),
              a.groupName,
              s.lastWeight(a) == null ? '—' : fmtKg(s.lastWeight(a)!),
              _reproText(s, a),
            ],
        ]),
        if (s.pendingVaccines.isNotEmpty) ...[
          _section(t('Bekleyen aşılar')),
          _table([t('Tarih'), t('Küpe'), t('Aşı')], [
            for (final h in s.pendingVaccines) [fmtIsoDate(h.date), s.animalById(h.animalId)?.tag ?? '', h.name],
          ]),
        ],
        if (s.activeWithdrawals.isNotEmpty) ...[
          _section(t('İlaç arınma süresindeki hayvanlar')),
          _table([t('Küpe'), t('İlaç / tedavi'), t('Arınma'), t('Bitiş')], [
            for (final h in s.activeWithdrawals)
              [s.animalById(h.animalId)?.tag ?? '', h.treatment.isEmpty ? h.name : h.treatment, t(h.withdrawalType), fmtIsoDate(h.withdrawalEnd)],
          ]),
        ],
        if (females.isNotEmpty) ...[
          _section(t('Üreme durumu')),
          _table([t('Küpe'), t('Durum'), t('Son doğum'), t('Doğum sayısı')], [
            for (final a in females) [a.tag, _reproText(s, a), fmtIsoDate(a.calvingDate), '${a.parity ?? 0}'],
          ]),
        ],
      ],
    ));
    await _share(await doc.save(), 'ciftlik-raporu-${toIso(today())}.pdf', 'application/pdf');
  }

  /// Tek hayvanın karnesi: kimlik, tartımlar, sağlık, üreme, maliyet.
  static Future<void> animalCard(AppStore s, Animal a) async {
    final doc = pw.Document(theme: await _pdfTheme(), title: a.tag, author: _farm(s));
    final ws = s.weighingsOf(a.id!);
    final hs = s.healthOf(a.id!);
    final rs = s.reproOf(a.id!);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) => [
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(child: _header(s, tf('Hayvan karnesi: {tag}', {'tag': a.label}))),
          pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: a.tag, width: 64, height: 64),
        ]),
        _table([t('Bilgi'), t('Değer')], [
          [t('Tür'), Species.label(a.species)],
          [t('Irk'), a.breed.isEmpty ? '—' : a.breed],
          [t('Cinsiyet'), t(a.sex)],
          [t('Doğum tarihi'), fmtIsoDate(a.birthDate)],
          [t('Yaş'), _age(a)],
          [t('Ana küpe'), a.motherTag.isEmpty ? '—' : a.motherTag],
          [t('Çiftliğe giriş'), fmtIsoDate(a.entryDate)],
          [t('Grup'), a.groupName],
          [t('Amaç'), Purpose.label(a.purpose)],
          [t('Durum'), AnimalStatus.label(a.status)],
          if (a.sex == 'Dişi') [t('Üreme'), _reproText(s, a)],
        ]),
        if (ws.isNotEmpty) ...[
          _section(t('Tartımlar')),
          _table([t('Tarih'), t('Kilo'), t('Not')], [for (final w in ws) [fmtIsoDate(w.date), fmtKg(w.kg), w.note]]),
        ],
        if (hs.isNotEmpty) ...[
          _section(t('Sağlık kayıtları')),
          _table([t('Tarih'), t('Tür'), t('Ad / teşhis'), t('Tedavi'), t('Arınma bitişi')], [
            for (final h in hs) [fmtIsoDate(h.date), HealthType.label(h.type), h.name, h.treatment, fmtIsoDate(h.withdrawalEnd)],
          ]),
        ],
        if (rs.isNotEmpty) ...[
          _section(t('Üreme kayıtları')),
          _table([t('Tarih'), t('Olay'), t('Sonuç'), t('Boğa / sperma')], [
            for (final e in rs) [fmtIsoDate(e.date), ReproType.label(e.type), e.result, e.sire],
          ]),
        ],
      ],
    ));
    await _share(await doc.save(), 'hayvan-${a.tag.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.pdf', 'application/pdf');
  }

  /// Küpe etiketleri: her hayvan için QR kod (küpe numarası) + küpe, tür/ırk, grup. A4'e 3×8 etiket.
  static Future<void> qrLabels(AppStore s, List<Animal> list) async {
    final doc = pw.Document(theme: await _pdfTheme(), title: t('Küpe etiketleri'));
    const perPage = 24;
    for (var start = 0; start < list.length; start += perPage) {
      final page = list.sublist(start, (start + perPage).clamp(0, list.length));
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(18),
        build: (ctx) => pw.Wrap(
          children: [
            for (final a in page)
              pw.Container(
                width: 181,
                height: 96,
                margin: const pw.EdgeInsets.all(1.5),
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey500, width: 0.5)),
                child: pw.Row(children: [
                  pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: a.tag, width: 62, height: 62),
                  pw.SizedBox(width: 6),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: [
                        pw.Text(a.tag, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                        if (a.name.trim().isNotEmpty) pw.Text(a.name.trim(), style: const pw.TextStyle(fontSize: 9)),
                        pw.Text('${Species.label(a.species)}${a.breed.isEmpty ? '' : ' · ${a.breed}'}', style: const pw.TextStyle(fontSize: 7.5)),
                        pw.Text(a.groupName, style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                      ],
                    ),
                  ),
                ]),
              ),
          ],
        ),
      ));
    }
    await _share(await doc.save(), 'kupe-etiketleri-${toIso(today())}.pdf', 'application/pdf');
  }

  /// Bütün kayıtlar tek Excel dosyasında (her kayıt türü ayrı sayfa).
  static Future<void> excelExport(AppStore s) async {
    final x = Excel.createExcel();
    final first = x.getDefaultSheet();
    CellValue c(Object? v) {
      if (v == null) return TextCellValue('');
      if (v is int) return IntCellValue(v);
      if (v is double) return DoubleCellValue((v * 100).round() / 100);
      return TextCellValue('$v');
    }

    void sheet(String name, List<String> headers, List<List<Object?>> rows) {
      final sh = x[name];
      sh.appendRow([for (final h in headers) TextCellValue(h)]);
      for (final r in rows) {
        sh.appendRow([for (final v in r) c(v)]);
      }
    }

    String tagOf(int id) => s.animalById(id)?.tag ?? '';
    sheet(t('Hayvanlar'), [
      t('Küpe'), t('Adı'), t('Tür'), t('Irk'), t('Cinsiyet'), t('Doğum tarihi'), t('Giriş tarihi'), t('Giriş kilosu'), t('Alış fiyatı'),
      t('Grup'), t('Ana küpe'), t('Amaç'), t('Durum'), t('Çıkış tarihi'), t('Son kilo'), t('Notlar'),
    ], [
      for (final a in s.animals)
        [
          a.tag, a.name, Species.label(a.species), a.breed, t(a.sex), a.birthDate ?? '', a.entryDate, a.entryWeight, a.buyPrice,
          a.groupName, a.motherTag, Purpose.label(a.purpose), AnimalStatus.label(a.status), a.exitDate ?? '', s.lastWeight(a), a.notes,
        ],
    ]);
    sheet(t('Tartımlar'), [t('Küpe'), t('Tarih'), t('Kilo'), t('Not')], [
      for (final w in s.weighings) [tagOf(w.animalId), w.date, w.kg, w.note],
    ]);
    sheet(t('Sağlık'), [t('Küpe'), t('Tarih'), t('Tür'), t('Ad / teşhis'), t('Tedavi'), t('Yapıldı'), t('Arınma bitişi'), t('Masraf')], [
      for (final h in s.health)
        [tagOf(h.animalId), h.date, HealthType.label(h.type), h.name, h.treatment, h.done ? t('Evet') : '', h.withdrawalEnd ?? '', h.cost],
    ]);
    sheet(t('Üreme'), [t('Küpe'), t('Tarih'), t('Olay'), t('Sonuç'), t('Boğa / sperma'), t('Uygulayan'), t('Yavru'), t('Not')], [
      for (final e in s.repro) [tagOf(e.animalId), e.date, ReproType.label(e.type), e.result, e.sire, e.technician, e.offspring, e.note],
    ]);
    sheet(t('Süt'), [t('Tarih'), t('Küpe / grup'), t('Tür'), t('Sağım'), t('Litre')], [
      for (final m in s.milk) [m.date, m.animalId == null ? m.groupName : tagOf(m.animalId!), Species.label(m.species), t(m.session), m.liters],
    ]);
    sheet(t('Yemleme'), [t('Tarih'), t('Grup'), t('Küpe'), t('Yem'), t('Kg'), t('Tutar')], [
      for (final l in s.feedLogs) [l.date, l.groupName, l.animalId == null ? '' : tagOf(l.animalId!), s.feedById(l.feedId)?.name ?? '', l.kg, l.cost],
    ]);
    sheet(t('Giderler'), [t('Küpe'), t('Tarih'), t('Kategori'), t('Tutar')], [
      for (final e in s.expenses) [tagOf(e.animalId), e.date, t(e.category), e.amount],
    ]);
    if (first != null) x.delete(first);
    final bytes = x.encode();
    if (bytes == null) throw StateError('excel');
    await _share(bytes, 'ciftlik-kayitlari-${toIso(today())}.xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  }
}
