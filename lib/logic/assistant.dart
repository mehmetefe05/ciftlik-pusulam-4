// Uygulama içi asistan: internetsiz, yapay zekâ servisi kullanmaz.
// Soruyu anahtar kelimelerle anlar, cevabı telefondaki kayıtlardan hesaplar ve ilgili ekrana düğme verir.
// Yalnızca Türkçe çalışır (sesle kayıt gibi); cevap metinleri bu yüzden çeviri tablosuna girmez.
import '../data/models.dart';
import '../data/readiness.dart';
import '../data/reproduction.dart';
import '../data/store.dart';
import 'format.dart';
import 'monetization_config.dart';
import 'premium.dart';
import 'region.dart';
import 'voice_parse.dart';

enum AssistantTarget { animals, animal, feed, ration, slaughter, profit, health, repro, milk, weight, settings, cloud, premium, import, backup, quickEntry, voice, dataSources }

class AssistantAction {
  final String label;
  final AssistantTarget target;
  final int? id;
  const AssistantAction(this.label, this.target, {this.id});
}

class AssistantAnswer {
  final String text;
  final List<AssistantAction> actions;
  final List<String> suggestions; // sonraki soru önerileri
  const AssistantAnswer(this.text, {this.actions = const [], this.suggestions = const []});
}

const assistantStarters = [
  'Kaç hayvanım var?',
  'Kesime hazır hayvanlar',
  'Yem stoğum kaç gün yeter?',
  'Rasyonu nereden görürüm?',
  'Bu ay kâr ne durumda?',
  'Bekleyen aşı var mı?',
];

bool _has(List<String> w, List<String> prefixes) => w.any((x) => prefixes.any((p) => x.startsWith(p)));
bool _hasExact(List<String> w, List<String> words) => w.any(words.contains);
String _kg(double v) => fmtKg(v);
String _list(Iterable<String> items, {int max = 5}) {
  final l = items.toList();
  if (l.isEmpty) return '';
  final shown = l.take(max).map((e) => '• $e').join('\n');
  return l.length > max ? '$shown\n• … ve ${l.length - max} tane daha' : shown;
}

