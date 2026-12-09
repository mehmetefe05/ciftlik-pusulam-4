import '../logic/format.dart';
import '../logic/i18n.dart';
import 'models.dart';
import 'predictions.dart';
import 'store.dart';

/// Kesime hazırlık: yalnızca kullanıcının girdiği hedef kilo ve hayvanın
/// kendi tartı kayıtlarındaki günlük artış kullanılır (kaynaksız hedef uydurulmaz).
class Readiness {
  final double target;
  final double current;
  final int? days; // hedefe kalan gün (gerçek artışla); bilinmiyorsa null
  const Readiness(this.target, this.current, this.days);

  bool get reached => current >= target;
  double get percent => target <= 0 ? 0 : current / target * 100;

  /// "Kesime hazır" listesine girer mi: hedefte ya da 30 gün içinde.
  bool get near => reached || (days != null && days! <= 30);

  String get text {
    if (reached) return t('Hedefe ulaştı');
    if (days != null) return tf('~ {n} gün kaldı', {'n': days!});
    return tf('{kg} kaldı', {'kg': fmtKg(target - current)});
  }
}

extension ReadinessX on AppStore {
  Readiness? readinessOf(Animal a) {
    if (a.targetWeight == null || a.targetWeight! <= 0) return null;
    final g = growthForecast(a);
    if (g.currentKg == null || g.target == null) return null;
    return Readiness(g.target!, g.currentKg!, g.daysToTarget(g.actualAdg));
  }

  /// Hedefe ulaşmış veya 30 gün içinde ulaşacak aktif hayvanlar, hazır olan önce.
  List<(Animal, Readiness)> readyForSlaughter() {
    final out = <(Animal, Readiness)>[];
    for (final a in activeAnimals) {
      final r = readinessOf(a);
      if (r != null && r.near) out.add((a, r));
    }
    out.sort((x, y) {
      final dx = x.$2.reached ? -1 : (x.$2.days ?? 999);
      final dy = y.$2.reached ? -1 : (y.$2.days ?? 999);
      final c = dx.compareTo(dy);
      return c != 0 ? c : y.$2.percent.compareTo(x.$2.percent);
    });
    return out;
  }
}
