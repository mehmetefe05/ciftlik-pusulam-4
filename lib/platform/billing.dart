// Google Play satın alma köprüsü.
// Ana sürümde satın alma paketi YOK (açılış çökmesi araştırılırken güvenli kalsın diye): bu dosya boş bir uygulamadır
// ve Premium sınırları uygulanmaz. "deneme-odeme" dalında bu dosyanın in_app_purchase kullanan gerçek hâli var.

abstract class BillingBackend {
  /// Mağaza kullanılabiliyorsa true. [onOwned]: ürün kimliği ve sahiplik; [onError]: Türkçe hata anahtarı.
  Future<bool> init(void Function(String productId, bool owned) onOwned, void Function(String error) onError);

  /// Ürün kimliği -> mağazanın gösterdiği fiyat ("79,99 ₺").
  Map<String, String> get prices;

  Future<bool> buy(String productId);
  Future<void> restore();
}

class _NoBilling implements BillingBackend {
  @override
  Future<bool> init(void Function(String, bool) onOwned, void Function(String) onError) async => false;
  @override
  Map<String, String> get prices => const {};
  @override
  Future<bool> buy(String productId) async => false;
  @override
  Future<void> restore() async {}
}

BillingBackend createBilling() => _NoBilling();
