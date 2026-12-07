// Premium ve reklam ayarları. YAYINDAN ÖNCE: test kimliklerini kendi AdMob kimliklerinizle değiştirin
// ve testMode'u false yapın. AdMob uygulama kimliği tool/patch_android.py içinde de yazılı (ADMOB_APP_ID).
class MonetConfig {
  /// true iken Google'ın deneme reklamları gösterilir ve Premium ekranında test anahtarları çıkar.
  static const testMode = true;

  // Google'ın resmî deneme reklam kimlikleri (https://developers.google.com/admob/android/test-ads)
  static const bannerId = 'ca-app-pub-3940256099942544/9214589741';
  static const rewardedId = 'ca-app-pub-3940256099942544/5224354917';

  /// Play Console'da tanımlanacak abonelik ürün kimlikleri.
  static const subMonthly = 'premium_aylik';
  static const subYearly = 'premium_yillik';

  /// Mağaza fiyatı alınamazsa gösterilecek Türkiye fiyatları (gerçek fiyat Play Console'dan gelir).
  static const fallbackMonthlyTry = 79;
  static const fallbackYearlyTry = 599;

  /// Ücretsiz sürümde en çok kaç aktif hayvan.
  static const freeAnimalLimit = 15;

  /// Ödüllü reklam izlenince kilitli bölüm kaç saat açık kalır.
  static const rewardHours = 24;
}

/// Premium'a bağlı bölümler (analiz ekranları).
class PremiumFeature {
  static const forecast = 'tahmin';
  static const profit = 'kar_zarar';
  static const feedPlan = 'yem_plani';
  static const groupBoard = 'grup_panosu';
  static const reports = 'rapor';
  static const share = 'ortak_hesap';
}
