// Sesli kayıt: konuşma tanıyıcının yazıya çevirdiği Türkçe cümleyi bir kayda dönüştürür.
// Örnekler:
//   "1234 numara 480 kilo geldi"            → tartım
//   "1234'e 5 kilo arpa verdim"             → tek hayvana yem
//   "besi grubuna 40 kilo saman verdim"     → gruba yem
//   "1234 sabah 18 buçuk litre süt verdi"   → süt
//   "besi grubuna şap aşısı yapıldı"        → sağlık (grubun her hayvanına)
//   "1234 için veterinere 1500 lira ödedim" → gider
// Bu dosya ekran kodu içermez; böylece yüzlerce örnek cümleyle otomatik test edilebilir.
// Ayrıştırıcı hiçbir şeyi kendisi kaydetmez: sonuç her zaman kullanıcıya onaylatılır.
import '../data/models.dart';

enum VoiceKind { weigh, feed, milk, health, expense, unknown }

class VoiceCommand {
  final String heard;
  VoiceKind kind;
  Animal? animal;
  List<Animal> animalChoices; // birden fazla hayvan uyuyorsa (kullanıcı seçer)
  String? group; // gruba yem/süt/aşı/gider
  bool allAnimals; // "tüm hayvanlara"
  double? amount; // kg (tartım, yem), litre (süt), lira (gider)
  double? cost; // sağlık kaydında söylenen ücret
  bool perHead; // "hayvan başına 5 kilo"
  Feed? feed;
  List<Feed> feedChoices;
  String session; // Sabah | Akşam | Günlük
  String healthType; // HealthType
  String healthName;
  String expenseCategory;
  int daysAgo; // 0 bugün, 1 dün, 2 önceki gün

  VoiceCommand(this.heard)
      : kind = VoiceKind.unknown,
        animalChoices = [],
        allAnimals = false,
        perHead = false,
        feedChoices = [],
        session = 'Günlük',
        healthType = HealthType.asi,
        healthName = '',
        expenseCategory = 'Diğer',
        daysAgo = 0;

  bool get hasTarget => animal != null || group != null || allAnimals;

  /// Bu yorumun ne kadar eksiksiz olduğu (tanıyıcının alternatifleri arasından en iyisini seçmek için).
  int get score {
    var s = 0;
    if (kind != VoiceKind.unknown) s += 4;
    if (hasTarget) s += 3;
    if (animalChoices.length > 1) s += 1;
    if (amount != null) s += 2;
    if (kind == VoiceKind.feed && feed != null) s += 1;
    if (kind == VoiceKind.health && healthName.isNotEmpty) s += 1;
    return s;
  }
}

// ------------------------------------------------------------------ Yazı düzeltme

String trLower(String s) => s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

