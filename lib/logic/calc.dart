import '../data/models.dart';
import 'format.dart';
import 'i18n.dart';

/// Randıman aralıkları (canlı ağırlığa göre sıcak karkas) Türkiye'deki kesim
/// çalışmalarıyla karşılaştırıldı ve uyumlu bulundu:
/// - Sığır: Koçak ve ark. 2025, Kocatepe Vet. Derg. (Simental %56,5; Charolais/Limousin %58–59)
/// - Manda: "Rasyonlardaki farklı protein düzeylerinin mandalarda besi performansı…" (soğuk %52,8–53,6)
/// - Koyun: Esen ve Yıldız 2000, Turk J Vet Anim Sci 24:215 (Akkaraman sıcak %49,5; Sakız×Akkaraman %47,9)
/// - Keçi: Akbaş ve Saatcı 2016, Erciyes Üniv. Vet. Fak. Derg. 13(2) (Honamlı %45,5; F1 %44,3)
/// Irk, yaş ve besi durumuna göre değişir; kullanıcının kendi kesim sonuçları varsa
/// ekranda onun ortalaması da gösterilir.
class CarcassAssumptions {
  static const Map<String, Map<String, List<double>>> dressing = {
    Species.sigir: {'zayif': [0.50, 0.54], 'orta': [0.54, 0.58], 'iyi': [0.57, 0.62]},
    Species.manda: {'zayif': [0.46, 0.50], 'orta': [0.50, 0.54], 'iyi': [0.53, 0.57]},
    Species.koyun: {'zayif': [0.42, 0.46], 'orta': [0.46, 0.50], 'iyi': [0.49, 0.54]},
    Species.keci: {'zayif': [0.40, 0.44], 'orta': [0.44, 0.48], 'iyi': [0.47, 0.51]},
  };
  static const Map<String, List<double>> boneless = {
    Species.sigir: [0.68, 0.72],
    Species.manda: [0.66, 0.70],
    Species.koyun: [0.60, 0.66],
    Species.keci: [0.60, 0.66],
  };
  static const double chillLoss = 0.025;

  static const conditions = ['zayif', 'orta', 'iyi'];
  static String conditionLabel(String c) => switch (c) {
        'zayif' => t('Zayıf'),
        'orta' => t('Orta'),
        'iyi' => t('İyi besili'),
        _ => c,
      };
}

class Range {
  final double min;
  final double max;
  const Range(this.min, this.max);
  double get mid => (min + max) / 2;
  Range scale(double f) => Range(min * f, max * f);
}

class CarcassEstimate {
  final Range dressing;
  final Range hot;
  final Range cold;
  final Range boneless;
  final Range bonelessRatio;
  const CarcassEstimate(this.dressing, this.hot, this.cold, this.boneless, this.bonelessRatio);
}

CarcassEstimate estimateCarcass(String species, String condition, double liveKg) {
  final d = CarcassAssumptions.dressing[species]?[condition] ?? CarcassAssumptions.dressing[Species.sigir]!['orta']!;
  final b = CarcassAssumptions.boneless[species] ?? CarcassAssumptions.boneless[Species.sigir]!;
  final hot = Range(liveKg * d[0], liveKg * d[1]);
  final cold = hot.scale(1 - CarcassAssumptions.chillLoss);
  final meat = Range(cold.min * b[0], cold.max * b[1]);
  return CarcassEstimate(Range(d[0], d[1]), hot, cold, meat, Range(b[0], b[1]));
}

class GrowthStats {
  final double firstKg;
  final double lastKg;
  final int days;
  final double totalGain;
  final double daily;
  double get monthly => daily * 30;
  final String firstDate;
  final String lastDate;
  const GrowthStats(this.firstKg, this.lastKg, this.days, this.totalGain, this.daily, this.firstDate, this.lastDate);
}

/// Tartımlar tarih sırasında olmalı. En az 2 tartım yoksa null.
GrowthStats? growthOf(List<Weighing> sorted) {
  if (sorted.length < 2) return null;
  final f = sorted.first;
  final l = sorted.last;
  final days = daysBetween(fromIso(f.date), fromIso(l.date));
  if (days <= 0) return null;
  final total = l.kg - f.kg;
  return GrowthStats(f.kg, l.kg, days, total, total / days, f.date, l.date);
}

class GainBar {
  final String label;
  final double per30;
  const GainBar(this.label, this.per30);
}