AssistantAnswer answerQuestion(AppStore s, String question) {
  final q = question.trim();
  if (q.isEmpty) return const AssistantAnswer('Bir soru yazın ya da aşağıdakilerden birine dokunun.', suggestions: assistantStarters);
  final w = fold(q).split(RegExp(r'[^a-z0-9]+')).where((x) => x.isNotEmpty).toList();
  final howTo = _has(w, ['nasil', 'nered', 'nerey', 'nerde']) || _hasExact(w, ['nerede', 'nereden']);

  // ---------------------------------------------------------------- Nasıl yapılır
  if (howTo) {
    final h = _howTo(w);
    if (h != null) return h;
  }

  // ---------------------------------------------------------------- Belirli bir hayvan (küpe no ya da ad)
  final pool = s.activeAnimals;
  List<Animal> hits = [];
  for (final n in numberTokensIn(q)) {
    // Kısa sayılar ("30 gün") küpe sanılmasın: 3+ rakam ya da "numara/küpe" denmiş olmalı
    if (n.length < 3 && !_has(w, ['numara', 'nolu', 'kupe'])) continue;
    hits = animalsByNumber(pool, n);
    if (hits.isNotEmpty) break;
  }
  if (hits.isEmpty) hits = animalsByName(q, pool);
  if (hits.length == 1 && !_has(w, ['kac'])) return _animal(s, hits.first);
  if (hits.length > 1) {
    return AssistantAnswer(
      'Bu numaraya ${hits.length} hayvan uyuyor:\n${_list(hits.map((a) => a.label), max: 8)}\nKüpe numarasının tamamını yazarsanız tek hayvanı gösteririm.',
      actions: const [AssistantAction('Hayvanlarım', AssistantTarget.animals)],
    );
  }

  // ---------------------------------------------------------------- Fiyatlar
  if (_has(w, ['fiyat', 'kaca', 'kacta']) || (_has(w, ['kac']) && _has(w, ['para', 'lira']))) {
    if (_has(w, ['karkas']) || _hasExact(w, ['et', 'eti', 'etin'])) return _carcassPrice(s);
    if (_has(w, ['sut'])) return _milkPrice(s);
    final f = _feedIn(s, w);
    if (f != null) return _feedPrice(s, f);
    return _allFeedPrices(s);
  }

  if (_has(w, ['rasyon', 'karisim'])) return _ration(s, w);
  if (_has(w, ['stok', 'stog', 'bitecek', 'biter', 'yeter', 'kalan yem', 'yem kald'])) return _stock(s);
  if (_has(w, ['kesim', 'kesime', 'satma', 'satis', 'satay', 'hazir', 'hedef'])) return _slaughter(s);
  if (_hasExact(w, ['kar', 'kari', 'karim', 'kardayim']) || _has(w, ['zarar', 'kazan'])) return _profit(s);
  if (_has(w, ['gider', 'masraf', 'harcam'])) return _expenses(s);
  if (_has(w, ['asi', 'ilac', 'arinma', 'tedavi', 'saglik', 'hasta', 'veteriner'])) return _health(s);
  if (_has(w, ['gebe', 'dogum', 'dogur', 'tohum', 'kizgin', 'ureme', 'katim'])) return _repro(s);
  if (_has(w, ['sut', 'sagim', 'sagil'])) return _milk(s);
  if (_has(w, ['tarti', 'tartim', 'kilo', 'agir', 'gelisim', 'artis', 'buyume'])) return _weight(s);
  if (_has(w, ['yem'])) return _stock(s);
  if (_has(w, ['kac', 'sayi', 'hayvan', 'sigir', 'inek', 'koyun', 'keci', 'manda', 'dana', 'tosun', 'bas'])) return _count(s, w);
  if (_has(w, ['merhaba', 'selam', 'gunaydin', 'iyi aksam'])) {
    return const AssistantAnswer('Merhaba! Çiftliğinizle ilgili sorun, kayıtlarınızdan cevaplayayım.', suggestions: assistantStarters);
  }
  if (howTo) {
    return const AssistantAnswer('Hangi konuda yardım istediğinizi anlayamadım. Örneğin "Nasıl hayvan eklerim?", "Yedek nasıl alınır?" ya da "Ortak hesap nasıl açılır?" diye sorabilirsiniz.',
        suggestions: ['Nasıl hayvan eklerim?', 'Yedek nasıl alınır?', 'Ortak hesap nasıl açılır?']);
  }
  return const AssistantAnswer(
    'Bunu anlayamadım. Ben yalnızca çiftliğinizdeki kayıtlar ve uygulamanın kullanımıyla ilgili soruları cevaplayabilirim. Şunları sorabilirsiniz:',
    suggestions: assistantStarters,
  );
}

// ==================================================================== Cevaplar

AssistantAnswer _count(AppStore s, List<String> w) {
  final active = s.activeAnimals;
  if (active.isEmpty) {
    return const AssistantAnswer('Henüz hiç hayvan eklemediniz.', actions: [AssistantAction('Hayvan ekle', AssistantTarget.animals)]);
  }
  final bySp = <String, int>{};
  for (final a in active) {
    bySp[a.species] = (bySp[a.species] ?? 0) + 1;
  }
  final parts = [for (final e in bySp.entries) '${e.value} ${Species.label(e.key).toLowerCase()}'];
  final female = active.where((a) => a.sex == 'Dişi').length;
  final groups = <String, int>{};
  for (final a in active) {
    groups[a.groupName] = (groups[a.groupName] ?? 0) + 1;
  }
  final g = groups.length > 1 ? '\n\nGruplara göre:\n${_list(groups.entries.map((e) => '${e.key}: ${e.value}'), max: 8)}' : '';
  return AssistantAnswer(
    'Çiftlikte ${active.length} aktif hayvan var: ${parts.join(', ')}. ${female > 0 ? '$female tanesi dişi.' : ''}$g',
    actions: const [AssistantAction('Hayvanlarım', AssistantTarget.animals)],
    suggestions: const ['Kesime hazır hayvanlar', 'En ağır hayvanlar hangileri?'],
  );
}