/// Türkçe harfleri sadeleştirir (ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u); karşılaştırmalar bununla yapılır.
String fold(String s) {
  const from = 'çğıöşüâîû';
  const to = 'cgiosuaiu';
  final b = StringBuffer();
  for (final ch in trLower(s).split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

List<String> _tokens(String text) {
  var t = fold(text);
  t = t.replaceAll('₺', ' lira ');
  t = t.replaceAll(RegExp(r"[’'`´]"), ' ');
  // "12ye", "tr34" → "12 ye", "tr 34"
  t = t.replaceAllMapped(RegExp(r'(\d)([a-z])'), (m) => '${m[1]} ${m[2]}');
  t = t.replaceAllMapped(RegExp(r'([a-z])(\d)'), (m) => '${m[1]} ${m[2]}');
  // Sayının içindeki nokta/virgül kalır, diğer noktalama boşluk olur
  t = t.replaceAllMapped(RegExp(r'(\d)[.,](\d)'), (m) => '${m[1]}\u0001${m[2]}');
  t = t.replaceAll(RegExp(r'[^a-z0-9\u0001]+'), ' ');
  t = t.replaceAll('\u0001', '.');
  return t.split(' ').where((w) => w.isNotEmpty).toList();
}

// ------------------------------------------------------------------ Sayılar

const _numWords = <String, int>{
  'altmis': 60, 'yetmis': 70, 'seksen': 80, 'doksan': 90, 'milyon': 1000000,
  'sekiz': 8, 'dokuz': 9, 'yirmi': 20, 'otuz': 30,
  'dort': 4, 'alti': 6, 'yedi': 7, 'elli': 50, 'kirk': 40,
  'iki': 2, 'bes': 5, 'bir': 1, 'uc': 3, 'on': 10, 'yuz': 100, 'bin': 1000,
};
final _numKeys = _numWords.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
// Sayıdan sonra gelebilecek ekler: "ikiye", "ona", "yüze"
const _numSuffix = {'', 'e', 'a', 'ye', 'ya', 'nolu', 'numara', 'numarali', 'lu', 'li'};

/// "dörtyüzseksen" → [4, 100, 80]; sayı değilse null.
List<int>? _wordNumberParts(String w) => _splitNumberWord(w)?.$1;

/// Sayı kelimesinin sonundaki ek ("ikiye" → "ye"); ek yoksa boş.
String _numberWordSuffix(String w) => _splitNumberWord(w)?.$2 ?? '';

(List<int>, String)? _splitNumberWord(String w) {
  final parts = <int>[];
  var rest = w;
  while (rest.isNotEmpty) {
    String? hit;
    for (final k in _numKeys) {
      if (rest.startsWith(k)) {
        hit = k;
        break;
      }
    }
    if (hit == null) break;
    parts.add(_numWords[hit]!);
    rest = rest.substring(hit.length);
  }
  if (parts.isEmpty || !_numSuffix.contains(rest)) return null;
  return (parts, rest);
}

double? _digitValue(String w) {
  if (!RegExp(r'^\d+([.]\d+)*$').hasMatch(w)) return null;
  // "1.500" (binlik) → 1500; "18.5" → 18,5
  final groups = w.split('.');
  if (groups.length > 2 || (groups.length == 2 && groups[1].length == 3 && groups[0].length <= 3 && groups[0] != '0')) {
    if (groups.skip(1).every((g) => g.length == 3)) return double.tryParse(groups.join());
  }
  return double.tryParse(w);
}

bool _isUnit(String w) => _unitOf(w) != null;

/// kg | l | tl | ton
String? _unitOf(String w) {
  if (w == 'kg' || w.startsWith('kilo') || w == 'kgs') return 'kg';
  if (w == 'lt' || w == 'l' || w.startsWith('litre') || w.startsWith('litr')) return 'l';
  if (w == 'tl' || w.startsWith('lira')) return 'tl';
  if (w == 'ton' || w == 'tonluk' || w == 'tonu') return 'ton';
  return null;
}

class _Num {
  double value;
  final int start;
  int end; // dahil
  String raw; // küpe karşılaştırması için rakamlar ("0012" gibi baştaki sıfırlar korunur)
  final bool digits;
  _Num(this.value, this.start, this.end, this.raw, this.digits);
}

/// Tek tek kelimeleri birleştirerek sayıları bulur: "dört yüz seksen beş" → 485, "on sekiz buçuk" → 18.5.
List<_Num> _numbers(List<String> w) {
  final out = <_Num>[];
  var i = 0;
  bool isNumberish(int j) =>
      j < w.length && (_digitValue(w[j]) != null || _wordNumberParts(w[j]) != null || w[j] == 'yarim');

  while (i < w.length) {
    final tok = w[i];
    final dv = _digitValue(tok);
    List<int>? parts = dv == null ? _wordNumberParts(tok) : null;

    // "yedi" fiil de olabilir ("arpa yedi"): sonrasında birim ya da sayı yoksa ve önünde sayı yoksa fiildir
    if (parts != null && tok == 'yedi') {
      final next = i + 1 < w.length ? w[i + 1] : '';
      final prevNum = i > 0 && _wordNumberParts(w[i - 1]) != null;
      if (!prevNum && !_isUnit(next) && !isNumberish(i + 1) && !next.startsWith('numara') && next != 'nolu' && next != 'bucuk') {
        parts = null;
      }
    }
    // Tek başına "bir" çoğu zaman sayı değil ("bir hayvan"); birimden önceyse 1'dir
    if (parts != null && tok == 'bir' && !(i + 1 < w.length && (_isUnit(w[i + 1]) || _wordNumberParts(w[i + 1]) != null))) {
      parts = null;
    }

    if (dv != null) {
      var n = _Num(dv, i, i, tok.contains('.') ? '' : tok, true);
      // "2 bin 500", "3 yüz"
      var j = i + 1;
      if (j < w.length && (w[j] == 'bin' || w[j] == 'yuz' || w[j] == 'milyon')) {
        var total = 0.0;
        var cur = dv;
        while (j < w.length) {
          final p = _wordNumberParts(w[j]);
          final dj = _digitValue(w[j]);
          if (p != null && p.length == 1 && (p[0] == 1000 || p[0] == 1000000)) {
            total += (cur == 0 ? 1 : cur) * p[0];
            cur = 0;
          } else if (p != null && p.length == 1 && p[0] == 100) {
            cur = (cur == 0 ? 1 : cur) * 100;
          } else if (dj != null && j > i + 1 && (cur == 0 || (cur % 100 == 0 && dj < 100))) {
            cur += dj; // "2 bin 500", "4 yüz 80"
          } else if (p != null && p.every((x) => x < 100)) {
            cur += p.fold(0, (a, b) => a + b);
          } else {
            break;
          }
          j++;
        }
        n = _Num(total + cur, i, j - 1, '', true);
      }
      out.add(n);
      i = n.end + 1;
    } else if (parts != null || tok == 'yarim') {
      // Kelimeyle söylenmiş sayı; ardışık sayı kelimelerini birleştir
      var total = 0;
      var cur = 0;
      var j = i;
      var ok = true;
      bool addPart(int v) {
        if (v == 1000 || v == 1000000) {
          total += (cur == 0 ? 1 : cur) * v;
          cur = 0;
          return true;
        }
        if (v == 100) {
          if (cur % 1000 >= 100) return false;
          cur = (cur == 0 ? 1 : cur) * 100;
          return true;
        }
        final rem = cur % 100;
        if (v >= 10 && rem != 0) return false; // "yirmi otuz"
        if (v < 10 && rem % 10 != 0) return false; // "beş üç"
        cur += v;
        return true;
      }

      if (tok == 'yarim') {
        out.add(_Num(0.5, i, i, '', false));
        i++;
        continue;
      }
      while (j < w.length && ok) {
        final p = j == i ? parts! : _wordNumberParts(w[j]);
        if (p == null) break;
        final saveT = total, saveC = cur;
        for (final v in p) {
          if (!addPart(v)) {
            ok = false;
            break;
          }
        }
        if (!ok) {
          if (j == i) {
            // tek kelimenin kendi içinde tutarsız ("beşüç"): sayı sayma
            total = 0;
            cur = 0;
          } else {
            total = saveT;
            cur = saveC;
          }
          break;
        }
        j++;
        // ekli kelime sayıyı bitirir ("ikiye", "ona")
        if (_numberWordSuffix(w[j - 1]).isNotEmpty) break;
      }
      if (j == i) {
        i++;
        continue;
      }
      final v = (total + cur).toDouble();
      out.add(_Num(v, i, j - 1, v.toInt().toString(), false));
      i = j;
    } else {
      i++;
    }
  }

  // Ondalık: "18 buçuk", "18 virgül 5", "18 nokta 5"
  for (var k = 0; k < out.length; k++) {
    final n = out[k];
    final after = n.end + 1;
    if (after < w.length && w[after] == 'bucuk') {
      n.value += 0.5;
      n.end = after;
      n.raw = '';
    } else if (after < w.length && (w[after] == 'virgul' || w[after] == 'nokta') && k + 1 < out.length && out[k + 1].start == after + 1) {
      final frac = out[k + 1];
      final digits = frac.raw.isEmpty ? frac.value.toInt().toString() : frac.raw;
      n.value = n.value + int.parse(digits) / _pow10(digits.length);
      n.end = frac.end;
      n.raw = '';
      out.removeAt(k + 1);
    }
  }
  return out;
}

double _pow10(int n) {
  var v = 1.0;
  for (var i = 0; i < n; i++) {
    v *= 10;
  }
  return v;
}

/// Ayrıştırıcının sayı okuyucusu (testler ve onay ekranı için): cümledeki sayılar sırasıyla.
List<double> numbersIn(String text) => [for (final n in _numbers(_tokens(text))) n.value];

// ------------------------------------------------------------------ Anahtar kelimeler

bool _any(List<String> w, List<String> prefixes) => w.any((x) => prefixes.any((p) => x.startsWith(p)));

const _weighWords = ['geldi', 'tart', 'agirli', 'cekti', 'kilosu', 'kilosunu'];
const _feedWords = ['verdi', 'verildi', 'verdik', 'verelim', 'yemle', 'yemled', 'attim', 'koydum', 'yedirdi'];
const _milkWords = ['sut', 'sagd', 'sagil', 'sagim', 'sagmis'];
const _vaccineWords = ['asi', 'asila'];
const _treatWords = ['tedavi', 'ilac', 'igne', 'antibiyotik', 'serum', 'hasta', 'iltihap', 'ishal', 'ates'];
const _examWords = ['muayene', 'kontrol', 'bakti', 'baktirdim'];
const _payWords = ['oded', 'odedi', 'odendi', 'harca', 'masraf', 'gider', 'tuttu', 'ucret', 'parasi', 'parayi', 'fatura'];
const _allWords = ['tum', 'butun', 'hepsi', 'hepsin', 'herkes', 'tamami', 'tamamin'];
const _perHeadWords = ['basina', 'basi', 'tanesine', 'herbirine', 'birine'];

/// Bilinen aşılar: söylenen (sadeleştirilmiş) kelime → kayıtta görünecek ad.
const _vaccines = <String, String>{
  'sap': 'Şap',
  'brusel': 'Brusella',
  'brucel': 'Brusella',
  'sarbon': 'Şarbon',
  'cicek': 'Çiçek',
  'enterotoksemi': 'Enterotoksemi',
  'nodul': 'Nodüler ekzantem (LSD)',
  'lsd': 'Nodüler ekzantem (LSD)',
  'lumpy': 'Nodüler ekzantem (LSD)',
  'ppr': 'PPR (Küçük ruminant vebası)',
  'veba': 'PPR (Küçük ruminant vebası)',
  'ibr': 'IBR',
  'bvd': 'BVD',
  'pastor': 'Pastörella',
  'pasteur': 'Pastörella',
  'kuduz': 'Kuduz',
  'mavi': 'Mavi dil',
  'karma': 'Karma aşı',
  'theiler': 'Theileria',
  'teiler': 'Theileria',
  'clostr': 'Klostridyum',
  'klostr': 'Klostridyum',
};

/// Hayvan türü kelimeleri (sağlık kaydının adına girmesin): "koyuna", "ineğe"
const _animalWords = ['inek', 'ineg', 'koyun', 'keci', 'manda', 'dana', 'tosun', 'duve', 'boga', 'kuzu', 'oglak', 'sigir', 'buzag', 'koc', 'teke', 'hayvan'];

const _filler = {
  'hayvan', 'hayvana', 'hayvanin', 'hayvanina', 'hayvanlara', 'hayvanlarin', 'numara', 'numarali', 'numarasi', 'nolu',
  'no', 'kupe', 'kupeli', 'bugun', 'dun', 'evvelsi', 'onceki', 'gun', 'sabah', 'aksam', 'ogle', 'ogleden', 'sonra',
  'yapildi', 'yaptim', 'yaptik', 'yapti', 'yap', 'verdim', 'verildi', 'verdik', 'oldu', 'icin', 've', 'de', 'da',
  'ile', 'bir', 'tane', 'e', 'a', 'ye', 'ya', 'nin', 'nun', 'in', 'un', 'lu', 'li', 'tr', 'grubu', 'grubuna', 'grup',
  'grubundaki', 'kilo', 'kg', 'litre', 'lira', 'tl', 'asi', 'asisi', 'asilari', 'asiladim', 'asilandi', 'asilama',
  'asiladik', 'tedavi', 'tedavisi', 'basladi', 'basladim', 'ettim', 'edildi', 'uygulandi', 'uyguladim', 'vurdum',
  'vuruldu', 'yapilan', 'cagirdim', 'cagirdik', 'geldi', 'gelip', 'ona', 'buna', 'suna', 'ben', 'biz', 'olarak', 'kayit', 'kaydet', 'ekle', 'yaz', 'bu', 'su', 'o', 'ne', 'tum',
  'butun', 'hepsine', 'hepsi', 'hayvanlar', 'bucuk', 'virgul', 'nokta', 'igne', 'ignesi', 'ilac', 'ilaci', 'veteriner',
  'veterinere', 'odedim', 'odendi', 'ucret', 'ucreti', 'para', 'masraf', 'gider', 'muayene', 'muayenesi',
};

// ------------------------------------------------------------------ Eşleştirme

String _digitsOf(String tag) => tag.replaceAll(RegExp(r'\D'), '');

/// Rakam dizisine uyan hayvanlar: önce küpenin tüm rakamları; yoksa son sayı grubu ya da sondaki rakamlar
/// (birden fazla hayvana uyuyorsa hepsi döner, kullanıcı seçer).
List<Animal> _animalsForDigits(List<Animal> pool, String c) {
  if (c.isEmpty) return [];
  final exact = pool.where((a) => _digitsOf(a.tag) == c).toList();
  if (exact.isNotEmpty) return exact;
  final n = int.tryParse(c);
  return pool.where((a) {
    final g = a.tag.split(RegExp(r'\D+')).where((s) => s.isNotEmpty).toList();
    if (n != null && g.isNotEmpty && int.tryParse(g.last) == n) return true;
    final d = _digitsOf(a.tag);
    // "12 numara" → küpesi …0012 ile biten hayvan (son dört rakam)
    if (n != null && c.length <= 4 && d.length >= 4 && int.tryParse(d.substring(d.length - 4)) == n) return true;
    return c.length >= 3 && d.length >= 3 && (d.endsWith(c) || c.endsWith(d));
  }).toList();
}

/// Küpe numarasına (tam ya da son rakamlar) uyan hayvanlar. Asistan da kullanır.
List<Animal> animalsByNumber(List<Animal> pool, String digits) => _animalsForDigits(pool, digits);

/// Cümlede adı geçen hayvanlar.
List<Animal> animalsByName(String text, List<Animal> pool) => _matchNames(_tokens(text), pool);

/// Cümledeki sayılar (ham rakamlarıyla): küpe araması için.
List<String> numberTokensIn(String text) => [
      for (final n in _numbers(_tokens(text)))
        if (n.raw.isNotEmpty) n.raw else if (n.value == n.value.roundToDouble()) n.value.toInt().toString()
    ];

/// Kelime, aranan sözcükle başlıyor mu (Türkçe ekleri tolere eder: "arpayı", "sarıkız'a")
bool _wordHits(String token, String word) {
  if (word.length < 2) return token == word;
  if (token == word) return true;
  if (token.startsWith(word) && token.length - word.length <= 5 && word.length >= 3) return true;
  // "silaj" ↔ "silaji"
  if (word.startsWith(token) && token.length >= 4 && word.length - token.length <= 2) return true;
  return false;
}

const _genericFeedWords = {'yem', 'yemi', 'yemler', 'kuru', 'taze', 'kaba', 'karma', 'ezme', 'ezmesi', 'kirma', 'kirmasi'};

List<Feed> _matchFeeds(List<String> w, List<Feed> feeds, Set<int> used) {
  var best = 0.0;
  var hits = <Feed>[];
  final usable = [for (var i = 0; i < w.length; i++) if (!used.contains(i)) i];
  for (final f in feeds) {
    final words = fold(f.name).split(RegExp(r'[^a-z0-9]+')).where((x) => x.isNotEmpty).toList();
    var score = 0.0;
    for (final fw in words) {
      final weight = _genericFeedWords.contains(fw) ? 0.3 : 1.0;
      if (usable.any((i) => _wordHits(w[i], fw))) score += weight;
    }
    if (score < 0.9) continue; // sadece "yem" kelimesi yetmez
    // tam ad söylendiyse öne geçsin
    final full = words.join(' ');
    if (w.join(' ').contains(full)) score += 0.5;
    if (score > best + 0.01) {
      best = score;
      hits = [f];
    } else if ((score - best).abs() <= 0.01) {
      hits.add(f);
    }
  }
  return hits;
}

/// Yemin adındaki kelimelerin geçtiği konumlar (her kelimenin son geçtiği yer; "besi grubuna besi yemi")
Set<int> _feedTokenIdx(List<String> w, Feed f) {
  final words = fold(f.name).split(RegExp(r'[^a-z0-9]+')).where((x) => x.isNotEmpty);
  final out = <int>{};
  for (final fw in words) {
    for (var i = w.length - 1; i >= 0; i--) {
      if (_wordHits(w[i], fw)) {
        out.add(i);
        break;
      }
    }
  }
  return out;
}

/// Söylenen grup; bulunduysa grup adı ve adın kullandığı kelime konumları.
(String, Set<int>)? _matchGroup(List<String> w, List<String> groups, Set<int> used) {
  (String, Set<int>)? best;
  var bestLen = 0;
  bool hit(int i, String gw) {
    final t = w[i];
    if (RegExp(r'^\d+$').hasMatch(gw)) {
      if (t == gw) return true;
      final p = _wordNumberParts(t);
      return p != null && p.fold(0, (a, b) => a + b).toString() == gw;
    }
    return _wordHits(t, gw);
  }

  for (final g in groups) {
    final words = fold(g).split(RegExp(r'[^a-z0-9]+')).where((x) => x.isNotEmpty).toList();
    if (words.isEmpty) continue;
    final idx = <int>{};
    var ok = true;
    for (final gw in words) {
      final i = List.generate(w.length, (k) => k).where((k) => !used.contains(k) && !idx.contains(k) && hit(k, gw));
      if (i.isEmpty) {
        ok = false;
        break;
      }
      idx.add(i.first);
    }
    if (!ok) continue;
    final len = words.join().length;
    if (len > bestLen) {
      best = (g, idx);
      bestLen = len;
    }
  }
  return best;
}

List<Animal> _matchNames(List<String> w, List<Animal> pool) {
  final hits = <Animal>[];
  for (final a in pool) {
    final n = fold(a.name).trim();
    if (n.length < 3) continue;
    final parts = n.split(RegExp(r'[^a-z0-9]+')).where((x) => x.isNotEmpty).toList();
    if (parts.every((p) => w.any((t) => _wordHits(t, p)))) hits.add(a);
  }
  return hits;
}

String _cap(String s) {
  if (s.isEmpty) return s;
  final f = s[0] == 'i' ? 'İ' : (s[0] == 'ı' ? 'I' : s[0].toUpperCase());
  return f + s.substring(1);
}

// ------------------------------------------------------------------ Ayrıştırma

/// Cümleyi kayda çevirir. [animals] aktif hayvanlar, [groups] besleme grupları.
VoiceCommand parseVoice(
  String text, {
  required List<Animal> animals,
  required List<Feed> feeds,
  required List<String> groups,
}) {
  final cmd = VoiceCommand(text);
  final w = _tokens(text);
  if (w.isEmpty) return cmd;
  final nums = _numbers(w);
  final used = <int>{}; // kayda dönüşmüş kelime konumları

  // Gün ve öğün
  if (w.contains('dun')) cmd.daysAgo = 1;
  final joined = ' ${w.join(' ')} ';
  if (joined.contains(' evvelsi gun') || joined.contains(' onceki gun') || joined.contains(' evvelki gun')) cmd.daysAgo = 2;
  if (w.any((x) => x.startsWith('sabah'))) {
    cmd.session = 'Sabah';
  } else if (w.any((x) => x.startsWith('aksam') || x.startsWith('ikindi'))) {
    cmd.session = 'Akşam';
  }

  // Miktarlar: birimden hemen önceki sayı ("480 kilo") ya da birimden hemen sonraki ("kilosu 480")
  final qty = <String, _Num>{};
  final qtyNums = <_Num>{};
  for (final n in nums) {
    final u = n.end + 1 < w.length ? _unitOf(w[n.end + 1]) : null;
    if (u != null && !qty.containsKey(u)) {
      qty[u] = n;
      qtyNums.add(n);
      used.add(n.end + 1);
    }
  }
  for (var i = 0; i < w.length; i++) {
    final u = _unitOf(w[i]);
    if (u == null || qty.containsKey(u)) continue;
    final next = nums.where((n) => n.start == i + 1 && !qtyNums.contains(n));
    if (next.isNotEmpty) {
      qty[u] = next.first;
      qtyNums.add(next.first);
    }
  }
  if (qty.containsKey('ton') && !qty.containsKey('kg')) {
    final t = qty['ton']!;
    t.value *= 1000;
    qty['kg'] = t;
  }

  // Ne kaydı?
  // "süt yemi" süt kaydı değildir
  final milkWord = [
    for (var i = 0; i < w.length; i++)
      if (_milkWords.any((p) => w[i].startsWith(p)) && !(i + 1 < w.length && w[i + 1].startsWith('yem'))) i
  ].isNotEmpty;
  final hasVaccine = _any(w, _vaccineWords) && !w.any((x) => x.startsWith('asir')); // "aşırı" değil
  final hasTreat = _any(w, _treatWords);
  final hasExam = _any(w, _examWords);
  final hasMilk = milkWord || qty.containsKey('l');
  final hasPay = _any(w, _payWords) || w.contains('para');
  final hasWeigh = _any(w, _weighWords);
  final hasFeedVerb = _any(w, _feedWords) || w.any((x) => x == 'yem' || x == 'yemi' || x == 'yemini' || x == 'yemden');

  // "besi grubuna" gibi grup adı kelimeleri yem adı sanılmasın
  final groupish = <int>{
    for (var i = 0; i < w.length; i++)
      if (w[i].startsWith('grub') || w[i].startsWith('grup')) ...[i - 1, i - 2].where((k) => k >= 0)
  };
  final feedHits = _matchFeeds(w, feeds, groupish);
  final explicitHealth = hasVaccine || hasExam || w.any((x) => x.startsWith('tedavi'));

  if (explicitHealth || (hasTreat && !hasPay)) {
    cmd.kind = VoiceKind.health;
  } else if (hasMilk && !(qty.containsKey('kg') && feedHits.isNotEmpty)) {
    cmd.kind = VoiceKind.milk;
  } else if (qty.containsKey('tl') && !qty.containsKey('kg') && !qty.containsKey('l')) {
    cmd.kind = VoiceKind.expense;
  } else if (feedHits.isNotEmpty || (hasFeedVerb && !hasWeigh)) {
    cmd.kind = VoiceKind.feed;
  } else if (hasWeigh || qty.containsKey('kg')) {
    cmd.kind = VoiceKind.weigh;
  } else if (hasPay) {
    cmd.kind = VoiceKind.expense;
  }

  // Hiçbir anahtar kelime yok ama iki sayı söylendiyse ("1234 480"): en yaygın kullanım tartımdır
  if (cmd.kind == VoiceKind.unknown && qty.isEmpty && nums.where((n) => n.value >= 1).length >= 2) {
    cmd.kind = VoiceKind.weigh;
  }

  // Miktar
  switch (cmd.kind) {
    case VoiceKind.weigh:
    case VoiceKind.feed:
      cmd.amount = qty['kg']?.value;
    case VoiceKind.milk:
      cmd.amount = qty['l']?.value ?? qty['kg']?.value;
    case VoiceKind.expense:
      cmd.amount = qty['tl']?.value;
    case VoiceKind.health:
      cmd.cost = qty['tl']?.value;
    case VoiceKind.unknown:
      cmd.amount = qty['kg']?.value ?? qty['l']?.value ?? qty['tl']?.value;
  }
  cmd.perHead = _any(w, _perHeadWords) || joined.contains(' hayvan basi');

  // Yem
  if (cmd.kind == VoiceKind.feed) {
    if (feedHits.length == 1) {
      cmd.feed = feedHits.first;
    } else if (feedHits.length > 1) {
      cmd.feedChoices = feedHits;
    }
    for (final f in feedHits) {
      used.addAll(_feedTokenIdx(w, f));
    }
  }
  for (final n in qtyNums) {
    for (var i = n.start; i <= n.end; i++) {
      used.add(i);
    }
  }

  // Grup ("besi 1 grubuna"): grup adındaki sayılar hayvan numarası sanılmasın
  final groupHit = cmd.kind == VoiceKind.weigh ? null : _matchGroup(w, groups, used);
  final groupIdx = groupHit?.$2 ?? const <int>{};

  // Hayvan: birim almamış sayılar. Ardışık rakamlar ("TR 34 0012 3456") birleştirilir.
  final free = nums.where((n) => !qtyNums.contains(n) && !groupIdx.contains(n.start)).toList();
  final needsAmount = cmd.kind == VoiceKind.weigh || cmd.kind == VoiceKind.milk || cmd.kind == VoiceKind.feed || cmd.kind == VoiceKind.expense;

  List<Animal> resolve(List<_Num> list) {
    final runs = <List<_Num>>[];
    for (final n in list) {
      if (runs.isNotEmpty && runs.last.last.end + 1 == n.start && n.digits && runs.last.last.digits) {
        runs.last.add(n);
      } else {
        runs.add([n]);
      }
    }
    String rawOf(_Num n) => n.raw.isNotEmpty ? n.raw : (n.value == n.value.roundToDouble() ? n.value.toInt().toString() : '');
    for (final run in runs) {
      final cands = <String>[];
      // en uzun birleşimden başla: tümü, sonra baştan kısalan parçalar, sonra tek tek
      for (var s = 0; s < run.length; s++) {
        cands.add(run.sublist(s).map(rawOf).join());
      }
      for (final n in run.reversed) {
        cands.add(rawOf(n));
      }
      for (final c in cands) {
        if (c.isEmpty) continue;
        final hits = _animalsForDigits(animals, c);
        if (hits.isNotEmpty) return hits;
      }
    }
    return [];
  }

  var hits = resolve(free);
  if (needsAmount && cmd.amount == null && free.length >= 2) {
    // Birim söylenmemiş ("1234 480 geldi"): sondaki sayı miktar, öncekiler hayvan
    final withoutLast = free.sublist(0, free.length - 1);
    final h = resolve(withoutLast);
    if (h.isNotEmpty) {
      hits = h;
      cmd.amount = free.last.value;
    } else {
      final h2 = resolve(free.sublist(1));
      if (h2.isNotEmpty) {
        hits = h2;
        cmd.amount = free.first.value;
      }
    }
  } else if (needsAmount && cmd.amount == null && free.length == 1 && hits.isEmpty) {
    // Tek sayı var ve hayvana uymuyor: miktar odur (hayvan adla söylenmiş olabilir)
    cmd.amount = free.first.value;
  }
  if (hits.isEmpty) hits = _matchNames(w, animals);
  if (hits.length == 1) {
    cmd.animal = hits.first;
  } else if (hits.length > 1) {
    cmd.animalChoices = hits;
  }
  for (final n in nums) {
    for (var i = n.start; i <= n.end; i++) {
      used.add(i);
    }
  }

  // Grup ya da tüm hayvanlar (yalnızca hayvan söylenmediyse; tartım tek hayvana yapılır)
  if (cmd.animal == null && cmd.animalChoices.isEmpty && cmd.kind != VoiceKind.weigh) {
    if (_any(w, _allWords)) {
      cmd.allAnimals = true;
    } else if (groupHit != null) {
      cmd.group = groupHit.$1;
      used.addAll(groupIdx);
    }
  }

  // Sağlık ayrıntıları
  if (cmd.kind == VoiceKind.health) {
    cmd.healthType = hasVaccine ? HealthType.asi : (hasTreat ? HealthType.tedavi : HealthType.muayene);
    String name = '';
    for (final e in _vaccines.entries) {
      if (w.any((x) => x.startsWith(e.key))) {
        name = e.value;
        break;
      }
    }
    if (name.isEmpty || cmd.healthType != HealthType.asi) {
      // Kayıtta görünecek ad: anlamlı kalan kelimeler (en çok 4)
      final groupWords = cmd.group == null ? <String>{} : fold(cmd.group!).split(' ').toSet();
      final animalName = cmd.animal == null ? '' : fold(cmd.animal!.name);
      final words = <String>[];
      for (var i = 0; i < w.length; i++) {
        final x = w[i];
        if (used.contains(i) || _filler.contains(x) || x.length < 2) continue;
        if (_animalWords.any((p) => x.startsWith(p))) continue;
        if (groupWords.any((g) => _wordHits(x, g))) continue;
        if (animalName.isNotEmpty && _wordHits(x, animalName)) continue;
        if (_examWords.any((p) => x.startsWith(p)) && cmd.healthType == HealthType.muayene) continue;
        if (_allWords.any((p) => x.startsWith(p))) continue;
        words.add(x);
      }
      if (name.isEmpty) {
        // Asıl söylenen kelimeleri (Türkçe harfleriyle) geri getir
        final original = trLower(text).replaceAll(RegExp(r"[’'`´]"), ' ').split(RegExp(r'[^a-zçğıöşüâîû0-9]+')).where((x) => x.isNotEmpty).toList();
        final pretty = <String>[];
        for (final f in words) {
          final o = original.firstWhere((x) => fold(x) == f, orElse: () => f);
          if (!pretty.contains(o)) pretty.add(o);
        }
        name = _cap(pretty.take(4).join(' '));
      }
    }
    cmd.healthName = name;
  }

  // Gider türü
  if (cmd.kind == VoiceKind.expense) {
    if (_any(w, ['veteriner', 'vet', 'hekim', 'doktor'])) {
      cmd.expenseCategory = 'Veteriner';
    } else if (_any(w, ['asi', 'ilac', 'igne', 'serum', 'antibiyotik'])) {
      cmd.expenseCategory = 'Aşı & ilaç';
    } else if (_any(w, ['nakliye', 'nakil', 'kamyon', 'tasima', 'arac', 'tir', 'kamyonet'])) {
      cmd.expenseCategory = 'Nakliye';
    } else if (_any(w, ['isci', 'iscilik', 'coban', 'yevmiye', 'maas'])) {
      cmd.expenseCategory = 'İşçilik';
    } else if (_any(w, ['yem'])) {
      cmd.expenseCategory = 'Ek yem';
    }
  }
  return cmd;
}

/// Tanıyıcının verdiği alternatif yazımlar arasından en eksiksiz yorumu seçer.
VoiceCommand parseBest(
  List<String> alternatives, {
  required List<Animal> animals,
  required List<Feed> feeds,
  required List<String> groups,
}) {
  VoiceCommand? best;
  for (final a in alternatives) {
    if (a.trim().isEmpty) continue;
    final c = parseVoice(a, animals: animals, feeds: feeds, groups: groups);
    if (best == null || c.score > best.score) best = c;
  }
  return best ?? VoiceCommand(alternatives.isEmpty ? '' : alternatives.first);
}
