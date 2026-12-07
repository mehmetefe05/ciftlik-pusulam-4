// Hayvan kayıtlarını, tartımları, rasyonu ve süt kayıtlarını bir araya getirip tahmin modellerini çalıştırır.
import 'dart:math' as math;

import '../logic/format.dart';
import '../logic/nutrition.dart';
import 'models.dart';
import 'store.dart';

class Reliability {
  final int score; // 0–100
  final List<String> missing; // eksik / varsayılan bilgiler (Türkçe anahtar; ekranda çevrilir)
  final List<Map<String, Object>> missingArgs; // aynı sırada, tf() argümanları
  const Reliability(this.score, this.missing, this.missingArgs);

  /// 'high' | 'medium' | 'low'
  String get level => score >= 75 ? 'high' : (score >= 50 ? 'medium' : 'low');
}

class _Rel {
  var score = 100;
  final missing = <String>[];
  final args = <Map<String, Object>>[];
  void add(int minus, String msg, [Map<String, Object> a = const {}]) {
    score -= minus;
    missing.add(msg);
    args.add(a);
  }

  Reliability done() => Reliability(math.max(0, score), missing, args);
}

class GrowthForecast {
  final BreedRef? breed;
  final double? ageMonths;
  final double? currentKg;
  final String? weighDate;
  final double? expectedAtWeighing; // yaşa göre referans kilo (tartım günündeki yaşa göre)
  final double? expectedNow;
  final double? expectedIn30;
  final double? actualAdg; // son iki tartım arası (yoksa ilk–son)
  final GrowthPrediction? ration; // rasyonun desteklediği
  final RationNutrition? nutrition;
  final double? target;
  final String targetSource; // 'user' | 'slaughter' | 'mature' | ''
  final Reliability reliability;
  final List<String> warnings;

  const GrowthForecast({
    this.breed,
    this.ageMonths,
    this.currentKg,
    this.weighDate,
    this.expectedAtWeighing,
    this.expectedNow,
    this.expectedIn30,
    this.actualAdg,
    this.ration,
    this.nutrition,
    this.target,
    this.targetSource = '',
    required this.reliability,
    this.warnings = const [],
  });

  double? get ratio => currentKg == null || expectedAtWeighing == null || expectedAtWeighing! <= 0 ? null : currentKg! / expectedAtWeighing!;
  GrowthLevel? get level => ratio == null ? null : growthLevel(ratio!);

  /// Sonraki dönem (30 gün) tahmini için kullanılan günlük artış: önce gerçek gidiş, yoksa rasyon.
  double? get adgForProjection => (actualAdg != null && actualAdg! > 0) ? actualAdg : ration?.adg;
  double? get in30 => currentKg == null || adgForProjection == null ? null : currentKg! + adgForProjection! * 30;
  double? get remaining => target == null || currentKg == null ? null : target! - currentKg!;
  double? get percentOfTarget => target == null || currentKg == null || target! <= 0 ? null : currentKg! / target! * 100;
  int? daysToTarget(double? adg) {
    final r = remaining;
    if (r == null || adg == null) return null;
    if (r <= 0) return 0;
    if (adg <= 0.01) return null;
    return (r / adg).ceil();
  }
}

class MilkForecast {
  final bool applicable;
  final BreedRef? breed;
  final int? dim; // laktasyon günü
  final int parity;
  final int? gestDay;
  final double fat, protein;
  final WoodParams? curve;
  final double? expectedToday;
  final double? actual; // son 7 gün ortalaması (yoksa 30 gün)
  final double? next30; // önümüzdeki 30 gün tahmini toplam
  final double? lactationTotal;
  final MilkSupport? support;
  final RationNutrition? nutrition;
  final bool dryPeriod;
  final double? individualFactor; // gerçek / beklenen
  final Reliability reliability;
  final List<String> warnings;
  final Map<int, double> actualByDim; // laktasyon günü -> o haftanın ortalama günlük sütü

  const MilkForecast({
    required this.applicable,
    this.breed,
    this.dim,
    this.parity = 2,
    this.gestDay,
    this.fat = 3.8,
    this.protein = 3.3,
    this.curve,
    this.expectedToday,
    this.actual,
    this.next30,
    this.lactationTotal,
    this.support,
    this.nutrition,
    this.dryPeriod = false,
    this.individualFactor,
    required this.reliability,
    this.warnings = const [],
    this.actualByDim = const {},
  });