AssistantAnswer _animal(AppStore s, Animal a) {
  final kg = s.lastWeight(a);
  final g = s.growth(a);
  final lines = <String>[
    '${Species.label(a.species)}${a.breed.isEmpty ? '' : ' · ${a.breed}'} · ${a.sex} · grup: ${a.groupName}',
    if (kg != null) 'Son tartı: ${_kg(kg)}${g == null ? '' : ' (${fmtIsoDate(g.lastDate)})'}',
    if (g != null && g.days > 0) 'Günlük kilo artışı: ${fmtNum(g.daily, decimals: 2)} kg',
  ];
  final r = s.readinessOf(a);
  if (r != null) lines.add('Hedef ${_kg(r.target)}: ${r.text}');
  final wd = s.withdrawalFor(a.id!);
  if (wd != null) lines.add('Arınma süresinde (${wd.withdrawalType}) ${fmtIsoDate(wd.withdrawalEnd!)} tarihine kadar');
  if (a.sex == 'Dişi' && s.canBreed(a)) {
    final rp = s.reproInfo(a);
    if (rp.state == ReproState.pregnant && rp.expectedBirth != null) lines.add('Gebe; beklenen doğum ${fmtDate(rp.expectedBirth!)}');
  }
  final cost = s.totalCostOf(a);
  if (cost > 0) lines.add('Bugüne kadarki maliyet (alış + yem + gider): ${fmtMoney(cost)}');
  return AssistantAnswer('${a.label}\n${lines.join('\n')}', actions: [AssistantAction('Hayvanı aç', AssistantTarget.animal, id: a.id)]);
}

Feed? _feedIn(AppStore s, List<String> w) {
  for (final f in s.feeds) {
    final words = fold(f.name).split(RegExp(r'[^a-z0-9]+')).where((x) => x.length >= 3 && x != 'yem' && x != 'yemi');
    if (words.any((fw) => w.any((t) => t.startsWith(fw) || (fw.startsWith(t) && t.length >= 4)))) return f;
  }
  return null;
}

AssistantAnswer _feedPrice(AppStore s, Feed f) {
  final today = toIso(DateTime.now());
  final p = s.feedPriceAt(f, today);
  final at = s.settings['feedPriceAt_${f.id}'];
  if (p <= 0) {
    return AssistantAnswer('${f.name} için fiyat girilmemiş. Yem ekranından stok eklerken fiyatını yazın.',
        actions: const [AssistantAction('Yem ekranı', AssistantTarget.feed)]);
  }
  return AssistantAnswer(
    '${f.name}: ${fmtMoneyExact(p)}/kg${at == null ? '' : ' (${fmtIsoDate(at)} tarihinde girdiğiniz fiyat)'}.\nStokta ${_kg(f.stockKg)} var.',
    actions: const [AssistantAction('Yem ekranı', AssistantTarget.feed)],
  );
}

AssistantAnswer _allFeedPrices(AppStore s) {
  if (s.feeds.isEmpty) {
    return const AssistantAnswer('Henüz yem eklemediniz.', actions: [AssistantAction('Yem ekranı', AssistantTarget.feed)]);
  }
  final today = toIso(DateTime.now());
  return AssistantAnswer(
    'Yem fiyatlarınız:\n${_list(s.feeds.map((f) {
      final p = s.feedPriceAt(f, today);
      return '${f.name}: ${p > 0 ? '${fmtMoneyExact(p)}/kg' : 'fiyat yok'}';
    }), max: 10)}',
    actions: const [AssistantAction('Yem ekranı', AssistantTarget.feed)],
    suggestions: const ['Süt fiyatı ne?', 'Karkas fiyatı ne?'],
  );
}

AssistantAnswer _carcassPrice(AppStore s) {
  final p = s.defaultCarcassPrice;
  if (p <= 0) {
    return const AssistantAnswer('Bölgeniz için hazır karkas fiyatı yok. Ayarlar\'dan kendi fiyatınızı girin.',
        actions: [AssistantAction('Ayarlar', AssistantTarget.settings)]);
  }
  final date = s.carcassPriceDate;
  final who = s.userCarcassPrice ? 'Sizin girdiğiniz fiyat' : 'Bölge varsayılanı (${Region.priceSource('carcass') ?? 'piyasa ortalaması'})';
  return AssistantAnswer(
    'Karkas fiyatı: ${fmtMoneyExact(p)}/kg. $who${date == null ? '' : ', ${fmtIsoDate(date)}'}.',
    actions: const [AssistantAction('Kesim hesabı', AssistantTarget.slaughter), AssistantAction('Fiyatı değiştir', AssistantTarget.settings)],
  );
}

