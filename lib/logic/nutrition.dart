// Hayvan besleme hesapları: yem besin değerleri, ırk referansları, büyüme ve süt modelleri.
//
// Kullanılan modeller ve kaynaklar (eşitlikler kaynaklardaki biçimiyle uygulandı):
// - Sığır/manda büyüme: NRC (2000) Nutrient Requirements of Beef Cattle, 7. baskı (NASEM 2016 aynı
//   enerji ve protein eşitliklerini kullanır): NEm, NEg, net enerji sistemi, eşdeğer boş ağırlık (SRW 478 kg),
//   ADG = 13,91 × RE^0,9116 × EQSBW^-0,6837, metabolik protein (MP) gereksinimi ve mikrobiyal protein.
// - Süt sığırı: NRC (2001) Nutrient Requirements of Dairy Cattle: NEL = 0,703 ME − 0,19; bakım 0,08 × BW^0,75;
//   süt enerjisi 0,0929 yağ + 0,0547 protein + 0,192; gebelik eşitlikleri; KM tüketim tahmini.
// - Koyun/keçi: NRC (2007) Nutrient Requirements of Small Ruminants ve Luo ve ark. (2004) keçi eşitlikleri.
// - Laktasyon eğrisi: Wood (1967), y(t) = a · t^b · e^(−ct).
// - Yaşa göre gelişim: von Bertalanffy büyüme eğrisi; sığırda NASEM (2021) düve hedeflerine
//   (13. ayda ergin ağırlığın %55'i, 24. ayda %82'si) göre ayarlandı.
// - Yem değerleri: NRC (2001) yem tablosu ve Feedipedia (INRA-CIRAD-AFZ) ortalamaları.
//
// Bunlar sürü ortalaması için geliştirilmiş modellerdir. Hastalık, sıcaklık stresi, genetik ve bireysel
// farklılıklar hesaba katılamaz; sonuçlar kesin değer değil, tahmindir.
import 'dart:math' as math;

double _pw(num x, num e) => math.pow(x, e).toDouble();

// =================================================================== Yem besin değerleri

class FeedNutrients {
  final double dm; // kuru madde, yemin %'si
  final double cp; // ham protein, KM %
  final double me; // metabolik enerji, MJ/kg KM
  final double ndf; // NDF, KM %
  const FeedNutrients(this.dm, this.cp, this.me, this.ndf);
}

class _FeedRef {
  final List<String> keys; // eşleşme anahtarları (küçük harf, Türkçe karakterler sadeleştirilmiş)
  final List<String> exclude;
  final FeedNutrients n;
  const _FeedRef(this.keys, this.n, {this.exclude = const []});
}

// Sıra önemli: daha özel olanlar önce.
const _feedTable = <_FeedRef>[
  _FeedRef(['misir silaj', 'maize silage', 'corn silage', 'maissilage', 'ensilado de maiz', 'silagem de milho', 'silaj', 'silage', 'silagem', 'ensilado'],
      FeedNutrients(33, 8.1, 10.8, 45)),
  _FeedRef(['kuru pancar', 'dried beet', 'trockenschnitzel', 'pulpa seca', 'polpa seca'], FeedNutrients(90, 10.0, 11.9, 46)),
  _FeedRef(['pancar posa', 'beet pulp', 'schnitzel', 'pulpa de remolacha', 'polpa de beterraba', 'posa'], FeedNutrients(22, 10.0, 11.9, 46)),
  _FeedRef(['sut yemi', 'dairy concentrate', 'dairy feed', 'milchleistungsfutter', 'pienso de lactacion', 'racao de leite', 'lactacion'],
      FeedNutrients(88, 22.0, 12.3, 27)),
  _FeedRef(['besi yemi', 'kuzu yemi', 'oglak yemi', 'buzagi yemi', 'fattening', 'mastfutter', 'pienso de cebo', 'racao de engorda', 'karma yem', 'konsantre', 'concentrate'],
      FeedNutrients(88, 16.0, 11.9, 28)),
  _FeedRef(['soybean', 'sojaschrot', 'soya', 'soy', 'soja'], FeedNutrients(89, 50.0, 13.4, 12)),
  _FeedRef(['pamuk', 'cotton', 'baumwoll', 'algodon', 'algodao'], FeedNutrients(90, 44.9, 11.3, 31)),
  _FeedRef(['aycicek', 'sunflower', 'sonnenblumen', 'girasol'], FeedNutrients(90, 33.0, 9.6, 40)),
  _FeedRef(['kepek', 'bran', 'kleie', 'salvado', 'farelo'], FeedNutrients(89, 17.3, 10.9, 42)),
  _FeedRef(['saman', 'straw', 'stroh', 'paja', 'palha'], FeedNutrients(91, 3.9, 6.4, 73)),
  _FeedRef(['yonca', 'alfalfa', 'luzerne', 'lucerne', 'alfafa'], FeedNutrients(89, 18.5, 9.0, 44)),
  _FeedRef(['fig', 'vetch', 'wicke', 'veza', 'ervilhaca'], FeedNutrients(89, 17.5, 8.9, 47)),
  _FeedRef(['cayir', 'kuru ot', 'grass hay', 'hay', 'heu', 'heno', 'feno'], FeedNutrients(88, 10.5, 8.6, 60)),
  _FeedRef(['mera', 'yesil ot', 'pasture', 'weide', 'pasto', 'grama'], FeedNutrients(20, 17.0, 10.5, 50)),
  _FeedRef(['arpa', 'barley', 'gerste', 'cebada', 'cevada'], FeedNutrients(89, 12.4, 12.9, 21)),
  _FeedRef(['bugday', 'wheat', 'weizen', 'trigo'], FeedNutrients(89, 14.2, 13.6, 13)),
  _FeedRef(['misir', 'maize', 'corn', 'mais', 'maiz', 'milho'], FeedNutrients(88, 9.4, 13.6, 10)),
  _FeedRef(['yulaf', 'oat', 'hafer', 'avena', 'aveia'], FeedNutrients(89, 13.2, 11.6, 30)),
];