/// Ardışık tartımlar arasındaki artışı 30 güne çevirir ("her ay ne kadar aldı").
List<GainBar> monthlyBars(List<Weighing> sorted) {
  final out = <GainBar>[];
  for (var i = 1; i < sorted.length; i++) {
    final a = sorted[i - 1];
    final b = sorted[i];
    final days = daysBetween(fromIso(a.date), fromIso(b.date));
    if (days <= 0) continue;
    final per30 = (b.kg - a.kg) / days * 30;
    out.add(GainBar(monthsShort[fromIso(b.date).month - 1], per30));
  }
  return out;
}

// ------------------------------------------------------------------ Yaş ve yaş sınıfı
/// Doğum tarihinden yaş metni: "3 aylık", "1 yaş 4 aylık", "5 yaş".
String? ageText(String? birthIso) {
  if (birthIso == null || birthIso.isEmpty) return null;
  final b = fromIso(birthIso);
  final t = today();
  var months = (t.year - b.year) * 12 + (t.month - b.month);
  if (t.day < b.day) months--;
  if (months < 0) return null;
  if (months == 0) {
    final days = daysBetween(b, t);
    return tf('{n} günlük', {'n': days});
  }
  if (months < 12) return tf('{n} aylık', {'n': months});
  final y = months ~/ 12;
  final m = months % 12;
  if (m == 0) return tf('{n} yaş', {'n': y});
  return tf('{y} yaş {m} aylık', {'y': y, 'm': m});
}

int? ageMonths(String? birthIso) {
  if (birthIso == null || birthIso.isEmpty) return null;
  final b = fromIso(birthIso);
  final t = today();
  var months = (t.year - b.year) * 12 + (t.month - b.month);
  if (t.day < b.day) months--;
  return months < 0 ? null : months;
}

/// Yaş ve cinsiyete göre sınıf adı.
/// Sığır: Uğur F., Sığır Yetiştirme (ÇOMÜ Ziraat Fak.) tanımları — buzağı 0–6 ay, dana 6–12 ay,
/// düve 12 ay+ doğum yapmamış dişi, inek doğum yapmış dişi, tosun 12 ay+ erkek, boğa damızlık erkek.
/// Manda, koyun ve keçi için yaygın kullanılan adlandırma (yaklaşık sınırlar).
/// [calved]: dişi doğum yaptı mı (bilinmiyorsa yaşa göre tahmin edilir).
String? ageClass(String species, String sex, String? birthIso, {String purpose = '', bool? calved}) {
  final m = ageMonths(birthIso);
  if (m == null) return null;
  final female = sex == 'Dişi';
  switch (species) {
    case 'sigir':
      if (m < 6) return t('Buzağı');
      if (m < 12) return t('Dana');
      if (female) return (calved ?? m >= 30) ? t('İnek') : t('Düve');
      return purpose == 'damizlik' ? t('Boğa') : t('Tosun');
    case 'manda':
      if (m < 12) return t('Malak');
      if (female) return (calved ?? m >= 40) ? t('Manda (inek)') : t('Düve');
      return purpose == 'damizlik' ? t('Boğa') : t('Tosun');
    case 'koyun':
      if (m < 6) return t('Kuzu');
      if (m < 12) return t('Toklu');
      if (m < 24) return t('Şişek');
      return female ? t('Koyun') : t('Koç');
    case 'keci':
      if (m < 6) return t('Oğlak');
      if (m < 12) return t('Çebiç');
      return female ? t('Keçi') : t('Teke');
  }
  return null;
}

/// Çiftçinin kendi kesim ortalamasıyla tahmin: [coldPct] = soğuk karkas / canlı ağırlık.
/// Küçük bir aralık (±1 puan) bırakılır; sıcak karkas soğutma firesinden geri hesaplanır.
CarcassEstimate estimateCarcassOwn(String species, double liveKg, double coldPct) {
  final b = CarcassAssumptions.boneless[species] ?? CarcassAssumptions.boneless[Species.sigir]!;
  final cold = Range(liveKg * (coldPct - 0.01), liveKg * (coldPct + 0.01));
  const k = 1 - CarcassAssumptions.chillLoss;
  final hot = Range(cold.min / k, cold.max / k);
  final dressing = Range(liveKg > 0 ? hot.min / liveKg : 0, liveKg > 0 ? hot.max / liveKg : 0);
  return CarcassEstimate(dressing, hot, cold, Range(cold.min * b[0], cold.max * b[1]), Range(b[0], b[1]));
}
