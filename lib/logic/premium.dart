// Premium durumu. Satın alma ana sürümde kapalıdır (lib/platform/billing.dart boş); o durumda hiçbir sınır uygulanmaz.
import 'package:flutter/foundation.dart';

import '../data/store.dart';
import '../platform/billing.dart';
import 'monetization_config.dart';

class Premium extends ChangeNotifier {
  Premium._();
  static final Premium instance = Premium._();

  AppStore? _store;
  final BillingBackend _billing = createBilling();

  bool storeAvailable = false;
  bool busy = false;
  String? lastError; // Türkçe anahtar

  Map<String, String> get prices => _billing.prices;

  bool get _purchased => _store?.settings['premium'] == '1';
  bool get _testOn => MonetConfig.testMode && _store?.settings['testPremium'] == '1';
  bool get _testFree => MonetConfig.testMode && _store?.settings['testFree'] == '1';

  /// Ücretsiz sürüm sınırları uygulanıyor mu? Satın alma yapılamıyorsa kimse kilitlenmez.
  bool get enforced => (storeAvailable && prices.isNotEmpty) || _testFree;

  bool get isPremium => _purchased || _testOn;

  /// Bölüm açık mı: sınır yok, premium ya da ödüllü reklamla geçici açılmış.
  bool can(String feature) => !enforced || isPremium || unlockedUntil(feature) != null;

  DateTime? unlockedUntil(String feature) {
    final until = DateTime.tryParse(_store?.settings['unlock_$feature'] ?? '');
    if (until == null || until.isBefore(DateTime.now())) return null;
    return until;
  }

  /// [count] aktif hayvan varken [adding] tane daha eklenebilir mi?
  bool canAddAnimals(int count, [int adding = 1]) => !enforced || isPremium || count + adding <= MonetConfig.freeAnimalLimit;

  Future<void> init(AppStore store) async {
    _store = store;
    try {
      storeAvailable = await _billing.init(_onOwned, _onError);
    } catch (_) {
      storeAvailable = false;
    }
    notifyListeners();
  }

  Future<void> _onOwned(String productId, bool owned) async {
    await _store?.setSetting('premium', owned ? '1' : '0');
    if (owned) await _store?.setSetting('premiumProduct', productId);
    busy = false;
    lastError = null;
    notifyListeners();
  }

  void _onError(String error) {
    busy = false;
    lastError = error;
    notifyListeners();
  }

  Future<void> buy(String productId) async {
    if (!storeAvailable || !prices.containsKey(productId)) {
      lastError = 'Mağaza şu an kullanılamıyor. Uygulama Play Store\'dan yüklendiğinde abonelik açılır.';
      notifyListeners();
      return;
    }
    busy = true;
    lastError = null;
    notifyListeners();
    final ok = await _billing.buy(productId);
    if (!ok) {
      busy = false;
      lastError = 'Satın alma tamamlanamadı. Lütfen tekrar deneyin.';
      notifyListeners();
    }
  }

  Future<void> restore() async {
    if (!storeAvailable) {
      lastError = 'Mağaza şu an kullanılamıyor. Uygulama Play Store\'dan yüklendiğinde abonelik açılır.';
      notifyListeners();
      return;
    }
    await _billing.restore();
  }

  /// Ödüllü reklam izlendikten sonra bölümü geçici açar.
  Future<void> unlockFor(String feature) async {
    final until = DateTime.now().add(const Duration(hours: MonetConfig.rewardHours));
    await _store?.setSetting('unlock_$feature', until.toIso8601String());
    notifyListeners();
  }

  Future<void> setTest(String key, bool on) async {
    await _store?.setSetting(key, on ? '1' : '0');
    notifyListeners();
  }
}
