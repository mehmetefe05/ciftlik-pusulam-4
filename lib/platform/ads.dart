// Reklam köprüsü. Ana sürümde reklam paketi YOK: banner yer kaplamaz, ödüllü reklam kullanılamaz.
// "deneme-reklam" dalında bu dosyanın google_mobile_ads kullanan gerçek hâli var.
import 'package:flutter/widgets.dart';

class Ads {
  static bool get available => false;
  static Future<void> init() async {}
  static Future<bool> showRewarded() async => false;
}

/// Ekranın altındaki banner (ana sürümde boş).
class BannerAdSlot extends StatelessWidget {
  const BannerAdSlot({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