AssistantAnswer _milkPrice(AppStore s) {
  final sp = s.milkSpeciesPresent.isEmpty ? Species.sigir : s.milkSpeciesPresent.first;
  final p = s.milkPrice(sp);
  if (p <= 0) {
    return const AssistantAnswer('Süt fiyatı girilmemiş. Süt ekranından girebilirsiniz.', actions: [AssistantAction('Süt ekranı', AssistantTarget.milk)]);
  }
  return AssistantAnswer('${Species.label(sp)} sütü: ${fmtMoneyExact(p)}/litre.', actions: const [AssistantAction('Süt ekranı', AssistantTarget.milk)]);
}

AssistantAnswer _ration(AppStore s, List<String> w) {
  final groups = s.groups.where((g) => s.rationOf(g).isNotEmpty).toList();
  if (groups.isEmpty) {
    return const AssistantAnswer(
      'Henüz rasyon girilmemiş. Yem ekranında "Rasyon" sekmesinden her grup için hayvan başı günlük yemi yazabilirsiniz.',
      actions: [AssistantAction('Rasyonu aç', AssistantTarget.ration)],
    );
  }
  final asked = groups.where((g) => fold(g).split(' ').every((gw) => w.any((t) => t.startsWith(gw)))).toList();
  final show = asked.isEmpty ? groups : asked;
  final out = <String>[];
  for (final g in show.take(4)) {
    final items = s.rationOf(g).map((r) => '${s.feedById(r.feedId)?.name ?? '?'} ${fmtNum(r.kgPerHead, decimals: 1)} kg');
    out.add('$g (${s.animalsInGroup(g).length} hayvan), hayvan başı günde:\n  ${items.join(', ')}\n  Günlük maliyet hayvan başı ${fmtMoneyExact(s.rationCostPerHead(g))}');
  }
  return AssistantAnswer('Rasyonlarınız:\n${out.join('\n')}', actions: const [AssistantAction('Rasyonu aç', AssistantTarget.ration)]);
}

AssistantAnswer _stock(AppStore s) {
  if (s.feeds.isEmpty) {
    return const AssistantAnswer('Henüz yem stoğu eklemediniz.', actions: [AssistantAction('Yem ekranı', AssistantTarget.feed)]);
  }
  final lines = s.feeds.map((f) {
    final d = s.daysLeft(f);
    return '${f.name}: ${_kg(f.stockKg)}${d == null ? '' : ' · yaklaşık $d gün yeter'}';
  });
  final low = s.feeds.where((f) => (s.daysLeft(f) ?? 999) <= 7).map((f) => f.name).toList();
  return AssistantAnswer(
    'Yem stoğunuz:\n${_list(lines, max: 10)}${low.isEmpty ? '' : '\n\nAz kalanlar: ${low.join(', ')}'}',
    actions: const [AssistantAction('Yem ekranı', AssistantTarget.feed)],
    suggestions: const ['Rasyonu nereden görürüm?', 'Arpanın fiyatı ne?'],
  );
}

AssistantAnswer _slaughter(AppStore s) {
  final ready = s.readyForSlaughter();
  if (ready.isEmpty) {
    final noTarget = s.activeAnimals.where((a) => a.targetWeight == null || a.targetWeight! <= 0).length;
    return AssistantAnswer(
      'Şu an hedef kilosuna ulaşmış ya da 30 gün içinde ulaşacak hayvan yok.'
      '${noTarget > 0 ? '\n$noTarget hayvanın hedef kilosu girilmemiş; hedef girilince bu liste dolar.' : ''}',
      actions: const [AssistantAction('Kesim hesabı', AssistantTarget.slaughter)],
    );
  }
  return AssistantAnswer(
    'Kesime hazır ya da 30 gün içinde hazır olacak ${ready.length} hayvan:\n${_list(ready.map((e) => '${e.$1.label}: ${e.$2.text}'), max: 8)}',
    actions: const [AssistantAction('Kesim hesabı', AssistantTarget.slaughter)],
  );
}

AssistantAnswer _profit(AppStore s) {
  if (!Premium.instance.can(PremiumFeature.profit)) {
    return const AssistantAnswer('Kâr / zarar hesabı Premium özelliği.', actions: [AssistantAction('Premium', AssistantTarget.premium)]);
  }
  final now = DateTime.now();
  final from = DateTime(now.year, now.month, 1);
  final p = s.profitFor(from, now);
  return AssistantAnswer(
    'Bu ay (${fmtDate(from)} – bugün):\nGelir ${fmtMoney(p.income)}, gider ${fmtMoney(p.expense)}.\n'
    'Net: ${fmtMoney(p.net)}${p.gainKg > 0 ? '\nAyrıca ${_kg(p.gainKg)} canlı ağırlık artışı (değeri yaklaşık ${fmtMoney(p.gainValue)}).' : ''}\n'
    'Tahmini bir hesaptır; ayrıntı Kâr ekranında.',
    actions: const [AssistantAction('Kâr / zarar', AssistantTarget.profit)],
  );
}

