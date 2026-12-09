// Konuşmayı yazıya çevirme: Android'in kendi ses penceresi (Google'ın konuşma tanıyıcısı) açılır.
// Uygulama mikrofonu kendisi dinlemez, mikrofon izni istemez. Türkçe çevrimdışı paket yüklüyse internetsiz de çalışır.
// Android tarafı: tool/patch_android.py içindeki MainActivity.
import 'package:flutter/services.dart';

class SpeechUnavailable implements Exception {
  const SpeechUnavailable();
}

class Speech {
  static const _ch = MethodChannel('ciftlik/speech');

  /// Söyleneni dinler. Tanıyıcının alternatif yazımlarını döndürür (en olası önce).
  /// null: kullanıcı vazgeçti. Boş liste: ses anlaşılamadı.
  /// Cihazda konuşma tanıyıcı yoksa [SpeechUnavailable] fırlatır.
  static Future<List<String>?> listen({String lang = 'tr-TR', String prompt = ''}) async {
    try {
      final r = await _ch.invokeMethod<List<Object?>>('listen', {'lang': lang, 'prompt': prompt});
      return r?.whereType<String>().where((s) => s.trim().isNotEmpty).toList();
    } on PlatformException catch (e) {
      if (e.code == 'yok') throw const SpeechUnavailable();
      return const [];
    } on MissingPluginException {
      throw const SpeechUnavailable();
    }
  }
}
