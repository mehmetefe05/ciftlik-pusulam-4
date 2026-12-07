// Google Play satın alma köprüsü: in_app_purchase ile abonelik (deneme-odeme dalı).
import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import '../logic/monetization_config.dart';

abstract class BillingBackend {
  Future<bool> init(void Function(String productId, bool owned) onOwned, void Function(String error) onError);
  Map<String, String> get prices;
  Future<bool> buy(String productId);
  Future<void> restore();
}

class _PlayBilling implements BillingBackend {
  final _iap = InAppPurchase.instance;
  final Map<String, ProductDetails> _products = {};
  StreamSubscription<List<PurchaseDetails>>? _sub;
  void Function(String, bool)? _onOwned;
  void Function(String)? _onError;

  @override
  Map<String, String> get prices => {for (final e in _products.entries) e.key: e.value.price};

  @override
  Future<bool> init(void Function(String, bool) onOwned, void Function(String) onError) async {
    _onOwned = onOwned;
    _onError = onError;
    if (!await _iap.isAvailable()) return false;
    _sub = _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
    final r = await _iap.queryProductDetails({MonetConfig.subMonthly, MonetConfig.subYearly});
    for (final p in r.productDetails) {
      _products.putIfAbsent(p.id, () => p);
    }
    unawaited(_iap.restorePurchases());
    return true;
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      final ours = p.productID == MonetConfig.subMonthly || p.productID == MonetConfig.subYearly;
      if (ours && (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored)) {
        _onOwned?.call(p.productID, true);
      } else if (p.status == PurchaseStatus.error) {
        _onError?.call('Satın alma tamamlanamadı. Lütfen tekrar deneyin.');
      } else if (p.status == PurchaseStatus.canceled) {
        _onError?.call('Satın alma iptal edildi.');
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
  }

  @override
  Future<bool> buy(String productId) async {
    final p = _products[productId];
    if (p == null) return false;
    try {
      return await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> restore() => _iap.restorePurchases();
}

BillingBackend createBilling() => _PlayBilling();