  double? get diff => actual == null || expectedToday == null ? null : actual! - expectedToday!;
  double? get ratio => actual == null || expectedToday == null || expectedToday! <= 0 ? null : actual! / expectedToday!;
  TargetStatus? get status => ratio == null ? null : targetStatus(ratio!);
}

extension Predictions on AppStore {
  /// Grubun hayvan başı günlük rasyonunun besin değerleri.
  RationNutrition rationNutritionOf(String group) {
    final lines = <RationLine>[];
    for (final r in rationOf(group)) {
      final f = feedById(r.feedId);
      if (f == null) continue;
      lines.add(RationLine(name: f.name, kgAsFed: r.kgPerHead, dm: f.dm, cp: f.cp, me: f.me, ndf: f.ndf));
    }
    return rationNutrition(lines);
  }

  void _rationNotes(_Rel rel, RationNutrition n, {int unknownMinus = 15}) {
    if (n.unknownFeeds.isNotEmpty) {
      rel.add(unknownMinus, 'Besin değeri bilinmeyen yemler hesaba katılmadı: {list}. Yem ekranından değerlerini girin.',
          {'list': n.unknownFeeds.join(', ')});
    }
    if (n.tableFeeds.isNotEmpty) {
      rel.add(5, 'Tablo ortalaması kullanılan yemler: {list}. Yem analiziniz veya etiket değeriniz varsa Yem ekranından girin.',
          {'list': n.tableFeeds.join(', ')});
    }
  }

  GrowthForecast growthForecast(Animal a) {
    final rel = _Rel();
    final breed = matchBreed(a.species, a.breed);
    if (breed == null) {
      rel.add(25, 'Irk referansı yok (ırk boş, tanınmadı veya melez). Yaşa göre değerlendirme yapılmadı; sadece gerçek kilo artışı gösteriliyor.');
    } else if (!breed.verified) {
      rel.add(15, '{breed} için ağırlık değerleri kaynakla doğrulanmadı (tipik değer); yaşa göre değerlendirme yaklaşık kabul edilmeli.',
          {'breed': breed.name});
    }
    final birth = a.birthDate == null || a.birthDate!.isEmpty ? null : fromIso(a.birthDate!);
    if (birth == null) rel.add(20, 'Doğum tarihi yok: yaşa göre beklenen kilo hesaplanamadı.');
    final ws = weighingsOf(a.id!);
    double? current;
    String? wDate;
    if (ws.isNotEmpty) {
      current = ws.last.kg;
      wDate = ws.last.date;
      final age = daysBetween(fromIso(wDate), today());
      if (age > 45) rel.add(10, 'Son tartım {n} gün önce: güncel kilo eskimiş olabilir.', {'n': age});
    } else if (a.entryWeight != null) {
      current = a.entryWeight;
      wDate = a.entryDate;
      rel.add(15, 'Tartım kaydı yok: giriş ağırlığı kullanıldı.');
    } else {
      rel.add(40, 'Hiç tartım yok: güncel canlı ağırlık bilinmiyor.');
    }

    double? ageAt(DateTime d) => birth == null ? null : daysBetween(birth, d) / 30.4375;
    final ageNow = ageAt(today());
    double? expAtW, expNow, exp30;
    if (breed != null && birth != null) {
      if (wDate != null) expAtW = refWeightAt(breed, a.sex, ageAt(fromIso(wDate)) ?? 0);
      expNow = refWeightAt(breed, a.sex, ageNow!);
      exp30 = refWeightAt(breed, a.sex, ageNow! + 30 / 30.4375);
    }

    // Gerçek günlük artış: son iki tartım (aralık en az 7 gün), yoksa ilk–son.
    double? actualAdg;
    if (ws.length >= 2) {
      final last = ws.last;
      Weighing? prev;
      for (var i = ws.length - 2; i >= 0; i--) {
        if (daysBetween(fromIso(ws[i].date), fromIso(last.date)) >= 7) {
          prev = ws[i];
          break;
        }
      }
      prev ??= ws.first;
      final d = daysBetween(fromIso(prev.date), fromIso(last.date));
      if (d > 0) actualAdg = (last.kg - prev.kg) / d;
    }

    // Hedef kilo
    double? target;
    var src = '';
    if (a.targetWeight != null && a.targetWeight! > 0) {
      target = a.targetWeight;
      src = 'user';
    } else if (breed != null && breed.verified && a.purpose != Purpose.besi) {
      // Kaynaklı ergin ağırlık; besi sonu kilosu işletme kararıdır, kaynaksız tahmin edilmez.
      target = matureOf(breed, a.sex);
      src = 'mature';
    } else {
      rel.add(5, a.purpose == Purpose.besi
          ? 'Besi hedef kilosu girilmemiş: kesim kilosu işletmenin kararıdır; hayvan formuna hedef kilo yazarsanız kalan süre hesaplanır.'
          : 'Hedef kilo bilinmiyor: hayvan formuna hedef kilo yazarsanız kalan süre hesaplanır.');
    }

    // Rasyon
    GrowthPrediction? pred;
    RationNutrition? nut;
    final warnings = <String>[];
    if (a.isActive) {
      nut = rationNutritionOf(a.groupName);
      if (nut.isEmpty) {
        rel.add(25, 'Grubun rasyonu girilmemiş (veya yemlerin besin değeri yok): rasyona göre gelişim hesaplanamadı.');
        nut = null;
      } else {
        _rationNotes(rel, nut);
        if (current != null) {
          pred = predictGrowth(
            species: a.species,
            sex: a.sex,
            bw: current,
            ration: nut,
            breed: breed,
            finalWeight: a.purpose == Purpose.besi ? target : null,
          );
          warnings.addAll(pred.warnings);
        }
      }
    }
    return GrowthForecast(
      breed: breed,
      ageMonths: ageNow,
      currentKg: current,
      weighDate: wDate,
      expectedAtWeighing: expAtW,
      expectedNow: expNow,
      expectedIn30: exp30,
      actualAdg: actualAdg,
      ration: pred,
      nutrition: nut,
      target: target,
      targetSource: src,
      reliability: rel.done(),
      warnings: warnings,
    );
  }

