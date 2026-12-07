// Üreme durumu: hayvan kartındaki bilgiler ve üreme kayıtlarından gebelik, beklenen doğum,
// kızgınlık, gebelik kontrolü ve kuruya çıkarma tarihlerini hesaplar.
//
// Süreler türlerin ortalamalarıdır (ırka ve bireye göre birkaç gün oynar):
// kızgınlık döngüsü sığır/manda/keçi ~21, koyun ~17 gün; gebelik sığır ~283, manda ~310, koyun/keçi ~150 gün.
import '../logic/format.dart';
import 'models.dart';
import 'store.dart';

enum ReproState { pregnant, inseminated, postpartum, open, young }

class ReproInfo {
  final ReproState state;
  final DateTime? insemination;
  final DateTime? expectedBirth;
  final int? daysPregnant;
  final DateTime? checkDue; // gebelik kontrolü yapılabilecek tarih
  final DateTime? nextHeat; // beklenen kızgınlık
  final DateTime? dryOff; // kuruya çıkarma tarihi
  final bool driedOff;
  final DateTime? lastBirth;
  final DateTime? readyDate; // doğum sonrası tohumlamaya hazır olacağı tarih
  final int? daysOpen; // doğumdan beri gebe kalmadan geçen gün
  final String sire;
  const ReproInfo({
    required this.state,
    this.insemination,
    this.expectedBirth,
    this.daysPregnant,
    this.checkDue,
    this.nextHeat,
    this.dryOff,
    this.driedOff = false,
    this.lastBirth,
    this.readyDate,
    this.daysOpen,
    this.sire = '',
  });
}

class ReproConst {
  static int cycle(String sp) => sp == 'koyun' ? 17 : 21;
  static int gestation(String sp) => switch (sp) { 'sigir' => 283, 'manda' => 310, _ => 150 };
  static int waiting(String sp) => switch (sp) { 'sigir' => 50, 'manda' => 60, _ => 45 }; // doğum sonrası bekleme
  static int checkAfter(String sp) => 30; // ultrasonla gebelik kontrolü için en erken gün
  static int dryBefore(String sp) => switch (sp) { 'koyun' => 45, _ => 60 };
  static int pubertyMonths(String sp) => switch (sp) { 'sigir' => 13, 'manda' => 20, _ => 7 };
  static int longOpen(String sp) => switch (sp) { 'sigir' => 120, 'manda' => 150, _ => 90 };
}

extension Reproduction on AppStore {
  bool canBreed(Animal a) => a.sex == 'Dişi' && a.isActive;

  ReproInfo reproInfo(Animal a) {
    final sp = a.species;
    final now = today();
    final ev = reproOf(a.id!)..sort((x, y) => x.date.compareTo(y.date));
    final lastBirth = a.calvingDate == null ? null : fromIso(a.calvingDate!);
    final ins = a.inseminationDate == null ? null : fromIso(a.inseminationDate!);
    String sire = '';
    if (ins != null) {
      final e = ev.where((e) => e.type == ReproType.insemination && e.date == a.inseminationDate).toList();
      if (e.isNotEmpty) sire = e.last.sire;
    }
    DateTime? expected = ins?.add(Duration(days: ReproConst.gestation(sp)));
    DateTime? dry = expected?.subtract(Duration(days: ReproConst.dryBefore(sp)));
    final dried = ins != null && ev.any((e) => e.type == ReproType.dryOff && e.date.compareTo(a.inseminationDate!) >= 0);

    // Son kızgınlıktan sonraki beklenen kızgınlık (bugünden sonraki ilk döngü)
    DateTime? heatFrom(DateTime start) {
      var d = start;
      final c = ReproConst.cycle(sp);
      while (!d.isAfter(now.subtract(const Duration(days: 2)))) {
        d = d.add(Duration(days: c));
      }
      return d;
    }

    if (a.pregnant == true) {
      return ReproInfo(
        state: ReproState.pregnant,
        insemination: ins,
        expectedBirth: expected,
        daysPregnant: ins == null ? null : daysBetween(ins, now),
        dryOff: (sp == 'sigir' || sp == 'manda' || a.purpose == Purpose.sut) ? dry : null,
        driedOff: dried,
        lastBirth: lastBirth,
        sire: sire,
      );
    }
    if (ins != null && a.pregnant == null) {
      return ReproInfo(
        state: ReproState.inseminated,
        insemination: ins,
        expectedBirth: expected,
        daysPregnant: daysBetween(ins, now),
        checkDue: ins.add(Duration(days: ReproConst.checkAfter(sp))),
        nextHeat: heatFrom(ins),
        lastBirth: lastBirth,
        sire: sire,
      );
    }
    final daysOpen = lastBirth == null ? null : daysBetween(lastBirth, now);
    if (lastBirth != null && daysOpen! < ReproConst.waiting(sp)) {
      return ReproInfo(
        state: ReproState.postpartum,
        lastBirth: lastBirth,
        readyDate: lastBirth.add(Duration(days: ReproConst.waiting(sp))),
        daysOpen: daysOpen,
      );
    }
    final ageM = a.birthDate == null ? null : daysBetween(fromIso(a.birthDate!), now) / 30.4375;
    if ((a.parity ?? 0) == 0 && lastBirth == null && ageM != null && ageM < ReproConst.pubertyMonths(sp)) {
      return const ReproInfo(state: ReproState.young);
    }
    final heats = ev.where((e) => e.type == ReproType.heat).toList();
    return ReproInfo(
      state: ReproState.open,
      lastBirth: lastBirth,
      daysOpen: daysOpen,
      nextHeat: heats.isEmpty ? null : heatFrom(fromIso(heats.last.date)),
    );
  }

  /// Aktif dişiler (üreme yaşında olmayanlar dahil).
  List<Animal> get breedingFemales => activeAnimals.where(canBreed).toList();

  /// Son 12 ayda yapılan gebelik kontrollerinde gebe çıkma oranı (0–1). Kontrol yoksa null.
  double? pregnancyCheckRate() {
    final since = toIso(today().subtract(const Duration(days: 365)));
    final checks = repro.where((e) => e.type == ReproType.check && e.date.compareTo(since) >= 0).toList();
    if (checks.isEmpty) return null;
    return checks.where((e) => e.result == 'gebe').length / checks.length;
  }

  /// Ana ekran uyarıları: (Türkçe anahtar, sayı).
  List<(String, int)> reproAlerts() {
    var births = 0, checks = 0, dry = 0;
    final now = today();
    for (final a in breedingFemales) {
      final r = reproInfo(a);
      if (r.expectedBirth != null && r.state == ReproState.pregnant && daysBetween(now, r.expectedBirth!) <= 7) births++;
      if (r.state == ReproState.inseminated && r.checkDue != null && !r.checkDue!.isAfter(now)) checks++;
      if (r.dryOff != null && !r.driedOff && daysBetween(now, r.dryOff!) <= 7) dry++;
    }
    return [
      if (births > 0) ('{n} hayvanın doğumu 7 gün içinde', births),
      if (checks > 0) ('{n} hayvanın gebelik kontrolü zamanı geldi', checks),
      if (dry > 0) ('{n} hayvan kuruya çıkarılmalı', dry),
    ];
  }
}
