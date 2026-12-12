import 'package:flutter/widgets.dart';

import 'online.dart';

/// Bölge: dil, para birimi, sayı ve tarih biçimi, küpe numarası örneği.
/// Bölge seçilince uygulama otomatik olarak o bölgenin diline ve biçimlerine geçer.
class RegionInfo {
  final String code;
  final String name; // kendi dilinde
  final String lang; // tr | en | de | es | pt
  final Locale locale;
  final String currency; // simge
  final String currencyCode; // ISO: TRY, EUR…
  final bool currencyBefore; // "R$ 100" mi "100 ₺" mi
  final String groupSep;
  final String decSep;
  final String dateSep;
  final String tagHint;
  final String tagNote;
  final double? milkPrice; // varsayılan çiğ süt fiyatı (yerel para / litre), bilinmiyorsa null
  final double? carcassPrice; // örnek karkas fiyatı, bilinmiyorsa null

  const RegionInfo({
    required this.code,
    required this.name,
    required this.lang,
    required this.locale,
    required this.currency,
    required this.currencyCode,
    this.currencyBefore = false,
    this.groupSep = '.',
    this.decSep = ',',
    this.dateSep = '.',
    required this.tagHint,
    required this.tagNote,
    this.milkPrice,
    this.carcassPrice,
  });
}

class Region {
  static const all = <RegionInfo>[
    RegionInfo(
      code: 'TR',
      name: 'Türkiye',
      lang: 'tr',
      locale: Locale('tr', 'TR'),
      currency: '₺',
      currencyCode: 'TRY',
      tagHint: 'TR-34-0000',
      tagNote: 'Resmî küpe numarasını yazın. Uygulama resmî kayıt sisteminin yerine geçmez.',
      milkPrice: 24.30, // Ulusal Süt Konseyi tavsiye fiyatı, 1 Mayıs 2026
      carcassPrice: 580, // UKON dana karkas, 8 Ekim 2026
    ),
    RegionInfo(
      code: 'DE',
      name: 'Deutschland',
      lang: 'de',
      locale: Locale('de', 'DE'),
      currency: '€',
      currencyCode: 'EUR',
      tagHint: 'DE 0912345678',
      tagNote: 'Offizielle Ohrmarkennummer eingeben. Die App ersetzt nicht das HI-Tier-Register.',
      milkPrice: 0.43, // Erzeugerpreis ~41-43 ct/kg (AMI, Herbst 2026)
      carcassPrice: 6.90, // Jungbullen R3 knapp unter 7 €/kg SG (topagrar, Okt 2026)
    ),
    RegionInfo(
      code: 'ES',
      name: 'España',
      lang: 'es',
      locale: Locale('es', 'ES'),
      currency: '€',
      currencyCode: 'EUR',
      dateSep: '/',
      tagHint: 'ES012345678901',
      tagNote: 'Escriba el número oficial del crotal. La app no sustituye al registro oficial.',
      milkPrice: 0.47, // MAPA, septiembre 2026
      carcassPrice: 6.45, // añojo canal, Lonja de Salamanca, nov 2026
    ),
    RegionInfo(
      code: 'BR',
      name: 'Brasil',
      lang: 'pt',
      locale: Locale('pt', 'BR'),
      currency: r'R$',
      currencyCode: 'BRL',
      currencyBefore: true,
      dateSep: '/',
      tagHint: 'BR 123456789012',
      tagNote: 'Digite o número oficial do brinco. O app não substitui o registro oficial.',
      milkPrice: 2.62, // Cepea, média Brasil outubro 2026
      carcassPrice: 26.40, // boi gordo Cepea R\$ 395/@ ÷ 15 kg, nov 2026
    ),
    RegionInfo(
      code: 'GB',
      name: 'United Kingdom',
      lang: 'en',
      locale: Locale('en', 'GB'),
      currency: '£',
      currencyCode: 'GBP',
      currencyBefore: true,
      groupSep: ',',
      decSep: '.',
      dateSep: '/',
      tagHint: 'UK 123456 700001',
      tagNote: 'Enter the official ear tag number. The app does not replace official records.',
      milkPrice: 0.41, // Defra farmgate 40.88 ppl, Oct 2026
      carcassPrice: 6.44, // R4L steer deadweight, Nov 2026
    ),
    RegionInfo(
      code: 'AU',
      name: 'Australia',
      lang: 'en',
      locale: Locale('en', 'AU'),
      currency: r'A$',
      currencyCode: 'AUD',
      currencyBefore: true,
      groupSep: ',',
      decSep: '.',
      dateSep: '/',
      tagHint: '982 000123456789',
      tagNote: 'Enter the NLIS tag number. The app does not replace the NLIS database.',
      milkPrice: 0.70, // ~A\$9/kg milk solids opening price 2026-27 ≈ 0.70/L (estimate)
      // Karkas fiyatı yok: Avustralya'daki gösterge fiyatlar (EYCI vb.) MLA'nın; ticari kullanım yazılı izin istiyor.
      // Kullanıcı kendi fiyatını girer.
    ),
  ];

