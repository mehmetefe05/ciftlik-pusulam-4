import '../data/models.dart';
import 'format.dart';

/// ÖNEMLİ: Aşağıdaki randıman, soğutma firesi ve kemiksiz et oranları
/// prototip için seçilmiş ÖRNEK aralıklardır. Yayından önce bilimsel kaynaklarla
/// ve hayvan besleme uzmanlarıyla doğrulanıp ırka göre ayarlanmalıdır.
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
        'zayif' => 'Zayıf',
        'orta' => 'Orta',
        'iyi' => 'İyi besili',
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