AssistantAnswer _expenses(AppStore s) {
  final now = DateTime.now();
  final from = toIso(DateTime(now.year, now.month, 1));
  final list = s.expenses.where((e) => e.date.compareTo(from) >= 0).toList();
  final vet = s.health.where((h) => h.date.compareTo(from) >= 0).fold(0.0, (t, h) => t + h.cost);
  final total = list.fold(0.0, (t, e) => t + e.amount) + vet;
  final byCat = <String, double>{};
  for (final e in list) {
    byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
  }
  if (vet > 0) byCat['Sağlık kayıtları'] = vet;
  if (total <= 0) return const AssistantAnswer('Bu ay girilmiş bir gider yok (yem hariç).');
  return AssistantAnswer(
    'Bu ayki giderler (yem hariç): ${fmtMoney(total)}\n${_list(byCat.entries.map((e) => '${e.key}: ${fmtMoney(e.value)}'), max: 8)}',
    actions: const [AssistantAction('Kâr / zarar', AssistantTarget.profit)],
  );
}

AssistantAnswer _health(AppStore s) {
  final now = toIso(DateTime.now());
  final pending = s.pendingVaccines;
  final late = pending.where((h) => h.date.compareTo(now) < 0).toList();
  final wd = s.activeWithdrawals;
  final ongoing = s.ongoingTreatments;
  String tag(HealthRecord h) => s.animalById(h.animalId)?.label ?? '?';
  final parts = <String>[
    if (pending.isEmpty) 'Bekleyen aşı yok.' else '${pending.length} aşı bekliyor${late.isEmpty ? '' : ', ${late.length} tanesinin tarihi geçti'}:\n${_list(pending.map((h) => '${tag(h)}: ${h.name} (${fmtIsoDate(h.date)})'))}',
    if (ongoing.isNotEmpty) '${ongoing.length} tedavi sürüyor.',
    if (wd.isNotEmpty) 'Arınma süresinde ${wd.length} hayvan var; eti/sütü satılmamalı:\n${_list(wd.map((h) => '${tag(h)}: ${h.withdrawalType}, ${fmtIsoDate(h.withdrawalEnd!)} tarihine kadar'))}',
  ];
  return AssistantAnswer(parts.join('\n\n'), actions: const [AssistantAction('Sağlık ekranı', AssistantTarget.health)]);
}

AssistantAnswer _repro(AppStore s) {
  final females = s.breedingFemales;
  if (females.isEmpty) return const AssistantAnswer('Üreme takibi için dişi hayvan yok.');
  final infos = {for (final a in females) a: s.reproInfo(a)};
  final preg = infos.entries.where((e) => e.value.state == ReproState.pregnant).toList()
    ..sort((x, y) => (x.value.expectedBirth ?? DateTime(9999)).compareTo(y.value.expectedBirth ?? DateTime(9999)));
  final ins = infos.values.where((r) => r.state == ReproState.inseminated).length;
  final open = infos.values.where((r) => r.state == ReproState.open).length;
  final next = preg.where((e) => e.value.expectedBirth != null).take(5).map((e) => '${e.key.label}: ${fmtDate(e.value.expectedBirth!)}');
  return AssistantAnswer(
    '${preg.length} gebe, $ins tohumlanmış (kontrol bekliyor), $open boş dişi var.'
    '${next.isEmpty ? '' : '\n\nYaklaşan doğumlar:\n${_list(next)}'}',
    actions: const [AssistantAction('Üreme takibi', AssistantTarget.repro)],
  );
}