  static RegionInfo current = all.first;

  static RegionInfo byCode(String? code) {
    for (final r in all) {
      if (r.code == code) return r;
    }
    return all.first;
  }

  static void set(String? code) => current = byCode(code);

  /// Güncel süt fiyatı: internetten indirilen varsa o, yoksa uygulamadaki değer.
  static double? get milk => Online.prices[current.code]?['milk'] ?? current.milkPrice;

  /// Güncel karkas fiyatı: internetten indirilen varsa o, yoksa uygulamadaki değer.
  static double? get carcass => Online.prices[current.code]?['carcass'] ?? current.carcassPrice;

  /// Uygulamaya gömülü varsayılan fiyatların tarihi ve kaynağı (internetten yenisi gelmezse).
  static const _embedded = <String, Map<String, (String, String)>>{
    'TR': {'milk': ('2026-05-01', 'Ulusal Süt Konseyi'), 'carcass': ('2026-10-08', 'UKON dana karkas')},
    'DE': {'milk': ('2026-10-01', 'AMI Erzeugerpreis'), 'carcass': ('2026-10-01', 'Jungbullen R3, topagrar')},
    'ES': {'milk': ('2026-09-01', 'MAPA'), 'carcass': ('2026-11-01', 'Lonja de Salamanca')},
    'BR': {'milk': ('2026-10-01', 'Cepea'), 'carcass': ('2026-11-01', 'Cepea boi gordo')},
    'GB': {'milk': ('2026-10-01', 'Defra farmgate'), 'carcass': ('2026-11-01', 'R4L steer deadweight')},
    'AU': {'milk': ('2026-07-01', 'Processor opening prices 2026-27 (estimate)')},
  };

  /// Varsayılan fiyatın geçerli olduğu tarih (ISO) — 'milk' veya 'carcass'.
  static String? priceDate(String kind) => Online.priceDates[current.code]?[kind] ?? _embedded[current.code]?[kind]?.$1;

  /// Varsayılan fiyatın kaynağı.
  static String? priceSource(String kind) => Online.priceSources[current.code]?[kind] ?? _embedded[current.code]?[kind]?.$2;
}

/// Seçili bölgenin para birimi simgesi.
String get cur => Region.current.currency;

/// Örnek fiyatlar Türkiye için yazıldı (dana karkas 580 ₺/kg). Diğer bölgelerde
/// o bölgenin karkas fiyatı oranında ölçeklenir; kaba bir başlangıç değeridir.
double get regionPriceFactor {
  final c = Region.carcass;
  if (c != null) return c / 580;
  // Bölgenin karkas fiyatı yoksa kabaca kur oranı
  if (Region.current.currencyCode == 'TRY') return 1;
  final v = Online.convert(580, 'TRY', Region.current.currencyCode);
  // Kur henüz inmediyse kaba bir oran (yalnızca örnek değerler için; hesaplarda kullanıcının fiyatı esastır)
  return v == 580 ? 0.035 : v / 580;
}
