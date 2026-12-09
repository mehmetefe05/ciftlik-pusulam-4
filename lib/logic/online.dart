// İnternet varken güncel döviz kurlarını ve bölge fiyatlarını indirir.
// İnternet yoksa en son indirilen bilgiler, o da yoksa uygulamanın içindeki değerler kullanılır.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

class Online {
  /// Bölge fiyatları dosyası; sırayla denenir. Önce GitHub Pages (docs/fiyatlar.json),
  /// sonra depodaki kopya. Depo gizli yapılırsa docs klasörü herkese açık ayrı bir depoya taşınmalı.
  static const pricesUrls = [
    'https://mehmetefe05.github.io/ciftlik-pusulam-4/fiyatlar.json',
    'https://raw.githubusercontent.com/mehmetefe05/ciftlik-pusulam-4/main/data/fiyatlar.json',
  ];

  /// Avrupa Merkez Bankası kurları (ücretsiz, anahtar gerektirmez).
  static const fxUrl = 'https://api.frankfurter.dev/v1/latest?from=EUR&to=TRY,GBP,BRL,AUD';

  /// 1 EUR karşılığı. Uygulamaya gömülü yedek: ECB, 4 Aralık 2026.
  static Map<String, double> fx = {'EUR': 1, 'TRY': 55.082, 'GBP': 0.83413, 'BRL': 6.1604, 'AUD': 1.6444};
  static String fxDate = '2026-12-04';
  static bool fxLive = false;

  /// Bölge kodu -> {'milk': .., 'carcass': ..}
  static Map<String, Map<String, double>> prices = {};
  static Map<String, Map<String, String>> priceSources = {};
  static Map<String, Map<String, String>> priceDates = {};
  static String? pricesDate;

  /// Kaydedilmiş (daha önce indirilmiş) bilgileri ayarlardan yükler.
  static void loadCached(Map<String, String> settings) {
    final f = settings['fx_json'];
    if (f != null && f.isNotEmpty) _applyFx(f, live: true);
    final p = settings['prices_json'];
    if (p != null && p.isNotEmpty) _applyPrices(p);
  }

  static bool _applyFx(String body, {required bool live}) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final rates = (j['rates'] as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toDouble()));
      fx = {'EUR': 1, ...rates};
      fxDate = (j['date'] ?? fxDate).toString();
      fxLive = live;
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool _applyPrices(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final regions = j['bolgeler'] as Map<String, dynamic>;
      final p = <String, Map<String, double>>{};
      final src = <String, Map<String, String>>{};
      final dates = <String, Map<String, String>>{};
      regions.forEach((code, v) {
        final m = v as Map<String, dynamic>;
        p[code] = {
          if (m['milk'] is num) 'milk': (m['milk'] as num).toDouble(),
          if (m['carcass'] is num) 'carcass': (m['carcass'] as num).toDouble(),
        };
        src[code] = {
          if (m['milkSource'] != null) 'milk': m['milkSource'].toString(),
          if (m['carcassSource'] != null) 'carcass': m['carcassSource'].toString(),
        };
        dates[code] = {
          if (m['milkDate'] != null) 'milk': m['milkDate'].toString(),
          if (m['carcassDate'] != null) 'carcass': m['carcassDate'].toString(),
        };
      });
      prices = p;
      priceSources = src;
      priceDates = dates;
      pricesDate = j['guncelleme']?.toString();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 10));
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 10));
    } catch (_) {
      return null; // internet yok ya da sunucuya ulaşılamadı
    } finally {
      client.close(force: true);
    }
  }

  static Future<String?> _getFirst(List<String> urls) async {
    for (final u in urls) {
      final b = await _get(u);
      if (b != null) return b;
    }
    return null;
  }

  /// İnternetten indirir. Başarılı olan gövdeleri döndürür (kaydetmek için); hiçbiri olmazsa null.
  static Future<({String? fx, String? prices})> fetch() async {
    final results = await Future.wait([_get(fxUrl), _getFirst(pricesUrls)]);
    final fxBody = results[0] != null && _applyFx(results[0]!, live: true) ? results[0] : null;
    final pBody = results[1] != null && _applyPrices(results[1]!) ? results[1] : null;
    return (fx: fxBody, prices: pBody);
  }

  /// [amount] tutarını [from] para biriminden [to] para birimine çevirir.
  static double convert(double amount, String from, String to) {
    if (from == to) return amount;
    final a = fx[from], b = fx[to];
    if (a == null || b == null || a == 0) return amount;
    return amount / a * b;
  }

  /// 1 [from] = ? [to]
  static double rate(String from, String to) => convert(1, from, to);
}