AssistantAnswer _milk(AppStore s) {
  if (!s.showMilkModule) return const AssistantAnswer('Süt takibi bu çiftlikte kullanılmıyor.');
  final today = toIso(DateTime.now());
  final lines = <String>[];
  for (final sp in s.milkSpeciesPresent) {
    final now = DateTime.now();
    final week = s.litersBetween(sp, now.subtract(const Duration(days: 6)), now);
    lines.add('${Species.label(sp)}: bugün ${fmtNum(s.litersOn(sp, today), decimals: 1)} lt, son 7 günde ortalama ${fmtNum(week / 7, decimals: 1)} lt/gün');
  }
  return AssistantAnswer(lines.isEmpty ? 'Henüz süt kaydı yok.' : 'Süt:\n${lines.join('\n')}',
      actions: const [AssistantAction('Süt ekranı', AssistantTarget.milk)]);
}

AssistantAnswer _weight(AppStore s) {
  final rows = <(Animal, double, double?)>[];
  final stale = <Animal>[];
  final now = DateTime.now();
  for (final a in s.activeAnimals) {
    final kg = s.lastWeight(a);
    if (kg == null) continue;
    final g = s.growth(a);
    rows.add((a, kg, g?.daily));
    final ws = s.weighingsOf(a.id!);
    if (ws.isNotEmpty && daysBetween(fromIso(ws.last.date), now) > 45) stale.add(a);
  }
  if (rows.isEmpty) {
    return const AssistantAnswer('Henüz tartım girilmemiş.', actions: [AssistantAction('Tartım gir', AssistantTarget.weight)]);
  }
  rows.sort((a, b) => b.$2.compareTo(a.$2));
  final gains = rows.where((r) => r.$3 != null && r.$3! > 0).map((r) => r.$3!).toList();
  final avg = gains.isEmpty ? null : gains.reduce((a, b) => a + b) / gains.length;
  final slow = rows.where((r) => r.$3 != null && avg != null && r.$3! < avg * 0.7).toList();
  return AssistantAnswer(
    'En ağır hayvanlar:\n${_list(rows.take(3).map((r) => '${r.$1.label}: ${_kg(r.$2)}'))}'
    '${avg == null ? '' : '\n\nOrtalama günlük kilo artışı: ${fmtNum(avg, decimals: 2)} kg'}'
    '${slow.isEmpty ? '' : '\nOrtalamanın çok gerisinde kalan ${slow.length} hayvan var: ${slow.take(5).map((r) => r.$1.tag).join(', ')}'}'
    '${stale.isEmpty ? '' : '\n${stale.length} hayvan 45 günden uzun süredir tartılmadı.'}',
    actions: const [AssistantAction('Kilo takibi', AssistantTarget.weight)],
  );
}

// ==================================================================== Nasıl yapılır

