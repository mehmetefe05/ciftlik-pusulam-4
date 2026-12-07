// Premium durumu: Google Play abonelikleri (in_app_purchase), ödüllü reklamla geçici kilit açma.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../data/store.dart';
import 'monetization_config.dart';

class Premium extends ChangeNotifier {
  Premium._();
  static final Premium instance = Premium._();

  AppStore? _store;
  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool storeAvailable = false;
  bool busy = false;
  String? lastError; // Türkçe anahtar
  Map<String, ProductDetails> products = {};

  bool get _purchased => _store?.settings['premium'] == '1';
  bool get _testOn => MonetConfig.testMode && _store?.settings['testPremium'] == '1';

  /// Tam premium (abonelik ya da test anahtarı).
  bool get isPremium => _purchased || _testOn;

  /// Bölüm açık mı: premium ya da ödüllü reklamla geçici açılmış.
  bool can(String feature) => isPremium || unlockedUntil(feature) != null;

  DateTime? unlockedUntil(String feature) {
    final until = DateTime.tryParse(_store?.settings['unlock_$feature'] ?? '');
    if (until == null || until.isBefore(DateTime.now())) return null;
    return until;
  }

  bool canAddAnimal(int activeCount) => isPremium || activeCount < MonetConfig.freeAnimalLimit;

  Future<void> init(AppStore store) async {
    _store = store;
    try {
      storeAvailable = await _iap.isAvailable();
      if (!storeAvailable) return;
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      final r = await _iap.queryProductDetails({MonetConfig.subMonthly, MonetConfig.subYearly});
      for (final p in r.productDetails) {
        products.putIfAbsent(p.id, () => p);
      }
      notifyListeners();
      unawaited(_verify());
    } catch (_) {
      storeAvailable = false;
    }
  }

  /// Aboneliğin hâlâ sürüp sürmediğini Play'den sorar. Cevap gelmezse kayıtlı durum korunur.
  Future<void> _verify() async {
    _restoreSeen = false;
    await _iap.restorePurchases();
    await Future<void>.delayed(const Duration(seconds: 8));
    if (!_restoreSeen && _purchased) {
      // Play bağlantısı var ama etkin abonelik dönmedi: abonelik bitmiş.
      await _store?.setSetting('premium', '0');
      notifyListeners();
    }
  }

  bool _restoreSeen = false;

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      final ours = p.productID == MonetConfig.subMonthly || p.productID == MonetConfig.subYearly;
      if (ours && (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored)) {
        _restoreSeen = true;
        await _store?.setSetting('premium', '1');
        await _store?.setSetting('premiumProduct', p.productID);
        lastError = null;
      } else if (p.status == PurchaseStatus.error) {
        lastError = 'Satın alma tamamlanamadı. Lütfen tekrar deneyin.';
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
    busy = false;
    notifyListeners();
  }

  Future<void> buy(String productId) async {
    final p = products[productId];
    if (!storeAvailable || p == null) {
      lastError = 'Mağaza şu an kullanılamıyor. Uygulama Play Store\'dan yüklendiğinde abonelik açılır.';
      notifyListeners();
      return;
    }
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
    } catch (_) {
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
    await _iap.restorePurchases();
  }

  /// Ödüllü reklam izlendikten sonra bölümü geçici açar.
  Future<void> unlockFor(String feature) async {
    final until = DateTime.now().add(const Duration(hours: MonetConfig.rewardHours));
    await _store?.setSetting('unlock_$feature', until.toIso8601String());
    notifyListeners();
  }

  Future<void> setTestPremium(bool on) async {
    await _store?.setSetting('testPremium', on ? '1' : '0');
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