String normalize(String s) {
  const from = 'çğıöşüâîûÇĞİÖŞÜÂÎÛáéíóúãõñàèäëïü';
  const to = 'cgiosuaiucgiosuaiuaeiouaonaeaeiu';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b
      .toString()
      .replaceAll('\u0307', '') // "İ".toLowerCase() -> "i̇"
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// Yemin adına göre tablodaki ortalama besin değeri; tanınmazsa null.
FeedNutrients? tableNutrients(String feedName) {
  final n = ' ${normalize(feedName)} ';
  for (final r in _feedTable) {
    if (r.exclude.any((e) => n.contains(e))) continue;
    for (final k in r.keys) {
      if (k.length <= 4 ? n.contains(' $k ') : n.contains(k)) return r.n;
    }
  }
  return null;
}

/// Rasyondaki bir yem kalemi (hayvan başı, yemin kendi hâliyle kg).
class RationLine {
  final String name;
  final double kgAsFed;
  final double? dm, cp, me, ndf; // kullanıcı girdisi (null olabilir)
  const RationLine({required this.name, required this.kgAsFed, this.dm, this.cp, this.me, this.ndf});
}

class RationNutrition {
  final double asFedKg;
  final double dmKg; // kuru madde tüketimi
  final double cpG; // ham protein, g/gün
  final double meMj; // metabolik enerji, MJ/gün
  final double ndfKg;
  final List<String> unknownFeeds; // besin değeri hiç bilinmeyenler (hesaba katılmadı)
  final List<String> tableFeeds; // tablo ortalaması kullanılanlar
  const RationNutrition({
    required this.asFedKg,
    required this.dmKg,
    required this.cpG,
    required this.meMj,
    required this.ndfKg,
    required this.unknownFeeds,
    required this.tableFeeds,
  });

  bool get isEmpty => dmKg <= 0;
  double get cpPct => dmKg <= 0 ? 0 : cpG / 10 / dmKg; // KM %
  double get meDensity => dmKg <= 0 ? 0 : meMj / dmKg; // MJ/kg KM
  double get ndfPct => dmKg <= 0 ? 0 : ndfKg / dmKg * 100;
}

RationNutrition rationNutrition(List<RationLine> lines) {
  var asFed = 0.0, dm = 0.0, cp = 0.0, me = 0.0, ndf = 0.0;
  final unknown = <String>[], table = <String>[];
  for (final l in lines) {
    if (l.kgAsFed <= 0) continue;
    asFed += l.kgAsFed;
    final t = tableNutrients(l.name);
    final vDm = l.dm ?? t?.dm, vCp = l.cp ?? t?.cp, vMe = l.me ?? t?.me, vNdf = l.ndf ?? t?.ndf;
    if (vDm == null || vCp == null || vMe == null || vNdf == null) {
      unknown.add(l.name);
      continue;
    }
    if (l.dm == null || l.cp == null || l.me == null || l.ndf == null) table.add(l.name);
    final d = l.kgAsFed * vDm / 100;
    dm += d;
    cp += d * vCp * 10; // g
    me += d * vMe;
    ndf += d * vNdf / 100;
  }
  return RationNutrition(asFedKg: asFed, dmKg: dm, cpG: cp, meMj: me, ndfKg: ndf, unknownFeeds: unknown, tableFeeds: table);
}

// =================================================================== Irk referansları

/// Irk referans değerleri. Ağırlıklar kg; süt laktasyon verimi (lactDays günde, kg).
/// Değerler ırk tanıtım kaynaklarındaki (FAO DAD-IS, TAGEM ırk katalogları, üniversite yayınları)
/// tipik ortalamalardır; bölge ve işletmeye göre değişir.
class BreedRef {
  final String key;
  final String name;
  final String species;
  final List<String> aliases;
  final double birth; // doğum ağırlığı
  final double matureF; // ergin dişi
  final double matureM; // ergin erkek
  final double slaughter; // tipik besi sonu (erkek)
  final double? milk; // laktasyon verimi (kg), bilinmiyorsa / et ırkıysa null
  final int lactDays;
  final double fat, protein; // süt yağı ve proteini, %
  final double nemMult; // NRC bakım enerjisi ırk çarpanı (süt ırkları 1,2)
  /// Ağırlık ve süt değerlerinin kaynağı. Boşsa değerler kaynakla doğrulanmamış tipik değerlerdir.
  final String src;
  const BreedRef(this.key, this.name, this.species, this.aliases,
      {this.src = '',
      required this.birth,
      required this.matureF,
      required this.matureM,
      required this.slaughter,
      this.milk,
      this.lactDays = 305,
      this.fat = 3.8,
      this.protein = 3.3,
      this.nemMult = 1.0});

  bool get verified => src.isNotEmpty;
}

// Kaynaklar (değerler aralık verildiyse orta noktası alındı):
const _tagem = 'TAGEM (2009) Türkiye Evcil Hayvan Genetik Kaynakları, GTHB Ankara';
const _omu = 'OMÜ Genel Zootekni ders notu, Sığır Yetiştiriciliği';
const _dak = 'Yüksel (2019) Lalahan Hay. Araş. Enst. Derg. 59(2):64-71; OMÜ Genel Zootekni ders notu';

const breedTable = <BreedRef>[
  // ---- Sığır
  BreedRef('holstein', 'Holstein (Siyah Alaca)', 'sigir', ['holstein', 'siyah alaca', 'siyahalaca', 'friesian', 'hf', 'schwarzbunt', 'holandes', 'holandesa'],
      src: _omu, birth: 38, matureF: 650, matureM: 1000, slaughter: 575, milk: 7500, fat: 3.5, protein: 3.2, nemMult: 1.2),
  BreedRef('simmental', 'Simmental', 'sigir', ['simental', 'simmental', 'fleckvieh', 'simmentaler'],
      src: _omu, birth: 45, matureF: 700, matureM: 1100, slaughter: 650, milk: 5500, fat: 4.0, protein: 3.5, nemMult: 1.2),
  BreedRef('montbeliarde', 'Montbéliarde', 'sigir', ['montbeliard', 'montbelyar', 'montbeliarde'],
      birth: 42, matureF: 680, matureM: 1050, slaughter: 620, milk: 6500, fat: 3.9, protein: 3.4, nemMult: 1.2),
  BreedRef('brownswiss', 'Esmer (Brown Swiss)', 'sigir', ['esmer', 'montofon', 'montafon', 'brown swiss', 'brownswiss', 'braunvieh', 'pardo suizo', 'parda'],
      src: _omu, birth: 42, matureF: 600, matureM: 950, slaughter: 600, milk: 6000, fat: 3.9, protein: 3.5, nemMult: 1.2),
  BreedRef('jersey', 'Jersey', 'sigir', ['jersey'],
      src: _omu, birth: 21, matureF: 375, matureM: 650, slaughter: 380, milk: 4500, fat: 5.0, protein: 3.8, nemMult: 1.2),
  BreedRef('angus', 'Angus', 'sigir', ['angus', 'aberdeen'], src: _omu, birth: 28, matureF: 600, matureM: 900, slaughter: 560),
  BreedRef('hereford', 'Hereford', 'sigir', ['hereford'], src: _omu, birth: 36, matureF: 700, matureM: 950, slaughter: 560),
  BreedRef('limousin', 'Limousin', 'sigir', ['limousin', 'limuzin'], src: _omu, birth: 40, matureF: 650, matureM: 1050, slaughter: 640),
  BreedRef('charolais', 'Charolais', 'sigir', ['charolais', 'sarole', 'charole'], src: _omu, birth: 45, matureF: 800, matureM: 1200, slaughter: 700),
  BreedRef('zavot', 'Zavot', 'sigir', ['zavot'],
      src: _omu, birth: 25, matureF: 350, matureM: 550, slaughter: 400, milk: 1800, lactDays: 270, fat: 4.0, protein: 3.4, nemMult: 1.1),
  BreedRef('gak', 'Güney Anadolu Kırmızısı', 'sigir', ['guney anadolu kirmizisi', 'gak', 'guney sari kirmizisi', 'gsk', 'kilis', 'halep'],
      src: _omu, birth: 25, matureF: 420, matureM: 550, slaughter: 380, milk: 2000, lactDays: 270, fat: 4.0, protein: 3.6),
  BreedRef('dak', 'Doğu Anadolu Kırmızısı', 'sigir', ['dogu anadolu kirmizisi', 'dak'],
      src: _dak, birth: 19, matureF: 280, matureM: 310, slaughter: 280, milk: 1100, lactDays: 210, fat: 4.5, protein: 3.6),
  BreedRef('boz', 'Boz Irk', 'sigir', ['boz irk', 'bozirk', 'boz'],
      src: _omu, birth: 22, matureF: 300, matureM: 425, slaughter: 330, milk: 1100, lactDays: 240, fat: 4.2, protein: 3.6),
  BreedRef('yerlikara', 'Yerli Kara', 'sigir', ['yerli kara', 'yerlikara'],
      src: _omu, birth: 15, matureF: 200, matureM: 300, slaughter: 230, milk: 900, lactDays: 200, fat: 4.5, protein: 3.6),
  // ---- Manda
  BreedRef('murrah', 'Murrah', 'manda', ['murrah'],
      birth: 33, matureF: 550, matureM: 750, slaughter: 450, milk: 2000, lactDays: 300, fat: 7.0, protein: 4.2),
  BreedRef('akdenizmanda', 'Akdeniz (İtalyan) Mandası', 'manda', ['akdeniz', 'italyan', 'mediterranea', 'mediterranean'],
      birth: 35, matureF: 600, matureM: 800, slaughter: 450, milk: 2200, lactDays: 270, fat: 8.0, protein: 4.5),
  BreedRef('anadolumanda', 'Anadolu Mandası', 'manda', ['anadolu mandasi', 'anadolu manda', 'manda', 'yerli manda'],
      birth: 28, matureF: 420, matureM: 600, slaughter: 400, milk: 1000, lactDays: 250, fat: 7.5, protein: 4.4),
  // ---- Koyun
  BreedRef('akkaraman', 'Akkaraman', 'koyun', ['akkaraman'],
      src: _tagem, birth: 4.5, matureF: 50, matureM: 62, slaughter: 40, milk: 55, lactDays: 140, fat: 6.5, protein: 5.5),
  BreedRef('morkaraman', 'Morkaraman', 'koyun', ['morkaraman', 'kizil karaman'],
      src: _tagem, birth: 3.7, matureF: 50, matureM: 70, slaughter: 40, milk: 60, lactDays: 126, fat: 6.5, protein: 5.5),
  BreedRef('ivesi', 'İvesi (Awassi)', 'koyun', ['ivesi', 'awassi'],
      src: _tagem, birth: 4.5, matureF: 50, matureM: 74, slaughter: 42, milk: 172, lactDays: 185, fat: 6.8, protein: 5.6),
  BreedRef('kivircik', 'Kıvırcık', 'koyun', ['kivircik'],
      src: _tagem, birth: 3.9, matureF: 50, matureM: 65, slaughter: 35, milk: 83, lactDays: 180, fat: 6.5, protein: 5.5),
  BreedRef('merinos', 'Merinos (Karacabey / Konya)', 'koyun', ['merinos', 'merino', 'karacabey'],
      src: _tagem, birth: 4.4, matureF: 62, matureM: 90, slaughter: 45, milk: 78, lactDays: 140, fat: 6.5, protein: 5.5),
  BreedRef('sakiz', 'Sakız', 'koyun', ['sakiz', 'chios'],
      src: _tagem, birth: 3.1, matureF: 50, matureM: 70, slaughter: 38, milk: 190, lactDays: 190, fat: 6.5, protein: 5.5),
  BreedRef('lacaune', 'Lacaune', 'koyun', ['lacaune'],
      birth: 4.0, matureF: 70, matureM: 95, slaughter: 42, milk: 280, lactDays: 165, fat: 7.0, protein: 5.5),
  BreedRef('assaf', 'Assaf', 'koyun', ['assaf'],
      birth: 4.5, matureF: 70, matureM: 95, slaughter: 45, milk: 350, lactDays: 200, fat: 6.5, protein: 5.5),
  BreedRef('karayaka', 'Karayaka', 'koyun', ['karayaka'],
      src: _tagem, birth: 3.4, matureF: 40, matureM: 55, slaughter: 35, milk: 45, lactDays: 130, fat: 6.5, protein: 5.5),
  BreedRef('romanov', 'Romanov', 'koyun', ['romanov'], birth: 3.0, matureF: 45, matureM: 60, slaughter: 38),
  BreedRef('suffolk', 'Suffolk', 'koyun', ['suffolk'], birth: 5.5, matureF: 85, matureM: 120, slaughter: 50),
  BreedRef('texel', 'Texel', 'koyun', ['texel'], birth: 5.0, matureF: 75, matureM: 110, slaughter: 48),
  // ---- Keçi
  BreedRef('saanen', 'Saanen', 'keci', ['saanen', 'sanen'],
      birth: 3.6, matureF: 60, matureM: 85, slaughter: 30, milk: 700, lactDays: 270, fat: 3.4, protein: 3.0),
  BreedRef('alpin', 'Alpin', 'keci', ['alpin', 'alpine'],
      birth: 3.5, matureF: 60, matureM: 80, slaughter: 30, milk: 650, lactDays: 270, fat: 3.6, protein: 3.1),
  BreedRef('sam', 'Şam (Damascus)', 'keci', ['sam', 'damascus', 'shami', 'damaskus'],
      birth: 3.6, matureF: 60, matureM: 85, slaughter: 30, milk: 450, lactDays: 240, fat: 4.0, protein: 3.4),
  BreedRef('kilis', 'Kilis Keçisi', 'keci', ['kilis'],
      src: _tagem, birth: 2.9, matureF: 40, matureM: 60, slaughter: 28, milk: 217, lactDays: 227, fat: 4.2, protein: 3.4),
  BreedRef('honamli', 'Honamlı', 'keci', ['honamli'],
      src: _tagem, birth: 3.3, matureF: 72, matureM: 97, slaughter: 30, milk: 175, lactDays: 270, fat: 4.5, protein: 3.5),
  BreedRef('kil', 'Kıl Keçisi', 'keci', ['kil', 'kil kecisi', 'kara keci', 'yerli keci'],
      src: _tagem, birth: 3.0, matureF: 52, matureM: 67, slaughter: 25, milk: 98, lactDays: 183, fat: 4.5, protein: 3.5),
  BreedRef('ankara', 'Ankara Keçisi (Tiftik)', 'keci', ['ankara', 'tiftik', 'angora'], src: _tagem, birth: 2.6, matureF: 35, matureM: 45, slaughter: 20),
  BreedRef('boer', 'Boer', 'keci', ['boer'], birth: 4.0, matureF: 85, matureM: 115, slaughter: 35),
];

List<BreedRef> breedsOf(String species) => breedTable.where((b) => b.species == species).toList();

/// Serbest yazılmış ırk adını tablodaki ırkla eşleştirir. Bulamazsa null (o zaman ırka göre değerlendirme yapılmaz).
BreedRef? matchBreed(String species, String breedText) {
  final n = ' ${normalize(breedText)} ';
  if (n.trim().isEmpty) return null;
  // Melez ise ırka göre kesin değerlendirme yapılmaz.
  if (n.contains(' melez ') || n.contains(' cross ') || n.contains(' kreuzung ') || n.contains(' cruce ') || n.contains(' cruzado ')) {
    return null;
  }
  for (final b in breedTable) {
    if (b.species != species) continue;
    for (final a in b.aliases) {
      if (a.length <= 4 ? n.contains(' $a ') : n.contains(a)) return b;
    }
  }
  return null;
}

// =================================================================== Yaşa göre gelişim (referans eğri)

/// von Bertalanffy W(t) = A·(1 − B·e^(−k·t))³, t ay. B doğum ağırlığından bulunur.
/// k değerleri tür için yönetim hedeflerine göre ayarlandı:
/// sığır: 13. ay %55, 24. ay %82 (NASEM 2021 düve hedefleri); manda: 24. ay %55;
/// koyun: 8. ay ~%69 (kuzu koç katımı %65-70 önerisi); keçi: 9. ay ~%65.
double _kOf(String species) => switch (species) {
      'sigir' => 0.0936,
      'manda' => 0.050,
      'koyun' => 0.20,
      'keci' => 0.18,
      _ => 0.0936,
    };

double matureOf(BreedRef b, String sex) => sex == 'Dişi' ? b.matureF : b.matureM;

double refWeightAt(BreedRef b, String sex, double ageMonths) {
  final a = matureOf(b, sex);
  final bb = 1 - _pw(b.birth / a, 1 / 3);
  final x = 1 - bb * math.exp(-_kOf(b.species) * math.max(0, ageMonths));
  return a * x * x * x;
}

/// Gelişim değerlendirmesi: düşük (<%85), normal (%85–115), yüksek (>%115) — referansın etrafındaki aralık.
enum GrowthLevel { low, normal, high }

GrowthLevel growthLevel(double ratio) => ratio < 0.85 ? GrowthLevel.low : (ratio > 1.15 ? GrowthLevel.high : GrowthLevel.normal);

/// Karşılaştırma durumu: hedefin altında (<%90), aralığında (%90–110), üzerinde (>%110).
enum TargetStatus { below, within, above }

TargetStatus targetStatus(double ratio) => ratio < 0.90 ? TargetStatus.below : (ratio > 1.10 ? TargetStatus.above : TargetStatus.within);

// =================================================================== Ortak: metabolik protein arzı

/// NRC: TDN ≈ ME(Mcal)/3,615 (ME = 0,82·DE, DE = 4,409·TDN). Mikrobiyal ham protein = min(0,13·TDN, 0,85·RDP).
/// MP = 0,64·MCP + 0,80·RUP. Rasyon protein yıkılabilirliği bilinmediği için RDP %65, RUP %35 varsayılır.
double mpSupplyG(RationNutrition r) {
  final tdnG = r.meMj / 4.184 / 3.615 * 1000;
  final rdp = r.cpG * 0.65, rup = r.cpG * 0.35;
  final mcp = math.min(0.13 * tdnG, 0.85 * rdp);
  return 0.64 * mcp + 0.80 * rup;
}

double _mcal(double mj) => mj / 4.184;

double _nem(double me) => 1.37 * me - 0.138 * me * me + 0.0105 * me * me * me - 1.12; // Mcal/kg KM, ME Mcal/kg KM
double _neg(double me) => 1.42 * me - 0.174 * me * me + 0.0122 * me * me * me - 1.65;

// =================================================================== Büyüme tahmini (rasyonun desteklediği)

class GrowthPrediction {
  final double adg; // kg/gün, rasyonun desteklediği
  final double adgEnergy;
  final double adgProtein;
  final String limiting; // 'energy' | 'protein' | 'maintenance'
  final double dmiUsed; // hesapta kullanılan KM
  final double? dmiCapacity; // tahmini tüketim kapasitesi
  final List<String> warnings; // çevirisi yapılacak Türkçe anahtarlar
  const GrowthPrediction({
    required this.adg,
    required this.adgEnergy,
    required this.adgProtein,
    required this.limiting,
    required this.dmiUsed,
    required this.dmiCapacity,
    required this.warnings,
  });
}

GrowthPrediction predictGrowth({
  required String species,
  required String sex,
  required double bw,
  required RationNutrition ration,
  BreedRef? breed,
  double? finalWeight, // besi sonu / hedef ağırlık
}) {
  final warnings = <String>[];
  if (species == 'sigir' || species == 'manda') {
    final me = _mcal(ration.meDensity);
    final nem = math.max(0.3, _nem(me));
    final neg = math.max(0.05, _neg(me));
    final sbw = 0.96 * bw;
    final male = sex == 'Erkek';
    final nemReq = 0.077 * _pw(sbw, 0.75) * (breed?.nemMult ?? 1.0) * (male ? 1.15 : 1.0);
    // Tüketim kapasitesi (NRC 2000, büyüyen sığır)
    final cap = _pw(sbw, 0.75) * (0.2435 * nem - 0.0466 * nem * nem - 0.1128) / nem;
    var dmi = ration.dmKg;
    if (cap > 0 && dmi > cap * 1.15) {
      warnings.add('Verilen yem, hayvanın tahmini yiyebileceği miktarın üzerinde. Hesapta tüketim kapasitesi kullanıldı; artan yem kalıyorsa gerçek tüketim daha düşüktür.');
      dmi = cap * 1.15;
    }
    if (ration.ndfPct > 0 && ration.ndfPct < 20) {
      warnings.add('Rasyonda lif (NDF) çok düşük; asidoz ve işkembe sorunları riski. Kaba yem oranını veteriner veya besleme uzmanıyla gözden geçirin.');
    }
    if (ration.ndfKg > bw * 0.012 * 1.1) {
      warnings.add('Rasyon çok lifli; hayvan bu kadar kaba yemi tüketemeyebilir ve gelişim düşük kalabilir.');
    }
    final fm = nemReq / nem; // bakım için gereken KM
    final fsbw = 0.96 * (finalWeight ?? (breed == null ? 550 : (male ? breed.slaughter : breed.matureF)));
    final eqsbw = sbw * 478 / fsbw;
    double adgE;
    String limiting = 'energy';
    if (dmi <= fm) {
      // Bakım bile karşılanmıyor: kilo kaybı (1 kg canlı ağırlık kaybı ≈ 5 Mcal NEm varsayımı)
      adgE = -(fm - dmi) * nem / 5.0;
      limiting = 'maintenance';
      warnings.add('Rasyon bakım ihtiyacını karşılamıyor; hayvan kilo kaybedebilir.');
    } else {
      final re = (dmi - fm) * neg;
      adgE = 13.91 * _pw(re, 0.9116) * _pw(eqsbw, -0.6837);
    }
    // Protein: MP gereksinimi (NRC 2000)
    final rn = RationNutrition(
        asFedKg: ration.asFedKg,
        dmKg: dmi,
        cpG: ration.cpG * (ration.dmKg <= 0 ? 0 : dmi / ration.dmKg),
        meMj: ration.meMj * (ration.dmKg <= 0 ? 0 : dmi / ration.dmKg),
        ndfKg: ration.ndfKg,
        unknownFeeds: ration.unknownFeeds,
        tableFeeds: ration.tableFeeds);
    final mp = mpSupplyG(rn);
    final mpm = 3.8 * _pw(sbw, 0.75);
    final eff = eqsbw <= 300 ? 0.834 - 0.00114 * eqsbw : 0.492;
    double mpNeed(double adg) {
      if (adg <= 0) return mpm.toDouble();
      final reG = 0.0635 * _pw(0.891 * eqsbw, 0.75) * _pw(0.956 * adg, 1.097);
      final npg = adg * (268 - 29.4 * reG / adg);
      return mpm + math.max(0, npg) / eff;
    }

    double adgP;
    if (mp <= mpm) {
      adgP = 0;
    } else {
      var lo = 0.0, hi = 3.0;
      for (var i = 0; i < 40; i++) {
        final mid = (lo + hi) / 2;
        if (mpNeed(mid) > mp) {
          hi = mid;
        } else {
          lo = mid;
        }
      }
      adgP = lo;
    }
    var adg = adgE;
    if (adgE > 0 && adgP < adgE) {
      adg = adgP;
      limiting = 'protein';
    }
    return GrowthPrediction(
        adg: adg, adgEnergy: adgE, adgProtein: adgP, limiting: limiting, dmiUsed: dmi, dmiCapacity: cap.toDouble(), warnings: warnings);
  }

  // ---- Koyun / keçi (NRC 2007; keçide Luo ve ark. 2004)
  final goat = species == 'keci';
  final mem = (goat ? 0.485 : 0.43) * _pw(bw, 0.75); // MJ ME/gün
  const meg = 23.5; // MJ ME / kg canlı ağırlık artışı (keçi 23,1; kuzu ~24)
  final capPct = goat ? 0.04 : 0.04; // KM tüketimi canlı ağırlığın ~%3–4'ü
  var dmi = ration.dmKg;
  final cap = bw * capPct;
  if (dmi > cap * 1.15) {
    warnings.add('Verilen yem, hayvanın tahmini yiyebileceği miktarın üzerinde. Hesapta tüketim kapasitesi kullanıldı; artan yem kalıyorsa gerçek tüketim daha düşüktür.');
    dmi = cap * 1.15;
  }
  final scale = ration.dmKg <= 0 ? 0.0 : dmi / ration.dmKg;
  final meIn = ration.meMj * scale;
  String limiting = 'energy';
  final adgE = (meIn - mem) / meg;
  if (adgE < 0) {
    limiting = 'maintenance';
    warnings.add('Rasyon bakım ihtiyacını karşılamıyor; hayvan kilo kaybedebilir.');
  }
  final rn = RationNutrition(
      asFedKg: ration.asFedKg,
      dmKg: dmi,
      cpG: ration.cpG * scale,
      meMj: meIn,
      ndfKg: ration.ndfKg * scale,
      unknownFeeds: ration.unknownFeeds,
      tableFeeds: ration.tableFeeds);
  final mp = mpSupplyG(rn);
  final mpm = 3.07 * _pw(bw, 0.75); // g/gün
  final adgP = math.max(0.0, (mp - mpm) / 290); // 290 g MP / kg artış
  var adg = adgE;
  if (adgE > 0 && adgP < adgE) {
    adg = adgP;
    limiting = 'protein';
  }
  return GrowthPrediction(
      adg: adg, adgEnergy: adgE, adgProtein: adgP, limiting: limiting, dmiUsed: dmi, dmiCapacity: cap, warnings: warnings);
}

// =================================================================== Süt: laktasyon eğrisi (Wood)

class WoodParams {
  final double a, b, c;
  final int days;
  const WoodParams(this.a, this.b, this.c, this.days);
  double at(num t) => t <= 0 ? 0 : a * _pw(t, b) * math.exp(-c * t);
  int get peakDay => (b / c).round();
}

/// Irkın laktasyon verimine ve doğum sayısına göre Wood eğrisi.
/// Şekil (b, c) tür ve ilk/çok doğum için literatürdeki tipik değerler; a, toplam verime eşitlenir.
/// İlk laktasyon ergin verimin ~%80'i, ikinci ~%92'si (sığır).
WoodParams woodFor(BreedRef breed, int parity) {
  final sp = breed.species;
  final first = parity <= 1;
  final (b, c) = switch (sp) {
    'sigir' => first ? (0.15, 0.0025) : (0.22, 0.0042),
    'manda' => first ? (0.15, 0.0032) : (0.20, 0.0045),
    'koyun' => first ? (0.12, 0.0060) : (0.15, 0.0070),
    _ => first ? (0.14, 0.0035) : (0.18, 0.0040), // keçi
  };
  final pf = switch (sp) {
    'sigir' => parity <= 1 ? 0.80 : (parity == 2 ? 0.92 : 1.0),
    'manda' => parity <= 1 ? 0.85 : (parity == 2 ? 0.95 : 1.0),
    _ => parity <= 1 ? 0.85 : (parity == 2 ? 0.95 : 1.0),
  };
  final total = (breed.milk ?? 0) * pf;
  var unit = 0.0;
  for (var t = 1; t <= breed.lactDays; t++) {
    unit += _pw(t, b) * math.exp(-c * t);
  }
  final a = unit <= 0 ? 0.0 : total / unit;
  return WoodParams(a, b, c, breed.lactDays);
}

int gestationLength(String species) => switch (species) { 'sigir' => 283, 'manda' => 310, _ => 150 };

/// Gebeliğin ilerlemesiyle süt düşüşü (sığır/manda): gebeliğin 150. gününden sonra günde ~%0,15, en çok %20.
double pregnancyMilkFactor(String species, int? gestDay) {
  if (gestDay == null) return 1;
  if (species != 'sigir' && species != 'manda') return 1;
  if (gestDay <= 150) return 1;
  return 1 - math.min(0.20, 0.0015 * (gestDay - 150));
}

// =================================================================== Süt: rasyonun desteklediği verim

class MilkSupport {
  final double milk; // kg/gün (≈ litre)
  final double milkEnergy;
  final double milkProtein;
  final String limiting; // 'energy' | 'protein'
  final double? dmiCapacity;
  final List<String> warnings;
  const MilkSupport(this.milk, this.milkEnergy, this.milkProtein, this.limiting, this.dmiCapacity, this.warnings);
}

MilkSupport predictMilkSupport({
  required String species,
  required double bw,
  required RationNutrition ration,
  required double fat,
  required double protein,
  required double matureF,
  int? gestDay,
  int? dim,
  double? currentMilk,
}) {
  final warnings = <String>[];
  final me = _mcal(ration.meDensity);
  final neld = 0.703 * me - 0.19; // Mcal/kg KM (NRC 2001)
  final small = species == 'koyun' || species == 'keci';
  final nelm = (small ? 0.075 : 0.08) * _pw(bw, 0.75);
  var nelp = 0.0, mpp = 0.0;
  if (!small && gestDay != null && gestDay >= 190) {
    final cbw = 0.06275 * matureF;
    nelp = (0.00318 * gestDay - 0.0352) * (cbw / 45) / 0.218;
    mpp = (0.69 * gestDay - 69.2) * (cbw / 45) / 0.33;
  }
  final nelPerKg = 0.0929 * fat + 0.0547 * protein + 0.192;
  double? cap;
  var dmi = ration.dmKg;
  if (!small) {
    // NRC 2001 KM tüketimi: (0,372·FCM + 0,0968·BW^0,75) · (1 − e^(−0,192·(hafta + 3,67)))
    final m = currentMilk ?? 20;
    final fcm = m * (0.4 + 0.15 * fat);
    final wol = (dim ?? 100) / 7;
    cap = (0.372 * fcm + 0.0968 * _pw(bw, 0.75)) * (1 - math.exp(-0.192 * (wol + 3.67)));
    if (dmi > cap * 1.10) {
      warnings.add('Verilen yem, ineğin tahmini yiyebileceği miktarın üzerinde. Hesapta tüketim kapasitesi kullanıldı; artan yem kalıyorsa gerçek tüketim daha düşüktür.');
      dmi = cap * 1.10;
    }
    if (ration.ndfPct > 0 && ration.ndfPct < 25) {
      warnings.add('Süt hayvanı rasyonunda NDF %25\'in altında; süt yağı düşebilir ve asidoz riski artar.');
    }
  } else {
    cap = bw * 0.045;
    if (dmi > cap * 1.15) {
      warnings.add('Verilen yem, hayvanın tahmini yiyebileceği miktarın üzerinde. Hesapta tüketim kapasitesi kullanıldı; artan yem kalıyorsa gerçek tüketim daha düşüktür.');
      dmi = cap * 1.15;
    }
  }
  final scale = ration.dmKg <= 0 ? 0.0 : dmi / ration.dmKg;
  final milkE = math.max(0.0, (dmi * neld - nelm - nelp) / nelPerKg);
  final rn = RationNutrition(
      asFedKg: ration.asFedKg,
      dmKg: dmi,
      cpG: ration.cpG * scale,
      meMj: ration.meMj * scale,
      ndfKg: ration.ndfKg * scale,
      unknownFeeds: ration.unknownFeeds,
      tableFeeds: ration.tableFeeds);
  final mp = mpSupplyG(rn);
  final mpm = (small ? 3.07 : 3.8) * _pw(bw, 0.75);
  final mpPerKg = protein * 10 / 0.67;
  final milkP = math.max(0.0, (mp - mpm - mpp) / mpPerKg);
  final limiting = milkP < milkE ? 'protein' : 'energy';
  if (dim != null && dim < 60) {
    warnings.add('Laktasyonun ilk haftalarında hayvan vücut yedeklerini kullanır; gerçek süt rasyonun desteklediğinden yüksek olabilir, bu dönemde kilo kaybı normaldir.');
  }
  return MilkSupport(math.min(milkE, milkP), milkE, milkP, limiting, cap, warnings);
}