  /// Hayvanın günlük süt kayıtları: tarih -> litre (aynı gündeki sağımlar toplanır).
  Map<String, double> dailyMilkOf(Animal a) {
    final m = <String, double>{};
    for (final r in milk) {
      if (r.animalId == a.id) m[r.date] = (m[r.date] ?? 0) + r.liters;
    }
    return m;
  }

  bool milkApplicable(Animal a) =>
      a.sex == 'Dişi' && (a.purpose == Purpose.sut || a.calvingDate != null || hasMilk(a) || (a.parity ?? 0) > 0);

  MilkForecast milkForecast(Animal a) {
    final rel = _Rel();
    if (!milkApplicable(a)) return MilkForecast(applicable: false, reliability: rel.done());
    final breed = matchBreed(a.species, a.breed);
    final warnings = <String>[];
    if (breed == null || breed.milk == null) {
      rel.add(30, 'Irkın süt verimi referansı yok (ırk boş, tanınmadı, melez veya et ırkı): beklenen laktasyon eğrisi hesaplanamadı.');
    } else if (!breed.verified) {
      rel.add(20, '{breed} için süt verimi kaynakla doğrulanmadı (tipik değer); beklenen süt yaklaşık kabul edilmeli.', {'breed': breed.name});
    }
    int? dim;
    if (a.calvingDate != null && a.calvingDate!.isNotEmpty) {
      dim = daysBetween(fromIso(a.calvingDate!), today());
      if (dim < 0) dim = null;
    }
    if (dim == null) rel.add(35, 'Son doğum tarihi yok: laktasyon günü ve beklenen eğri hesaplanamadı.');
    var parity = a.parity ?? 0;
    if (a.parity == null || a.parity == 0) {
      parity = 2;
      rel.add(10, 'Doğum sayısı girilmemiş: 2. laktasyon varsayıldı.');
    }
    int? gest;
    if (a.pregnant == null) {
      rel.add(5, 'Gebelik durumu bilinmiyor: gebelik etkisi hesaba katılmadı.');
    } else if (a.pregnant == true) {
      if (a.inseminationDate == null) {
        rel.add(5, 'Gebe işaretli ama tohumlama tarihi yok: gebelik etkisi hesaba katılmadı.');
      } else {
        gest = daysBetween(fromIso(a.inseminationDate!), today());
      }
    }
    final defFat = breed?.fat ?? switch (a.species) { 'manda' => 7.0, 'koyun' => 6.5, _ => 3.8 };
    final defProt = breed?.protein ?? switch (a.species) { 'manda' => 4.3, 'koyun' => 5.5, _ => 3.3 };
    if (a.milkFat == null || a.milkProtein == null) {
      rel.add(5, 'Süt yağı / proteini girilmemiş: ırk ortalaması kullanıldı.');
    }
    final fat = a.milkFat ?? defFat, prot = a.milkProtein ?? defProt;

    // Gerçekleşen: son 7 gün ortalaması (kayıt yoksa 30 gün)
    final actual = animalDailyMilk(a, days: 7) ?? animalDailyMilk(a, days: 30);
    if (actual == null) rel.add(15, 'Bu hayvan için son 30 günde süt kaydı yok: gerçekleşen verim karşılaştırılamadı.');

    WoodParams? curve;
    double? expToday, next30, total, factor;
    var dry = false;
    final actualByDim = <int, double>{};
    if (breed != null && breed.milk != null && dim != null) {
      final cv = woodFor(breed, parity);
      final dm = dim;
      final gs = gest;
      curve = cv;
      final gl = gestationLength(a.species);
      double expAt(int d) {
        final g = gs == null ? null : gs + (d - dm);
        if (g != null && g > gl - 60) return 0; // kuruya çıkma (doğumdan ~60 gün önce)
        if (d > cv.days) return 0;
        return cv.at(d) * pregnancyMilkFactor(a.species, g);
      }

      if (dm > cv.days || (gs != null && gs > gl - 60)) dry = true;
      final e = expAt(dm);
      expToday = e;
      if (actual != null && e > 0) factor = actual / e;
      var sum = 0.0;
      for (var d = dm + 1; d <= dm + 30; d++) {
        sum += expAt(d);
      }
      next30 = sum * (factor ?? 1);
      var tot = 0.0;
      for (var d = 1; d <= cv.days; d++) {
        tot += cv.at(d) * pregnancyMilkFactor(a.species, gs == null ? null : gs + (d - dm));
      }
      total = tot * (factor ?? 1);
      // Gerçek süt kayıtları, haftalık ortalama olarak eğrinin üstüne
      final calving = fromIso(a.calvingDate!);
      final byWeek = <int, List<double>>{};
      dailyMilkOf(a).forEach((date, l) {
        final d = daysBetween(calving, fromIso(date));
        if (d >= 1 && d <= cv.days) byWeek.putIfAbsent((d - 1) ~/ 7, () => []).add(l);
      });
      byWeek.forEach((w, l) => actualByDim[w * 7 + 4] = l.reduce((x, y) => x + y) / l.length);
    }

    // Rasyonun desteklediği süt
    MilkSupport? support;
    RationNutrition? nut;
    if (a.isActive) {
      nut = rationNutritionOf(a.groupName);
      if (nut.isEmpty) {
        rel.add(20, 'Grubun rasyonu girilmemiş (veya yemlerin besin değeri yok): rasyonun desteklediği süt hesaplanamadı.');
        nut = null;
      } else {
        _rationNotes(rel, nut, unknownMinus: 10);
        var bw = lastWeight(a);
        if (bw == null) {
          bw = breed?.matureF ?? switch (a.species) { 'sigir' => 600.0, 'manda' => 500.0, 'koyun' => 55.0, _ => 50.0 };
          rel.add(10, 'Canlı ağırlık yok: ırkın ergin ağırlığı kullanıldı.');
        }
        support = predictMilkSupport(
          species: a.species,
          bw: bw,
          ration: nut,
          fat: fat,
          protein: prot,
          matureF: breed?.matureF ?? bw,
          gestDay: gest,
          dim: dim,
          currentMilk: actual ?? expToday,
        );
        warnings.addAll(support.warnings);
      }
    }
    return MilkForecast(
      applicable: true,
      breed: breed,
      dim: dim,
      parity: parity,
      gestDay: gest,
      fat: fat,
      protein: prot,
      curve: curve,
      expectedToday: expToday,
      actual: actual,
      next30: next30,
      lactationTotal: total,
      support: support,
      nutrition: nut,
      dryPeriod: dry,
      individualFactor: factor,
      reliability: rel.done(),
      warnings: warnings,
      actualByDim: actualByDim,
    );
  }
}