AssistantAnswer? _howTo(List<String> w) {
  bool k(List<String> p) => _has(w, p);
  if (k(['rasyon'])) {
    return const AssistantAnswer('Ana sayfada "Yem & Yemleme"ye girin, "Rasyon" sekmesini açın. Her grup için hayvan başı günlük yem miktarını yazarsınız; maliyet kendiliğinden hesaplanır.',
        actions: [AssistantAction('Rasyonu aç', AssistantTarget.ration)]);
  }
  if (k(['yedek', 'yedekle'])) {
    return const AssistantAnswer('Ayarlar\'da "Yedekleme" kartından yedek dosyası alırsınız; telefon değişince aynı yerden geri yüklersiniz. Ortak hesap kullanıyorsanız veriler ayrıca buluttadır.',
        actions: [AssistantAction('Ayarlar', AssistantTarget.backup)]);
  }
  if (k(['ortak', 'aile', 'paylas', 'calisan', 'uye'])) {
    return const AssistantAnswer('Ayarlar\'da "Ortak hesap" bölümünden çiftliği açıp şifre belirlersiniz. Katılan kişi sizin onayınızla girer; kayıt girip giremeyeceğini siz seçersiniz.',
        actions: [AssistantAction('Ortak hesap', AssistantTarget.cloud)]);
  }
  if (k(['premium', 'abone', 'satin', 'ucret'])) {
    return const AssistantAnswer('Premium ile sınırsız hayvan, kâr/zarar, tahmin, yem planı, raporlar ve ortak hesap açılır.',
        actions: [AssistantAction('Premium', AssistantTarget.premium)]);
  }
  if (k(['excel', 'aktar', 'turkvet', 'liste'])) {
    return const AssistantAnswer('Hayvanlarım ekranında sağ üstteki "Toplu işlemler" menüsünden "Excel\'den içe aktar"ı seçin. TÜRKVET listesi ya da kendi Excel/CSV dosyanız olur.',
        actions: [AssistantAction('İçe aktar', AssistantTarget.import)]);
  }
  if (k(['rapor', 'pdf', 'yazdir'])) {
    return const AssistantAnswer('Hayvanlarım ekranında "Toplu işlemler" menüsünde çiftlik raporu (PDF), bütün kayıtlar (Excel) ve QR küpe etiketleri var.',
        actions: [AssistantAction('Hayvanlarım', AssistantTarget.animals)]);
  }
  if (k(['ses', 'sesle', 'konus', 'mikrofon'])) {
    return const AssistantAnswer('Ana sayfadaki mikrofon düğmesine dokunup söyleyin, örneğin "1234 numara 480 kilo geldi". Uygulama yazar, siz onaylayınca kaydedilir.',
        actions: [AssistantAction('Sesle kayıt', AssistantTarget.voice)]);
  }
  if (k(['kamera', 'barkod', 'okut'])) {
    return const AssistantAnswer('Küpe numarası istenen yerlerde (arama, hayvan seçme, hayvan ekleme) kamera simgesine dokunun; küpenin fotoğrafını çekince numara okunur, siz onaylarsınız.');
  }
  if (k(['tarti', 'kilo'])) {
    return const AssistantAnswer('Tek hayvan için alttaki "+" düğmesinden "Tartım"ı seçin. Bir grubun hepsini tartacaksanız "Toplu tartım" daha hızlıdır.',
        actions: [AssistantAction('Kilo takibi', AssistantTarget.weight), AssistantAction('Hızlı kayıt', AssistantTarget.quickEntry)]);
  }
  if (k(['asi', 'ilac', 'tedavi'])) {
    return const AssistantAnswer('"Sağlık & Aşı" ekranından aşı, tedavi ve muayene eklenir. İlacın arınma süresini yazarsanız o süre boyunca uyarı alırsınız.',
        actions: [AssistantAction('Sağlık ekranı', AssistantTarget.health)]);
  }
  if (k(['yem', 'stok', 'stog'])) {
    return const AssistantAnswer('"Yem & Yemleme" ekranında yem stoğu eklersiniz (miktar ve fiyat). Rasyon girildiyse her gün "yemleme yapıldı" deyince stoktan düşülür.',
        actions: [AssistantAction('Yem ekranı', AssistantTarget.feed)]);
  }
  if (k(['sut'])) {
    return const AssistantAnswer('Süt kaydı alttaki "+" düğmesinden ya da "Süt Takibi" ekranından girilir; hayvan bazında ya da grup toplamı olarak.',
        actions: [AssistantAction('Süt ekranı', AssistantTarget.milk)]);
  }
  if (k(['kesim', 'sat', 'karkas'])) {
    return const AssistantAnswer('"Kesim Hesabı" ekranında hayvanı seçip karkas fiyatını yazın; tahmini karkas, net kâr ve zarar etmemek için gereken en düşük fiyat çıkar.',
        actions: [AssistantAction('Kesim hesabı', AssistantTarget.slaughter)]);
  }
  if (k(['gebe', 'tohum', 'dogum', 'katim', 'kizgin'])) {
    return const AssistantAnswer('"Üreme Takibi" ekranında hayvana dokunup kızgınlık, tohumlama, gebelik kontrolü ya da doğum eklersiniz. Koyun-keçide toplu koç katımı da oradan girilir.',
        actions: [AssistantAction('Üreme takibi', AssistantTarget.repro)]);
  }
  if (k(['hayvan', 'ekle', 'kaydet', 'kayit'])) {
    return const AssistantAnswer('Hayvanlarım ekranında "+" ile tek tek eklersiniz. Çok sayıda hayvan için "Toplu işlemler" menüsündeki hızlı ekleme ya da Excel\'den içe aktarma daha kolaydır.',
        actions: [AssistantAction('Hayvanlarım', AssistantTarget.animals)]);
  }
  if (k(['fiyat', 'kaynak'])) {
    return const AssistantAnswer('Karkas fiyatını Ayarlar\'dan, yem fiyatını yem stoğu eklerken girersiniz. Varsayılan fiyatların nereden geldiği "Veri kaynakları" ekranında.',
        actions: [AssistantAction('Ayarlar', AssistantTarget.settings), AssistantAction('Veri kaynakları', AssistantTarget.dataSources)]);
  }
  return null;
}
