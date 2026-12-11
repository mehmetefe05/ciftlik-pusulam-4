// Hafif dokunsal geri bildirim: kayıt kaydedilince ve yeni bir uyarı çıkınca tek, kısa bir "tık".
// Rahatsız etmesin diye:
// - Telefonun klavye tıkı gibi en hafif titreşim (HapticFeedback.lightImpact); telefonun
//   "dokunma titreşimi" kapalıysa telefon zaten titretmez.
// - Art arda tekrar etmez: iki tık arasında en az [minGap] geçer (toplu kayıtta tek tık).
// - Ayarlar › "Hafif titreşim" ile tamamen kapatılır (varsayılan açık).
// - Onay sesi isteğe bağlıdır, varsayılan kapalı; yalnızca kayıtta çalar, uyarıda çalmaz.
//   Ses, telefonun bildirim ses düzeyiyle çalar; telefon sessizdeyse duyulmaz.
// Android tarafı (onay sesi): tool/patch_android.py içindeki MainActivity, "ciftlik/feedback" kanalı.
import 'package:flutter/services.dart';

class AppFeedback {
  static const _ch = MethodChannel('ciftlik/feedback');
  static const minGap = Duration(milliseconds: 1500);

  /// Ayar anahtarları.
  static const hapticsKey = 'haptics'; // '0' ise kapalı; boş ya da '1' açık
  static const soundKey = 'confirmSound'; // '1' ise açık; varsayılan kapalı

  static bool hapticsOn(Map<String, String> settings) => settings[hapticsKey] != '0';
  static bool soundOn(Map<String, String> settings) => settings[soundKey] == '1';

  static DateTime? _last;

  /// Tık çalmalı mı (son tıktan bu yana yeterli süre geçti mi). Testler için ayrı.
  static bool shouldFire(DateTime now, DateTime? last) => last == null || now.difference(last) >= minGap;

  /// Kayıt kaydedildi ([warning]: bu kayıtla yeni bir uyarı çıktı).
  static Future<void> saved(Map<String, String> settings, {bool warning = false}) async {
    final now = DateTime.now();
    if (!shouldFire(now, _last)) return;
    final haptic = hapticsOn(settings);
    final sound = !warning && soundOn(settings);
    if (!haptic && !sound) return;
    _last = now;
    if (haptic) {
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
    }
    if (sound) await tone();
  }

  /// Onay sesi (ayarlardaki deneme düğmesi de kullanır).
  static Future<void> tone() async {
    try {
      await _ch.invokeMethod<void>('tone');
    } catch (_) {
      // Kanal yoksa (eski sürüm, test) sessizce geç.
    }
  }

  /// Ayarlardan denerken: bekleme süresine bakmadan tek tık.
  static Future<void> preview() async {
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }
}
