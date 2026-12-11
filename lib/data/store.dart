import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/notifications.dart';
import '../logic/online.dart';
import '../logic/region.dart';
import 'database.dart';
import 'models.dart';
import 'reproduction.dart';

/// Uygulamanın tüm verisini tutan ve ekranlara haber veren merkez.
/// Kayıtlar önce telefondaki veritabanına yazılır, sonra ekranlar yenilenir.
class AppStore extends ChangeNotifier {
  final AppDatabase _db = AppDatabase();

  /// Yedekleme için veritabanına erişim.
  AppDatabase get database => _db;

  /// Yedek geri yüklendikten sonra her şeyi yeniden okur.
  Future<void> reloadAll() async {
    await _reload();
    _rememberAlerts();
    await rescheduleNotifications();
  }

  bool ready = false;
  List<Animal> animals = [];
  List<Weighing> weighings = [];
  List<Feed> feeds = [];
  List<RationItem> rations = [];
  List<FeedLog> feedLogs = [];
  List<HealthRecord> health = [];
  List<Expense> expenses = [];
  List<TaskItem> tasks = [];
  List<MilkRecord> milk = [];
  List<ReproEvent> repro = [];
  List<PriceEntry> priceHistory = [];
  List<RationChange> rationHistory = [];
  List<GroupMove> groupMoves = [];
  Map<String, String> settings = {};

  Future<void> init() async {
    await _db.open();
    await _reload();
    _rememberAlerts();
    // Ortak çiftliğe bağlıysa değişiklikler eşitleme kuyruğuna yazılır; izleyici kayıt değiştiremez.
    _db.syncEnabled = (settings['farm_id'] ?? '').isNotEmpty;
    _db.readOnly = _db.syncEnabled && settings['farm_role'] == 'izleyici';
    ready = true;
    notifyListeners();
    unawaited(refreshOnline());
    try {
      await Notifier.init();
      await rescheduleNotifications();
    } catch (_) {
      // Bildirim kurulamazsa uygulama yine çalışsın.
    }
  }

  Future<void> _reload() async {
    animals = (await _db.all('animals', orderBy: 'tag')).map(Animal.fromMap).toList();
    weighings = (await _db.all('weighings', orderBy: 'date, id')).map(Weighing.fromMap).toList();
    feeds = (await _db.all('feeds', orderBy: 'id')).map(Feed.fromMap).toList();
    rations = (await _db.all('ration_items', orderBy: 'id')).map(RationItem.fromMap).toList();
    feedLogs = (await _db.all('feed_logs', orderBy: 'date, id')).map(FeedLog.fromMap).toList();
    health = (await _db.all('health_records', orderBy: 'date, id')).map(HealthRecord.fromMap).toList();
    expenses = (await _db.all('expenses', orderBy: 'date, id')).map(Expense.fromMap).toList();
    tasks = (await _db.all('tasks', orderBy: 'id DESC')).map(TaskItem.fromMap).toList();
    milk = (await _db.all('milk_records', orderBy: 'date, id')).map(MilkRecord.fromMap).toList();
    repro = (await _db.all('repro_events', orderBy: 'date, id')).map(ReproEvent.fromMap).toList();
    priceHistory = (await _db.all('price_history', orderBy: 'date, id')).map(PriceEntry.fromMap).toList();
    rationHistory = (await _db.all('ration_history', orderBy: 'date, id')).map(RationChange.fromMap).toList();
    groupMoves = (await _db.all('group_moves', orderBy: 'date, id')).map(GroupMove.fromMap).toList();
    _clearCostCache();
    settings = {
      for (final r in await _db.all('settings')) r['key'] as String: r['value'] as String,
    };
    Region.set(settings['region']);
    Online.loadCached(settings);
    notifyListeners();
  }

  // ---------------------------------------------------------------- İnternet: kur ve fiyat
  bool refreshing = false;

  /// En son ne zaman internetten güncellendi (ISO tarih-saat), hiç güncellenmediyse null.
  String? get onlineUpdatedAt => settings['online_at'];

  /// İnternet varsa güncel kurları ve bölge fiyatlarını indirir. [force] değilse 12 saatte bir dener.
  Future<bool> refreshOnline({bool force = false}) async {
    if (refreshing) return false;
    final last = DateTime.tryParse(settings['online_try'] ?? '');
    if (!force && last != null && DateTime.now().difference(last).inHours < 12) return false;
    refreshing = true;
    notifyListeners();
    try {
      final r = await Online.fetch();
      await _db.setSetting('online_try', DateTime.now().toIso8601String());
      settings['online_try'] = DateTime.now().toIso8601String();
      if (r.fx != null) {
        await _db.setSetting('fx_json', r.fx!);
        settings['fx_json'] = r.fx!;
      }
      if (r.prices != null) {
        await _db.setSetting('prices_json', r.prices!);
        settings['prices_json'] = r.prices!;
      }
      final ok = r.fx != null || r.prices != null;
      if (ok) {
        final now = DateTime.now().toIso8601String();
        await _db.setSetting('online_at', now);
        settings['online_at'] = now;
      }
      return ok;
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  /// Kayıtlarda para tutarı var mı? (bölge değişince çevirme sorusu için)
  bool get hasMoneyData =>
      animals.any((a) => (a.buyPrice ?? 0) > 0 || (a.salePrice ?? 0) > 0 || (a.carcassPrice ?? 0) > 0) ||
      feeds.any((f) => f.pricePerKg > 0) ||
      expenses.isNotEmpty ||
      health.any((h) => h.cost > 0);

  /// Bütün kayıtlı tutarları [from] para biriminden [to] para birimine çevirir (alış, satış, yem fiyatı, gider…).
  Future<void> convertAllMoney(String from, String to) async {
    if (from == to) return;
    double c(double v) => Online.convert(v, from, to);
    double? cn(double? v) => v == null ? null : c(v);
    for (final a in animals) {
      a
        ..buyPrice = cn(a.buyPrice)
        ..salePrice = cn(a.salePrice)
        ..carcassPrice = cn(a.carcassPrice)
        ..slaughterFee = cn(a.slaughterFee);
      await _db.update('animals', a.toMap());
    }
    for (final f in feeds) {
      f.pricePerKg = c(f.pricePerKg);
      await _db.update('feeds', f.toMap());
    }
    for (final l in feedLogs) {
      l.cost = c(l.cost);
      await _db.update('feed_logs', l.toMap());
    }
    for (final h in health) {
      h.cost = c(h.cost);
      await _db.update('health_records', h.toMap());
    }
    for (final e in expenses) {
      e.amount = c(e.amount);
      await _db.update('expenses', e.toMap());
    }
    for (final p in priceHistory) {
      p.value = c(p.value);
      await _db.update('price_history', p.toMap());
    }
    await _reload();
  }

  // ---------------------------------------------------------------- Kayıt geri bildirimi
  /// Kullanıcı bir kayıt kaydettiğinde çağrılır (hafif titreşim / isteğe bağlı onay sesi için).
  /// [warning]: bu kayıtla yeni bir uyarı çıktı (ör. yem stoğu azaldı).
  void Function(bool warning)? onRecordSaved;
  Set<String>? _knownAlerts;

  /// Uyarının sayısız hâli: "Arpa stoğu 12 gün sonra bitiyor" ile "… 11 gün …" aynı uyarıdır.
  static String _alertKey(String s) => s.replaceAll(RegExp(r'\d+'), '#');

  void _rememberAlerts() {
    try {
      _knownAlerts = {for (final a in alerts) _alertKey(a.$1)};
    } catch (_) {
      _knownAlerts = const {};
    }
  }

  /// Bir kayıt işlemi bitti. İç içe çağrılarda (ör. çıkış kaydı → hayvan güncelleme) birden çok kez
  /// gelebilir; art arda tık çalmasını AppFeedback'teki bekleme süresi önler.
  void _saved() {
    final before = _knownAlerts ?? const <String>{};
    _rememberAlerts();
    final warning = _knownAlerts!.difference(before).isNotEmpty;
    final hook = onRecordSaved;
    if (hook == null) return;
    try {
      hook(warning);
    } catch (_) {}
  }

  // ---------------------------------------------------------------- Ayarlar
  bool get onboarded => settings['onboarded'] == '1';
  String get farmerName => settings['farmerName'] ?? '';
  String get farmType => settings['farmType'] ?? FarmType.besi;

  /// İşletme türüne göre ekranlarda gösterilecek hayvan türleri: büyükbaş işletmesi koyun-keçi
  /// seçeneklerini, küçükbaş işletmesi sığır-manda seçeneklerini görmez. Damızlık ve karma işletme
  /// hepsini görür. Sürüde başka türden aktif hayvan varsa o tür de gösterilir.
  List<String> get farmSpecies {
    final base = switch (farmType) {
      FarmType.besi || FarmType.sut => const [Species.sigir, Species.manda],
      FarmType.koyun || FarmType.keci => const [Species.koyun, Species.keci],
      _ => Species.all,
    };
    return [
      for (final sp in Species.all)
        if (base.contains(sp) || activeAnimals.any((a) => a.species == sp)) sp
    ];
  }

  /// İşletmede büyükbaş (sığır/manda) işleri gösterilsin mi.
  bool get showsCattle => farmSpecies.any(Species.isLarge);

  /// İşletmede küçükbaş (koyun/keçi) işleri gösterilsin mi (koç/teke katımı vb.).
  bool get showsSmallRuminants => farmSpecies.any((sp) => !Species.isLarge(sp));

  /// Tür seçim düğmeleri için: işletmenin türleri, seçili tür başka bir türse o da.
  List<String> speciesChoices(String current) {
    final list = farmSpecies;
    return list.contains(current) ? list : [for (final sp in Species.all) if (list.contains(sp) || sp == current) sp];
  }
  /// Ayarlarda saklanan sayı (her zaman noktalı ondalıkla saklanır).
  double? settingNum(String key) => double.tryParse(settings[key] ?? '');

  /// Kesim + nakliye ücreti: kullanıcının son girdiği değer; yoksa başlangıç önerisi.
  double slaughterFee(String species) =>
      settingNum(Species.isLarge(species) ? 'fee_large' : 'fee_small') ?? (Species.isLarge(species) ? 2500 : 400);

  Future<void> rememberSlaughterFee(String species, double fee) =>
      setSetting(Species.isLarge(species) ? 'fee_large' : 'fee_small', fee.round().toString());

  String get regionCode => Region.current.code;

  double get defaultCarcassPrice => settingNum('carcassPrice') ?? Region.carcass ?? 0;

  /// Karkas fiyatını kullanıcı mı girdi (true) yoksa bölge varsayılanı mı kullanılıyor.
  bool get userCarcassPrice => settingNum('carcassPrice') != null;

  /// Kullanılan karkas fiyatının tarihi (ISO): kullanıcınınki ya da varsayılanın.
  String? get carcassPriceDate => userCarcassPrice ? settings['carcassPriceAt'] : Region.priceDate('carcass');

  Future<void> setCarcassPrice(double v) async {
    await setSetting('carcassPrice', v.toString());
    await setSetting('carcassPriceAt', toIso(today()));
  }

  /// Fiyatı [days] günden uzun süredir güncellenmeyen, stoğu olan yemler.
  List<Feed> staleFeedPrices({int days = 90}) {
    final limit = toIso(today().subtract(Duration(days: days)));
    return [
      for (final f in feeds)
        if (f.stockKg > 0 && f.pricePerKg > 0 && (settings['feedPriceAt_${f.id}'] ?? '9999').compareTo(limit) < 0) f
    ];
  }
  bool get notificationsOn => settings['notifications'] != '0';

  static const defaultTimes = {'Sabah': '07:00', 'Öğle': '12:30', 'Akşam': '18:00'};
  String slotTime(String slot) => settings['time_$slot'] ?? defaultTimes[slot] ?? '';

  /// Süt alım fiyatı (₺/litre). İnek için Ulusal Süt Konseyi tavsiye fiyatı (1 Mayıs 2026: 24,30 TL,
  /// %3,6 yağ / %3,2 protein) varsayılan alınır; diğer türlerde kullanıcı kendi fiyatını girer.
  double milkPrice(String species) =>
      settingNum('milkPrice_$species') ?? (species == Species.sigir ? (Region.milk ?? 0) : 0);

  /// [iso] tarihindeki süt fiyatı: o tarihte geçerli olan kayıtlı fiyat; kayıt yoksa bugünkü fiyat.
  double milkPriceAt(String species, String iso) => _priceAt('milk', species, iso) ?? milkPrice(species);

  /// Süt fiyatını [date] tarihinden (varsayılan bugün) itibaren geçerli olarak kaydeder. Geçmiş gelir eski fiyatla kalır.
  Future<void> setMilkPrice(String species, double price, {String? date}) async {
    final d = date ?? toIso(today());
    await _recordPrice('milk', species, d, price, oldValue: milkPrice(species));
    if (d.compareTo(toIso(today())) <= 0) {
      // Bugün geçerli olan fiyat ayarı: en son tarihli kayıt
      final cur = _priceAt('milk', species, toIso(today())) ?? price;
      await _db.setSetting('milkPrice_$species', cur.toString());
      settings['milkPrice_$species'] = cur.toString();
    }
    await _reload();
  }

  List<PriceEntry> priceEntries(String kind, String ref) =>
      priceHistory.where((p) => p.kind == kind && p.ref == ref).toList()..sort((a, b) => a.date.compareTo(b.date));

  Future<void> deletePriceEntry(PriceEntry p) async {
    await _db.delete('price_history', p.id!);
    await _reload();
    if (p.kind == 'milk') {
      final cur = _priceAt('milk', p.ref, toIso(today()));
      if (cur != null) {
        await _db.setSetting('milkPrice_${p.ref}', cur.toString());
        settings['milkPrice_${p.ref}'] = cur.toString();
      }
      notifyListeners();
    }
  }

  /// Fiyat kaydı ekler. Bu fiyat için hiç kayıt yoksa önce eski fiyatı "baştan beri" olarak yazar,
  /// böylece geçmiş günler eski fiyatla hesaplanır. Aynı gün kaydı varsa üzerine yazar.
  Future<void> _recordPrice(String kind, String ref, String date, double value, {double? oldValue}) async {
    final rows = priceEntries(kind, ref);
    if (rows.isEmpty && oldValue != null && oldValue > 0 && date != '0000-01-01') {
      await _db.insert('price_history', PriceEntry(kind: kind, ref: ref, date: '0000-01-01', value: oldValue).toMap());
    }
    final same = rows.where((r) => r.date == date).toList();
    if (same.isNotEmpty) {
      same.first.value = value;
      await _db.update('price_history', same.first.toMap());
    } else {
      await _db.insert('price_history', PriceEntry(kind: kind, ref: ref, date: date, value: value).toMap());
    }
  }

  /// Kayıtlı fiyatlardan [iso] tarihinde geçerli olan; kayıt yoksa null.
  /// İlk kayıttan önceki günler için ilk kayıt kullanılır.
  double? _priceAt(String kind, String ref, String iso) {
    PriceEntry? first, best;
    for (final p in priceHistory) {
      if (p.kind != kind || p.ref != ref) continue;
      first ??= p;
      if (p.date.compareTo(iso) <= 0) best = p; // liste tarihe göre sıralı
    }
    return (best ?? first)?.value;
  }

  Future<void> setSetting(String key, String value) async {
    if (key == 'region' && value != settings['region']) {
      Region.set(value);
      // Bölge değişince elle girilmiş fiyatlar eski para birimindedir: o bölgenin güncel varsayılanına dön.
      for (final k in settings.keys.where((k) => k == 'carcassPrice' || k.startsWith('milkPrice_')).toList()) {
        await _db.setSetting(k, '');
        settings.remove(k);
      }
      for (final p in priceHistory.where((p) => p.kind == 'milk').toList()) {
        await _db.delete('price_history', p.id!);
      }
      priceHistory.removeWhere((p) => p.kind == 'milk');
      _clearCostCache();
    }
    await _db.setSetting(key, value);
    settings[key] = value;
    notifyListeners();
  }

  Future<void> completeOnboarding({required String name, required String type, required bool demo, String region = 'TR'}) async {
    await _db.wipe();
    Region.set(region);
    await _db.setSetting('farmerName', name);
    await _db.setSetting('farmType', type);
    await _db.setSetting('region', region);
    if (demo) await _seedDemo();
    await _db.setSetting('onboarded', '1');
    await _reload();
    await rescheduleNotifications();
  }

  Future<void> eraseEverything() async {
    await _db.wipe();
    await _reload();
    await rescheduleNotifications();
  }

  // ---------------------------------------------------------------- Hayvanlar
  List<Animal> get activeAnimals => animals.where((a) => a.isActive).toList();
  List<Animal> get archivedAnimals => animals.where((a) => !a.isActive).toList();

  Animal? animalById(int? id) {
    for (final a in animals) {
      if (a.id == id) return a;
    }
    return null;
  }

  Animal? animalByTag(String tag) {
    final t = tag.trim().toUpperCase();
    for (final a in animals) {
      if (a.tag.toUpperCase() == t) return a;
    }
    return null;
  }

  /// Sesli girişte "12 numaralı" gibi kısa numaralar için: küpe sonu eşleşmesi.
  /// "TR-34-0012" küpesi için "12" söylenmesi yeterli olsun: son sayı grubu karşılaştırılır.
  Animal? animalByShortNumber(String number) {
    final wanted = int.tryParse(number);
    if (wanted == null) return null;
    final matches = activeAnimals.where((a) {
      final groups = a.tag.split(RegExp(r'[^0-9]+')).where((s) => s.isNotEmpty).toList();
      if (groups.isEmpty) return false;
      return int.tryParse(groups.last) == wanted;
    }).toList();
    return matches.length == 1 ? matches.first : null;
  }

  bool tagExists(String tag, {int? exceptId}) =>
      animals.any((a) => a.tag.toUpperCase() == tag.trim().toUpperCase() && a.id != exceptId);

  Future<int> addAnimal(Animal a) async {
    a.tag = a.tag.trim().toUpperCase();
    final id = await _db.insert('animals', a.toMap());
    if (a.entryWeight != null && a.entryWeight! > 0) {
      await _db.insert('weighings', Weighing(animalId: id, date: a.entryDate, kg: a.entryWeight!, note: 'Giriş tartımı').toMap());
    }
    await _reload();
    _saved();
    return id;
  }

  // ---------------------------------------------------------------- Üreme
  List<ReproEvent> reproOf(int animalId) => repro.where((e) => e.animalId == animalId).toList();

  /// Üreme olayı ekler ve hayvanın gebelik / doğum bilgilerini günceller.
  /// [calves] doğumda yavruları yeni hayvan olarak ekler (küpe, cinsiyet).
  Future<void> addRepro(ReproEvent e, {List<(String, String)> calves = const []}) async {
    await _db.insert('repro_events', e.toMap());
    final mother = animals.where((x) => x.id == e.animalId).firstOrNull;
    if (mother != null && e.type == ReproType.birth) {
      for (final c in calves) {
        final tag = c.$1.trim().toUpperCase();
        if (tag.isEmpty || animals.any((x) => x.tag == tag)) continue;
        await _db.insert(
            'animals',
            Animal(
              tag: tag,
              species: mother.species,
              sex: c.$2,
              breed: mother.breed,
              entryDate: e.date,
              birthDate: e.date,
              motherTag: mother.tag,
              groupName: mother.groupName,
            ).toMap());
      }
    }
    await _reload();
    if (mother != null) await _syncRepro(mother.id!);
    await rescheduleNotifications();
    _saved();
  }

  Future<void> deleteRepro(ReproEvent e) async {
    await _db.delete('repro_events', e.id!);
    await _reload();
    await _syncRepro(e.animalId);
    await rescheduleNotifications();
  }

  /// Toplu koç/teke katımı: her dişiye bir kayıt; sonunda tek seferde yenilenir.
  Future<void> addReproBatch(List<ReproEvent> list) async {
    for (final e in list) {
      await _db.insert('repro_events', e.toMap());
    }
    await _reload();
    for (final id in {for (final e in list) e.animalId}) {
      await _syncRepro(id, reload: false);
    }
    await _reload();
    await rescheduleNotifications();
    _saved();
  }

  /// Koç/teke sürüden çıkarıldı: katım kayıtlarına bitiş tarihi yazılır.
  Future<void> endMating(List<ReproEvent> list, String endIso) async {
    for (final e in list) {
      e.result = endIso;
      await _db.update('repro_events', e.toMap());
    }
    await _reload();
    await rescheduleNotifications();
    _saved();
  }

  /// Hayvan kartındaki gebelik, tohumlama, son doğum ve doğum sayısını üreme kayıtlarından yeniden hesaplar.
  /// Üreme kaydı olmayan hayvanda elle girilmiş bilgilere dokunmaz.
  Future<void> _syncRepro(int animalId, {bool reload = true}) async {
    final a = animals.where((x) => x.id == animalId).firstOrNull;
    if (a == null) return;
    final ev = reproOf(animalId)..sort((x, y) => x.date.compareTo(y.date) != 0 ? x.date.compareTo(y.date) : (x.id ?? 0).compareTo(y.id ?? 0));
    if (ev.isEmpty) return;
    final births = ev.where((e) => e.type == ReproType.birth).toList();
    if (births.isNotEmpty) {
      a.calvingDate = births.last.date;
      final before = a.parity ?? 0;
      // Doğum sayısı: kayıtlı doğumlardan az olamaz
      if (before < births.length) a.parity = births.length;
    }
    // Son doğum / düşükten sonraki olaylara göre gebelik durumu
    final lastEnd = ev.lastWhere((e) => e.type == ReproType.birth || e.type == ReproType.abortion,
        orElse: () => ReproEvent(animalId: animalId, date: '0000-00-00', type: ''));
    final after = lastEnd.type.isEmpty ? ev : ev.where((e) => e.date.compareTo(lastEnd.date) > 0).toList();
    // Koç katımı da bir aşımdır; ama tek bir tarih olmadığı için tohumlama tarihi olarak yazılmaz
    final ins = after.where((e) => e.type == ReproType.insemination || e.type == ReproType.mating).toList();
    final checks = after.where((e) => e.type == ReproType.check).toList();
    if (lastEnd.type.isNotEmpty && ins.isEmpty) {
      a.pregnant = false;
      a.inseminationDate = null;
    }
    if (ins.isNotEmpty) {
      a.inseminationDate = ins.last.type == ReproType.insemination ? ins.last.date : null;
      final laterCheck = checks.where((c) => c.date.compareTo(ins.last.date) >= 0).toList();
      if (laterCheck.isEmpty) {
        a.pregnant = null; // kontrol bekleniyor
      } else {
        a.pregnant = laterCheck.last.result == 'gebe';
      }
    } else if (checks.isNotEmpty) {
      a.pregnant = checks.last.result == 'gebe';
    }
    await _db.update('animals', a.toMap());
    if (reload) await _reload();
  }

  /// [recordMove] false ise grup değişikliği "düzeltme" sayılır, geçiş kaydı tutulmaz.
  Future<void> updateAnimal(Animal a, {String? moveDate, bool recordMove = true}) async {
    final old = await _db.db.query('animals', columns: ['group_name'], where: 'id = ?', whereArgs: [a.id]);
    final oldGroup = old.isEmpty ? null : old.first['group_name'] as String?;
    await _db.update('animals', a.toMap());
    if (recordMove && oldGroup != null && oldGroup != a.groupName) {
      await _db.insert('group_moves',
          GroupMove(animalId: a.id!, date: moveDate ?? toIso(today()), fromGroup: oldGroup, toGroup: a.groupName).toMap());
    }
    await _reload();
    _saved();
  }

  /// Birden fazla hayvanı başka gruba taşır (geçiş tarihi kaydedilir).
  Future<void> moveAnimals(List<Animal> list, String group, {String? date}) async {
    final d = date ?? toIso(today());
    for (final a in list) {
      if (a.groupName == group) continue;
      await _db.insert('group_moves', GroupMove(animalId: a.id!, date: d, fromGroup: a.groupName, toGroup: group).toMap());
      a.groupName = group;
      await _db.update('animals', a.toMap());
    }
    await _reload();
    _saved();
  }

  List<GroupMove> movesOf(int animalId) => groupMoves.where((m) => m.animalId == animalId).toList();

  /// Hayvanın [iso] tarihindeki grubu (grup geçiş kayıtlarına göre).
  String groupAt(Animal a, String iso) {
    final list = _movesByAnimal[a.id];
    if (list == null || list.isEmpty) return a.groupName;
    GroupMove? first, best;
    for (final m in list) {
      first ??= m;
      if (m.date.compareTo(iso) <= 0) best = m;
    }
    if (best != null) return best.toGroup;
    if (first != null) return first.fromGroup;
    return a.groupName;
  }

  Future<void> exitAnimal(
    Animal a, {
    required String status,
    required String date,
    double? carcassKg,
    double? carcassPrice,
    double? slaughterFee,
    double? salePrice,
    String reason = '',
  }) async {
    a
      ..status = status
      ..exitDate = date
      ..carcassKg = carcassKg
      ..carcassPrice = carcassPrice
      ..slaughterFee = slaughterFee
      ..salePrice = salePrice
      ..exitReason = reason;
    await updateAnimal(a);
    _saved();
  }

  /// Yedek hatırlatması: ortak hesap kullanılmıyorsa ve 30 günden uzun süredir yedek alınmadıysa.
  /// "Sonra" denirse 7 gün susar.
  bool get needsBackupReminder {
    if (activeAnimals.isEmpty || (settings['farm_id'] ?? '').isNotEmpty) return false;
    final now = DateTime.now();
    final snooze = DateTime.tryParse(settings['backupSnooze'] ?? '');
    if (snooze != null && now.difference(snooze).inDays < 7) return false;
    final last = DateTime.tryParse(settings['lastBackup'] ?? '');
    if (last != null) return now.difference(last).inDays >= 30;
    // Hiç yedek yok: ilk hayvan eklendikten bir hafta sonra hatırlat.
    final first = animals.map((a) => a.entryDate).fold<String?>(null, (m, d) => m == null || d.compareTo(m) < 0 ? d : m);
    return first != null && daysBetween(fromIso(first), today()) >= 7;
  }

  Future<void> snoozeBackupReminder() => setSetting('backupSnooze', DateTime.now().toIso8601String());

  /// Karkas kilosu tahminle mi kaydedildi (kesimhane fişi henüz girilmedi).
  bool carcassIsEstimate(Animal a) => settings['carcassEst_${a.id}'] == '1';

  Future<void> markCarcassEstimate(Animal a, bool estimate) async {
    if (carcassIsEstimate(a) == estimate) return;
    await setSetting('carcassEst_${a.id}', estimate ? '1' : '');
  }

  /// Çiftçinin kendi kesimlerinden ortalama randıman (soğuk karkas / son canlı tartım).
  /// Tahminle kaydedilenler sayılmaz. En az 2 kesim yoksa null.
  ({double pct, int n})? ownDressing(String species) {
    var sum = 0.0;
    var n = 0;
    for (final a in animals) {
      if (a.species != species || a.status != AnimalStatus.kesildi || a.carcassKg == null || carcassIsEstimate(a)) continue;
      final live = lastWeight(a);
      if (live == null || live <= 0) continue;
      final r = a.carcassKg! / live;
      if (r < 0.3 || r > 0.75) continue; // hatalı giriş
      sum += r;
      n++;
    }
    return n < 2 ? null : (pct: sum / n, n: n);
  }

  Future<void> undoExit(Animal a) async {
    a
      ..status = AnimalStatus.aktif
      ..exitDate = null
      ..carcassKg = null
      ..carcassPrice = null
      ..slaughterFee = null
      ..salePrice = null
      ..exitReason = '';
    await updateAnimal(a);
    await markCarcassEstimate(a, false);
  }

  int countBySpecies(String species) => activeAnimals.where((a) => a.species == species).length;

  // ---------------------------------------------------------------- Tartım
  List<Weighing> weighingsOf(int animalId) {
    final list = weighings.where((w) => w.animalId == animalId).toList();
    list.sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
    });
    return list;
  }

  double? lastWeight(Animal a) {
    final w = weighingsOf(a.id!);
    if (w.isNotEmpty) return w.last.kg;
    return a.entryWeight;
  }

  GrowthStats? growth(Animal a) => growthOf(weighingsOf(a.id!));

  Future<void> addWeighing(int animalId, String date, double kg, {String note = ''}) async {
    await _db.insert('weighings', Weighing(animalId: animalId, date: date, kg: kg, note: note).toMap());
    await _reload();
    _saved();
  }

  /// Toplu tartım: hayvan kimliği -> kg, hepsi aynı tarihte. Tek seferde kaydeder.
  Future<void> addWeighings(Map<int, double> kgById, String date, {String note = ''}) async {
    for (final e in kgById.entries) {
      if (e.value <= 0) continue;
      await _db.insert('weighings', Weighing(animalId: e.key, date: date, kg: e.value, note: note).toMap());
    }
    await _reload();
    _saved();
  }

  /// Birden fazla hayvanı tek seferde ekler. Küpesi zaten kayıtlı olanları atlar; eklenen sayısını döndürür.
  Future<int> addAnimals(List<Animal> list) async {
    var n = 0;
    final seen = <String>{for (final a in animals) a.tag.toUpperCase()};
    for (final a in list) {
      a.tag = a.tag.trim().toUpperCase();
      if (a.tag.isEmpty || seen.contains(a.tag)) continue;
      seen.add(a.tag);
      final id = await _db.insert('animals', a.toMap());
      if (a.entryWeight != null && a.entryWeight! > 0) {
        await _db.insert('weighings', Weighing(animalId: id, date: a.entryDate, kg: a.entryWeight!, note: 'Giriş tartımı').toMap());
      }
      n++;
    }
    await _reload();
    _saved();
    return n;
  }

  Future<void> deleteWeighing(Weighing w) async {
    await _db.delete('weighings', w.id!);
    await _reload();
  }

  // ---------------------------------------------------------------- Gruplar ve rasyon
  List<String> get groups {
    final set = <String>{...activeAnimals.map((a) => a.groupName), ...rations.map((r) => r.groupName)};
    final list = set.where((g) => g.trim().isNotEmpty).toList()..sort();
    return list;
  }

  List<Animal> animalsInGroup(String g) => activeAnimals.where((a) => a.groupName == g).toList();

  Feed? feedById(int id) {
    for (final f in feeds) {
      if (f.id == id) return f;
    }
    return null;
  }

  List<RationItem> rationOf(String g) =>
      rations.where((r) => r.groupName == g && feedById(r.feedId) != null).toList();

  double rationKgPerHead(String g) => rationOf(g).fold(0.0, (s, r) => s + r.kgPerHead);

  double rationCostPerHead(String g) =>
      rationOf(g).fold(0.0, (s, r) => s + r.kgPerHead * (feedById(r.feedId)?.pricePerKg ?? 0.0));

  Future<void> setRation(String g, int feedId, double kgPerHead, {String? date}) async {
    RationItem? existing;
    for (final r in rations) {
      if (r.groupName == g && r.feedId == feedId) existing = r;
    }
    final oldKg = existing?.kgPerHead ?? 0.0;
    if ((oldKg - math.max(0.0, kgPerHead)).abs() > 1e-9) {
      final d = date ?? toIso(today());
      final hist = rationHistory.where((h) => h.groupName == g && h.feedId == feedId).toList();
      if (hist.isEmpty && oldKg > 0) {
        await _db.insert('ration_history', RationChange(date: '0000-01-01', groupName: g, feedId: feedId, kgPerHead: oldKg).toMap());
      }
      final same = hist.where((h) => h.date == d).toList();
      if (same.isNotEmpty) {
        same.first.kgPerHead = math.max(0.0, kgPerHead);
        await _db.update('ration_history', same.first.toMap());
      } else {
        await _db.insert('ration_history', RationChange(date: d, groupName: g, feedId: feedId, kgPerHead: math.max(0.0, kgPerHead)).toMap());
      }
    }
    if (kgPerHead <= 0) {
      if (existing != null) await _db.delete('ration_items', existing.id!);
    } else if (existing != null) {
      existing.kgPerHead = kgPerHead;
      await _db.update('ration_items', existing.toMap());
    } else {
      await _db.insert('ration_items', RationItem(groupName: g, feedId: feedId, kgPerHead: kgPerHead).toMap());
    }
    await _reload();
    _saved();
  }

  /// Bir yemin tüm gruplardaki günlük toplam kullanımı (kg).
  double dailyUseKg(int feedId) {
    var total = 0.0;
    for (final r in rations.where((r) => r.feedId == feedId)) {
      total += r.kgPerHead * animalsInGroup(r.groupName).length;
    }
    return total;
  }

  /// Son 14 günün yemleme kayıtlarına göre gerçek günlük tüketim (kg). En az 3 gün kayıt yoksa null.
  double? actualDailyUseKg(int feedId) {
    final since = toIso(today().subtract(const Duration(days: 14)));
    final byDay = <String, double>{};
    for (final l in feedLogs) {
      if (l.feedId == feedId && l.date.compareTo(since) >= 0) byDay[l.date] = (byDay[l.date] ?? 0) + l.kg;
    }
    if (byDay.length < 3) return null;
    return byDay.values.fold(0.0, (a, b) => a + b) / byDay.length;
  }

  /// Stok tahmininde kullanılan günlük tüketim: yemleme kaydı varsa gerçek, yoksa rasyon.
  double effectiveDailyUseKg(int feedId) => actualDailyUseKg(feedId) ?? dailyUseKg(feedId);

  /// Stok kaç gün yeter? Kullanım yoksa null. Yemleme kayıtları varsa gerçek tüketime göre.
  int? daysLeft(Feed f) {
    final use = effectiveDailyUseKg(f.id!);
    if (use <= 0) return null;
    return (f.stockKg / use).floor();
  }

  double get dailyFeedCost {
    var total = 0.0;
    for (final g in groups) {
      total += rationCostPerHead(g) * animalsInGroup(g).length;
    }
    return total;
  }

  /// Bu hayvanın çiftlikteki süresince yediği yemin tutarı (yemleme kayıtları + kaydı olmayan günlerde rasyon tahmini).
  double estimatedFeedCost(Animal a) => feedCostOf(a).total;

  // ---------------------------------------------------------------- Yem maliyeti (tarihli)
  final Map<String, double> _costCache = {};
  final Map<String, int> _headCache = {};
  Map<String, double> _groupLogCost = {};
  Map<String, double> _animalLogCost = {};
  Set<String> _loggedGroups = {};
  Map<int, List<GroupMove>> _movesByAnimal = {};
  final Map<int, FeedCost> _lifeCost = {};

  void _clearCostCache() {
    _costCache.clear();
    _headCache.clear();
    _lifeCost.clear();
    _movesByAnimal = {};
    for (final m in groupMoves) {
      _movesByAnimal.putIfAbsent(m.animalId, () => []).add(m);
    }
    _groupLogCost = {};
    _animalLogCost = {};
    _loggedGroups = {};
    for (final l in feedLogs) {
      if (l.animalId == null) {
        final k = '${l.groupName}|${l.date}';
        _groupLogCost[k] = (_groupLogCost[k] ?? 0) + l.cost;
        _loggedGroups.add(l.groupName);
      } else {
        final k = '${l.animalId}|${l.date}';
        _animalLogCost[k] = (_animalLogCost[k] ?? 0) + l.cost;
      }
    }
  }

  /// Yemin [iso] tarihindeki kg fiyatı (fiyat geçmişine göre).
  double feedPriceAt(Feed f, String iso) => _priceAt('feed', '${f.id}', iso) ?? f.pricePerKg;

  /// Grubun [iso] tarihindeki hayvan başı rasyonu: yem kimliği -> kg.
  Map<int, double> rationAt(String g, String iso) {
    final out = <int, double>{};
    final withHistory = <int>{};
    for (final h in rationHistory) {
      if (h.groupName != g) continue;
      withHistory.add(h.feedId);
      if (h.date.compareTo(iso) <= 0) out[h.feedId] = h.kgPerHead; // tarihe göre sıralı: sonuncusu geçerli
    }
    for (final r in rations) {
      if (r.groupName == g && !withHistory.contains(r.feedId)) out[r.feedId] = r.kgPerHead;
    }
    out.removeWhere((id, kg) => kg <= 0 || feedById(id) == null);
    return out;
  }

  /// Grubun [iso] günündeki hayvan başı rasyon maliyeti (o günkü rasyon ve fiyatlarla).
  double rationCostAt(String g, String iso) => _costCache.putIfAbsent('$g|$iso', () {
        var t = 0.0;
        rationAt(g, iso).forEach((id, kg) => t += kg * feedPriceAt(feedById(id)!, iso));
        return t;
      });

  /// [iso] gününde çiftlikte olan ve o gün [g] grubunda bulunan hayvan sayısı.
  int headcountAt(String g, String iso) => _headCache.putIfAbsent('$g|$iso', () {
        var n = 0;
        for (final a in animals) {
          if (a.entryDate.compareTo(iso) > 0) continue;
          if (!a.isActive && a.exitDate != null && a.exitDate!.compareTo(iso) <= 0) continue;
          if (groupAt(a, iso) == g) n++;
        }
        return n;
      });

  /// Grubun o gün yemleme kaydı var mı?
  bool groupFedOn(String g, String iso) => _groupLogCost.containsKey('$g|$iso');

  /// Hayvanın [from]–[to] arası yem maliyeti (to hariç; gün sayısı = to − from).
  /// Grubun yemleme kaydı olan günlerde gerçek tutar hayvan sayısına bölünür; kaydı olmayan günlerde
  /// o günkü rasyon ve fiyatla tahmin edilir ve "tahmini" sayılır.
  FeedCost feedCostOf(Animal a, {DateTime? from, DateTime? to}) {
    if (from == null && to == null) {
      final c = _lifeCost[a.id];
      if (c != null) return c;
      return _lifeCost[a.id!] = _feedCost(a, null, null);
    }
    return _feedCost(a, from, to);
  }

  FeedCost _feedCost(Animal a, DateTime? from, DateTime? to) {
    final entry = fromIso(a.entryDate);
    final endAnimal = a.isActive || a.exitDate == null ? today() : fromIso(a.exitDate!);
    final start = from == null || from.isBefore(entry) ? entry : from;
    final end = to == null || to.isAfter(endAnimal) ? endAnimal : to;
    var actual = 0.0, est = 0.0;
    var aDays = 0, eDays = 0;
    final n = daysBetween(start, end);
    for (var i = 0; i < n; i++) {
      final iso = toIso(DateTime(start.year, start.month, start.day + i));
      final g = groupAt(a, iso);
      final logged = _groupLogCost['$g|$iso'];
      if (logged != null) {
        final heads = headcountAt(g, iso);
        actual += heads > 0 ? logged / heads : 0;
        aDays++;
      } else {
        est += rationCostAt(g, iso);
        eDays++;
      }
      final single = _animalLogCost['${a.id}|$iso'];
      if (single != null) actual += single;
    }
    return FeedCost(actual: actual, estimated: est, actualDays: aDays, estimatedDays: eDays);
  }

  /// Yemleme kaydı kullanan gruplarda son [days] gün içinde kaydı olmayan günler (bugün hariç).
  List<String> missingFeedDays(String g, {int days = 7}) {
    if (!_loggedGroups.contains(g) || rationOf(g).isEmpty) return [];
    final out = <String>[];
    for (var i = days; i >= 1; i--) {
      final iso = toIso(today().subtract(Duration(days: i)));
      if (headcountAt(g, iso) > 0 && !groupFedOn(g, iso)) out.add(iso);
    }
    return out;
  }

  /// Yemleme kaydı kullanılıyor mu (son 14 günde en az bir kayıt)?
  bool get usesFeedLogs {
    final since = toIso(today().subtract(const Duration(days: 14)));
    return feedLogs.any((l) => l.date.compareTo(since) >= 0);
  }

  /// Rasyonu olan ama bugün yemleme kaydı girilmemiş gruplar.
  List<String> get unfedGroupsToday =>
      groups.where((g) => rationOf(g).isNotEmpty && animalsInGroup(g).isNotEmpty && !fedToday(g)).toList();

  int daysOnFarm(Animal a) {
    final end = a.isActive || a.exitDate == null ? today() : fromIso(a.exitDate!);
    return math.max(0, daysBetween(fromIso(a.entryDate), end));
  }

  // ---------------------------------------------------------------- Yem stoğu ve yemleme
  Future<void> addStock({required String name, required double kg, required double price, required String icon}) async {
    Feed? existing;
    for (final f in feeds) {
      if (f.name.toLowerCase() == name.toLowerCase()) existing = f;
    }
    final d = toIso(today());
    if (existing != null) {
      final old = existing.pricePerKg;
      existing
        ..stockKg += kg
        ..pricePerKg = price > 0 ? price : existing.pricePerKg;
      await _db.update('feeds', existing.toMap());
      if (price > 0 && (price - old).abs() > 1e-9) await _recordPrice('feed', '${existing.id}', d, price, oldValue: old);
      if (price > 0) await _db.setSetting('feedPriceAt_${existing.id}', d);
    } else {
      final id = await _db.insert('feeds', Feed(name: name, stockKg: kg, pricePerKg: price, icon: icon).toMap());
      if (price > 0) await _recordPrice('feed', '$id', '0000-01-01', price);
      if (price > 0) await _db.setSetting('feedPriceAt_$id', d);
    }
    await _reload();
    _saved();
  }

  Future<void> updateFeed(Feed f, {String? priceDate}) async {
    final old = await _db.db.query('feeds', columns: ['price_per_kg'], where: 'id = ?', whereArgs: [f.id]);
    final oldPrice = old.isEmpty ? null : (old.first['price_per_kg'] as num?)?.toDouble();
    await _db.update('feeds', f.toMap());
    if (oldPrice != null && (oldPrice - f.pricePerKg).abs() > 1e-9) {
      await _recordPrice('feed', '${f.id}', priceDate ?? toIso(today()), f.pricePerKg, oldValue: oldPrice);
      await _db.setSetting('feedPriceAt_${f.id}', priceDate ?? toIso(today()));
    }
    await _reload();
    _saved();
  }

  List<FeedLog> groupLogsOn(String g, String date) =>
      feedLogs.where((l) => l.groupName == g && l.date == date && l.animalId == null).toList();

  bool fedToday(String g) => groupLogsOn(g, toIso(today())).isNotEmpty;

  /// Gruba verilen yemi kaydeder ve stoktan düşer. kgByFeed: feedId -> verilen toplam kg.
  /// [date] boşsa bugün; geçmiş bir gün için de girilebilir (o günkü fiyatla).
  Future<void> feedGroup(String g, Map<int, double> kgByFeed, {required Map<int, double> planned, String? date}) async {
    date ??= toIso(today());
    for (final entry in kgByFeed.entries) {
      final f = feedById(entry.key);
      if (f == null || entry.value <= 0) continue;
      final give = math.min(entry.value, f.stockKg);
      if (give <= 0) continue;
      final plan = planned[entry.key] ?? 0.0;
      await _db.insert(
        'feed_logs',
        FeedLog(
          date: date,
          groupName: g,
          feedId: f.id!,
          kg: give,
          cost: give * feedPriceAt(f, date),
          planned: (entry.value - plan).abs() < 0.05,
        ).toMap(),
      );
      f.stockKg -= give;
      await _db.update('feeds', f.toMap());
    }
    await _reload();
    await rescheduleNotifications();
    _saved();
  }

  Future<void> undoGroupFeeding(String g, {String? date}) async {
    for (final l in groupLogsOn(g, date ?? toIso(today()))) {
      final f = feedById(l.feedId);
      if (f != null) {
        f.stockKg += l.kg;
        await _db.update('feeds', f.toMap());
      }
      await _db.delete('feed_logs', l.id!);
    }
    await _reload();
  }

  /// Tek hayvana verilen yem (ör. sesli kayıt). [date] boşsa bugün.
  Future<void> feedSingle(Animal a, Feed f, double kg, {String? date}) async {
    date ??= toIso(today());
    final give = math.min(kg, f.stockKg);
    if (give <= 0) return;
    await _db.insert(
      'feed_logs',
      FeedLog(
        date: date,
        groupName: a.groupName,
        animalId: a.id,
        feedId: f.id!,
        kg: give,
        cost: give * feedPriceAt(f, date),
        planned: false,
      ).toMap(),
    );
    f.stockKg -= give;
    await _db.update('feeds', f.toMap());
    await _reload();
    _saved();
  }

  // ---------------------------------------------------------------- Sağlık
  List<HealthRecord> healthOf(int animalId) => health.where((h) => h.animalId == animalId).toList();

  List<HealthRecord> get pendingVaccines => health
      .where((h) => h.type == HealthType.asi && !h.done && (animalById(h.animalId)?.isActive ?? false))
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  List<HealthRecord> get ongoingTreatments =>
      health.where((h) => h.type == HealthType.tedavi && h.ongoing && (animalById(h.animalId)?.isActive ?? false)).toList();

  List<HealthRecord> get activeWithdrawals {
    final t = toIso(today());
    return health
        .where((h) =>
            h.withdrawalEnd != null &&
            h.withdrawalEnd!.compareTo(t) >= 0 &&
            (animalById(h.animalId)?.isActive ?? false))
        .toList()
      ..sort((a, b) => a.withdrawalEnd!.compareTo(b.withdrawalEnd!));
  }

  HealthRecord? withdrawalFor(int animalId) {
    for (final h in activeWithdrawals) {
      if (h.animalId == animalId) return h;
    }
    return null;
  }

  Future<void> addHealth(HealthRecord h) async {
    await _db.insert('health_records', h.toMap());
    await _reload();
    _saved();
  }

  Future<void> updateHealth(HealthRecord h) async {
    await _db.update('health_records', h.toMap());
    await _reload();
    _saved();
  }

  // ---------------------------------------------------------------- Giderler ve kârlılık
  List<Expense> expensesOf(int animalId) => expenses.where((e) => e.animalId == animalId).toList();

  Future<void> addExpense(Expense e) async {
    await _db.insert('expenses', e.toMap());
    await _reload();
    _saved();
  }

  Future<void> deleteExpense(Expense e) async {
    await _db.delete('expenses', e.id!);
    await _reload();
  }

  /// Sağlık kayıtlarındaki masraflar + elle girilen giderler (yem hariç).
  double otherCostsOf(Animal a) {
    final manual = expensesOf(a.id!).fold(0.0, (s, e) => s + e.amount);
    final vet = healthOf(a.id!).fold(0.0, (s, h) => s + h.cost);
    return manual + vet;
  }

  double totalCostOf(Animal a) => (a.buyPrice ?? 0.0) + estimatedFeedCost(a) + otherCostsOf(a);

  // ---------------------------------------------------------------- Dönemsel kâr / zarar
  /// Tartımlardan bir tarihteki kiloyu tahmin eder (iki tartım arası doğrusal). Tartım yoksa null.
  double? weightAt(Animal a, DateTime d) {
    final list = weighingsOf(a.id!);
    if (list.isEmpty) return null;
    final iso = toIso(d);
    if (iso.compareTo(list.first.date) <= 0) return list.first.kg;
    if (iso.compareTo(list.last.date) >= 0) return list.last.kg;
    for (var i = 1; i < list.length; i++) {
      if (iso.compareTo(list[i].date) <= 0) {
        final p = list[i - 1], n = list[i];
        final span = daysBetween(fromIso(p.date), fromIso(n.date));
        if (span <= 0) return n.kg;
        return p.kg + (n.kg - p.kg) * daysBetween(fromIso(p.date), d) / span;
      }
    }
    return list.last.kg;
  }

  /// Bütün gruplar (arşivdeki hayvanlarınkiler dahil).
  List<String> get allGroups {
    final set = <String>{...groups, ...animals.map((a) => a.groupName)};
    return set.where((g) => g.trim().isNotEmpty).toList()..sort();
  }

  /// [from]–[to] arası (iki gün dahil) gelir ve giderler. [group] verilirse sadece o grup.
  ProfitSummary profitFor(DateTime from, DateTime to, {String? group}) {
    final a0 = toIso(from), b0 = toIso(to);
    bool inRange(String? iso) => iso != null && iso.compareTo(a0) >= 0 && iso.compareTo(b0) <= 0;
    final list = animals.where((a) => group == null || a.groupName == group).toList();
    final ids = {for (final a in list) a.id};
    var sales = 0.0, purchases = 0.0, feed = 0.0, feedEst = 0.0, slaughterFees = 0.0, vet = 0.0, other = 0.0, milkIncome = 0.0;
    var sold = 0, bought = 0, gainKg = 0.0, gainValue = 0.0;
    final price = defaultCarcassPrice;
    for (final a in list) {
      // Satış / kesim geliri
      if (!a.isActive && inRange(a.exitDate)) {
        if (a.status == AnimalStatus.kesildi) {
          sales += (a.carcassKg ?? 0.0) * (a.carcassPrice ?? 0.0);
          slaughterFees += a.slaughterFee ?? 0.0;
          sold++;
        } else if (a.status == AnimalStatus.satildi) {
          sales += a.salePrice ?? 0.0;
          sold++;
        }
      }
      // Alış
      if (inRange(a.entryDate)) {
        purchases += a.buyPrice ?? 0.0;
        bought++;
      }
      // Yem: dönem içinde çiftlikte kaldığı günler (yemleme kaydı ya da o günkü rasyon)
      final start = fromIso(a.entryDate).isAfter(from) ? fromIso(a.entryDate) : from;
      final endAnimal = a.isActive || a.exitDate == null ? today() : fromIso(a.exitDate!);
      // [to] dahil: yem hesabı bitiş gününü saymadığı için bir gün sonrası verilir
      // (aksi hâlde her ayın son günü hiçbir aya yazılmıyordu).
      final toEx = DateTime(to.year, to.month, to.day + 1);
      final end = endAnimal.isBefore(toEx) ? endAnimal : toEx;
      final days = daysBetween(start, end);
      if (days > 0) {
        final fc = feedCostOf(a, from: start, to: end);
        feed += fc.total;
        feedEst += fc.estimated;
      }
      // Elde kalanların kilo artışı (satılmadı, kâğıt üstünde)
      if (a.isActive && days > 0) {
        final w0 = weightAt(a, start), w1 = weightAt(a, end);
        if (w0 != null && w1 != null && w1 > w0) {
          final g = w1 - w0;
          gainKg += g;
          gainValue += estimateCarcass(a.species, 'orta', g).cold.mid * price;
        }
      }
    }
    for (final h in health) {
      if (ids.contains(h.animalId) && inRange(h.date)) vet += h.cost;
    }
    for (final e in expenses) {
      if (ids.contains(e.animalId) && inRange(e.date)) other += e.amount;
    }
    for (final m in milk) {
      if (!inRange(m.date)) continue;
      final g = m.animalId == null ? m.groupName : (animalById(m.animalId)?.groupName ?? '');
      if (group != null && g != group) continue;
      milkIncome += m.liters * milkPriceAt(m.species, m.date);
    }
    return ProfitSummary(
      sales: sales,
      milk: milkIncome,
      purchases: purchases,
      feed: feed,
      feedEstimated: feedEst,
      slaughterFees: slaughterFees,
      vet: vet,
      other: other,
      sold: sold,
      bought: bought,
      gainKg: gainKg,
      gainValue: gainValue,
    );
  }

  // ---------------------------------------------------------------- Günlük işler
  /// Bugün görünen işler: bugünün tek seferlik işleri + her gün tekrarlananlar.
  List<TaskItem> get todayTasks {
    final t = toIso(today());
    final list = tasks.where((x) => x.repeat || x.date == t).toList();
    list.sort((a, b) {
      final ta = a.time.isEmpty ? '99:99' : a.time;
      final tb = b.time.isEmpty ? '99:99' : b.time;
      return ta.compareTo(tb);
    });
    return list;
  }

  bool taskDoneToday(TaskItem t) => t.isDoneOn(toIso(today()));

  Future<void> addTask(String title, String whenLabel, {String time = '', bool repeat = false}) async {
    await _db.insert(
      'tasks',
      TaskItem(title: title, whenLabel: whenLabel, time: time, repeat: repeat, date: toIso(today())).toMap(),
    );
    await _reload();
    await rescheduleNotifications();
    _saved();
  }

  Future<void> toggleTask(TaskItem t) async {
    final d = toIso(today());
    if (t.repeat) {
      t.doneDate = t.doneDate == d ? null : d;
    } else {
      t.done = !t.done;
    }
    await _db.update('tasks', t.toMap());
    await _reload();
    await rescheduleNotifications();
  }

  Future<void> deleteTask(TaskItem t) async {
    await _db.delete('tasks', t.id!);
    await _reload();
    await rescheduleNotifications();
  }

  /// Sabah/Öğle/Akşam saati değişince bu dilimdeki işlerin saatini de güncelle.
  Future<void> setSlotTime(String slot, String time) async {
    await _db.setSetting('time_$slot', time);
    settings['time_$slot'] = time;
    for (final t in tasks.where((x) => x.whenLabel == slot)) {
      t.time = time;
      await _db.update('tasks', t.toMap());
    }
    await _reload();
    await rescheduleNotifications();
  }

  Future<void> rescheduleNotifications() {
    (String, String, bool)? feed;
    if (usesFeedLogs && settings['feedReminder'] != '0') {
      final parts = slotTime('Akşam').split(':');
      final h = ((int.tryParse(parts.first) ?? 18) + 2).clamp(0, 22);
      final m = parts.length > 1 ? parts[1] : '00';
      feed = ('${h.toString().padLeft(2, '0')}:$m', t('Bugünkü yemleme kaydını girdiniz mi? Girilmeyen günler rasyondan tahmin edilir.'), unfedGroupsToday.isEmpty);
    }
    return Notifier.rescheduleAll(tasks,
        enabled: notificationsOn, todayIso: toIso(today()), feedReminder: feed, births: birthReminders());
  }

  // ---------------------------------------------------------------- Süt
  static const milkSpecies = [Species.sigir, Species.manda, Species.koyun, Species.keci];

  /// Sağılabilecek hayvanlar: aktif, dişi, sağılan türden. Amacı "süt" olanlar önce.
  List<Animal> dairyAnimals(String species) {
    final list = activeAnimals.where((a) => a.species == species && a.sex == 'Dişi').toList();
    list.sort((a, b) {
      final pa = a.purpose == Purpose.sut ? 0 : 1;
      final pb = b.purpose == Purpose.sut ? 0 : 1;
      return pa != pb ? pa.compareTo(pb) : a.tag.compareTo(b.tag);
    });
    return list;
  }

  /// Süt ekranında gösterilecek türler.
  List<String> get milkSpeciesPresent => milkSpecies
      .where((sp) => milk.any((m) => m.species == sp) || activeAnimals.any((a) => a.species == sp && a.purpose == Purpose.sut))
      .toList();

  bool get showMilkModule =>
      farmType == FarmType.sut ||
      farmType == FarmType.karma ||
      farmType == FarmType.keci ||
      milk.isNotEmpty ||
      activeAnimals.any((a) => a.purpose == Purpose.sut);

  /// Sağılan hayvanların grupları (toplu giriş için).
  List<String> milkGroups(String species) {
    final set = <String>{
      ...activeAnimals.where((a) => a.species == species && a.sex == 'Dişi').map((a) => a.groupName),
      ...milk.where((m) => m.species == species && m.animalId == null).map((m) => m.groupName),
    };
    return set.where((g) => g.isNotEmpty).toList()..sort();
  }

  double litersOn(String species, String isoDay) =>
      milk.where((m) => m.species == species && m.date == isoDay).fold(0.0, (t, m) => t + m.liters);

  double litersBetween(String species, DateTime from, DateTime to) {
    final a = toIso(from);
    final b = toIso(to);
    return milk
        .where((m) => m.species == species && m.date.compareTo(a) >= 0 && m.date.compareTo(b) <= 0)
        .fold(0.0, (t, m) => t + m.liters);
  }

  List<MilkRecord> milkOf(int animalId) => milk.where((m) => m.animalId == animalId).toList();

  /// Son [days] günde kaydı olan günlerin ortalaması (hayvan bazında kayıtlardan).
  double? animalDailyMilk(Animal a, {int days = 30}) {
    final from = toIso(today().subtract(Duration(days: days - 1)));
    final recs = milk.where((m) => m.animalId == a.id && m.date.compareTo(from) >= 0).toList();
    if (recs.isEmpty) return null;
    final dayCount = recs.map((m) => m.date).toSet().length;
    return recs.fold(0.0, (t, m) => t + m.liters) / dayCount;
  }

  bool hasMilk(Animal a) => milk.any((m) => m.animalId == a.id);

  Future<void> addMilk(List<MilkRecord> records) async {
    for (final r in records) {
      if (r.liters > 0) await _db.insert('milk_records', r.toMap());
    }
    await _reload();
    _saved();
  }

  Future<void> deleteMilk(MilkRecord r) async {
    await _db.delete('milk_records', r.id!);
    await _reload();
  }

  /// Süt veren hayvanların [days] günlük yem gideri (kendi gruplarının rasyonuna göre).
  /// "Tüm ahır" toplu kaydı varsa o türün bütün dişileri sayılır.
  double milkFeedCost(String species, int days) {
    final groupsWithMilk = <String>{
      ...milk.where((m) => m.species == species && m.animalId == null).map((m) => m.groupName),
      ...milk.where((m) => m.species == species && m.animalId != null).map((m) => animalById(m.animalId)?.groupName ?? ''),
    }..remove('');
    final females = activeAnimals.where((a) => a.species == species && a.sex == 'Dişi');
    final included = groupsWithMilk.contains('Tüm ahır') ? females : females.where((a) => groupsWithMilk.contains(a.groupName));
    final to = today().add(const Duration(days: 1));
    final from = to.subtract(Duration(days: days));
    return included.fold(0.0, (t, a) => t + feedCostOf(a, from: from, to: to).total);
  }

  /// [from]–[to] arası (iki gün dahil) süt geliri; her gün o günkü süt fiyatıyla.
  double milkRevenueBetween(String species, DateTime from, DateTime to) {
    final a = toIso(from), b = toIso(to);
    var sum = 0.0;
    for (final m in milk) {
      if (m.species == species && m.date.compareTo(a) >= 0 && m.date.compareTo(b) <= 0) {
        sum += m.liters * milkPriceAt(species, m.date);
      }
    }
    return sum;
  }

  // ---------------------------------------------------------------- Uyarılar
  /// Uyarılar: (metin, yemle mi ilgili)
  List<(String, bool)> get alerts {
    final out = <(String, bool)>[];
    final soon = toIso(today().add(const Duration(days: 3)));
    final dueVaccines = pendingVaccines.where((h) => h.date.compareTo(soon) <= 0).length;
    if (dueVaccines > 0) out.add((tf('{n} hayvanın aşı zamanı yaklaşıyor', {'n': dueVaccines}), false));
    for (final f in feeds) {
      final d = daysLeft(f);
      if (d != null && d < 15) out.add((tf('{name} stoğu {n} gün sonra bitiyor', {'name': f.name, 'n': d}), true));
    }
    if (activeWithdrawals.isNotEmpty) out.add((tf('{n} hayvan ilaç arınma süresinde', {'n': activeWithdrawals.length}), false));
    for (final (k, n) in reproAlerts()) {
      out.add((tf(k, {'n': n}), false));
    }
    if (usesFeedLogs) {
      final unfed = unfedGroupsToday.length;
      if (unfed > 0) out.add((tf('Bugün {n} grubun yemleme kaydı girilmedi', {'n': unfed}), true));
    }
    return out;
  }

  // ---------------------------------------------------------------- Örnek veri
  Future<void> _seedDemo() async {
    final now = today();
    // Örnek tutarlar Türkiye fiyatlarıyla yazıldı; başka bölgede karkas fiyatı oranında ölçeklenir.
    final k = regionPriceFactor;
    double m(num v) {
      final x = v * k;
      return x >= 100 ? (x / 10).round() * 10.0 : (x * 100).round() / 100;
    }
    String ago(int d) => toIso(now.subtract(Duration(days: d)));
    String ahead(int d) => toIso(now.add(Duration(days: d)));

    final feedIds = <String, int>{};
    for (final f in [
      Feed(name: t('Arpa'), stockKg: 2000, pricePerKg: m(11), icon: 'arpa'),
      Feed(name: t('Mısır silajı'), stockKg: 8000, pricePerKg: m(3), icon: 'silaj'),
      Feed(name: t('Yonca'), stockKg: 3000, pricePerKg: m(9), icon: 'yonca'),
      Feed(name: t('Saman'), stockKg: 4000, pricePerKg: m(4), icon: 'saman'),
    ]) {
      feedIds[f.name] = await _db.insert('feeds', f.toMap());
    }

    Future<int> animal(Animal a, List<double> kgs, List<int> daysAgo) async {
      final id = await _db.insert('animals', a.toMap());
      for (var i = 0; i < kgs.length; i++) {
        await _db.insert('weighings', Weighing(animalId: id, date: ago(daysAgo[i]), kg: kgs[i]).toMap());
      }
      return id;
    }

    const steps = [116, 86, 56, 26, 0];
    final besi = t('Besi Grubu A');
    final a452 = await animal(
      Animal(tag: 'TR-34-0452', species: Species.sigir, breed: 'Simental', sex: 'Erkek', entryDate: ago(116), birthDate: ago(425), purpose: Purpose.besi, entryWeight: 320, buyPrice: m(90000), groupName: besi, notes: t('Pazardan alındı. İlk hafta iştahsızdı, sonra düzeldi.')),
      [320, 361, 405, 448, 485], steps);
    final a453 = await animal(
      Animal(tag: 'TR-34-0453', species: Species.sigir, breed: 'Simental', sex: 'Erkek', entryDate: ago(116), birthDate: ago(410), purpose: Purpose.besi, entryWeight: 310, buyPrice: m(86000), groupName: besi),
      [310, 348, 386, 425, 462], steps);
    await animal(
      Animal(tag: 'TR-34-0455', species: Species.sigir, breed: 'Montofon', sex: 'Erkek', entryDate: ago(116), entryWeight: 295, buyPrice: m(80000), groupName: besi),
      [295, 325, 352, 384, 409], steps);
    await animal(
      Animal(tag: 'TR-34-0458', species: Species.sigir, breed: 'Yerli kara', sex: 'Erkek', entryDate: ago(116), entryWeight: 240, buyPrice: m(62000), groupName: besi),
      [240, 262, 281, 303, 320], steps);
    final a461 = await animal(
      Animal(tag: 'TR-34-0461', species: Species.sigir, breed: 'Holstein', sex: 'Dişi', entryDate: ago(400), birthDate: ago(1650), purpose: Purpose.sut, entryWeight: 590, buyPrice: m(110000), groupName: t('Sağmal'), parity: 3, calvingDate: ago(95), pregnant: true, inseminationDate: ago(30), milkFat: 3.7, milkProtein: 3.2),
      [590, 600, 610], [116, 56, 0]);
    final a1120 = await animal(
      Animal(tag: 'TR-05-1120', species: Species.koyun, breed: 'Karayaka', sex: 'Dişi', entryDate: ago(300), birthDate: ago(1100), purpose: Purpose.sut, entryWeight: 52, buyPrice: m(7000), groupName: t('Koyunlar'), parity: 3, calvingDate: ago(70)),
      [52, 54, 55, 57, 58], steps);
    final a1121 = await animal(
      Animal(tag: 'TR-05-1121', species: Species.koyun, breed: 'Karayaka', sex: 'Erkek', entryDate: ago(116), birthDate: ago(150), purpose: Purpose.besi, entryWeight: 18, buyPrice: m(4000), groupName: t('Koyunlar')),
      [18, 21.5, 24.6, 28, 31], steps);
    await animal(
      Animal(tag: 'TR-05-1124', species: Species.koyun, breed: 'Karayaka', sex: 'Erkek', entryDate: ago(116), entryWeight: 17, buyPrice: m(3800), groupName: t('Koyunlar')),
      [17, 19.8, 22.9, 25.5, 28], steps);
    await animal(
      Animal(tag: 'TR-05-2004', species: Species.keci, breed: 'Saanen', sex: 'Dişi', entryDate: ago(200), birthDate: ago(900), purpose: Purpose.sut, entryWeight: 48, buyPrice: m(6500), groupName: t('Keçiler'), parity: 2, calvingDate: ago(120), pregnant: false),
      [48, 50, 52], [116, 56, 0]);
    await animal(
      Animal(tag: 'TR-34-0440', species: Species.sigir, breed: 'Simental', sex: 'Erkek', entryDate: ago(240), entryWeight: 330, buyPrice: m(88000), groupName: besi,
          status: AnimalStatus.kesildi, exitDate: ago(33), carcassKg: 286, carcassPrice: m(580), slaughterFee: m(2500)),
      [330, 420, 512], [240, 120, 34]);

    final rationPlan = <String, Map<String, double>>{
      besi: {'Arpa': 3.5, 'Mısır silajı': 12, 'Yonca': 2.5, 'Saman': 2},
      t('Sağmal'): {'Arpa': 5, 'Mısır silajı': 18, 'Yonca': 4, 'Saman': 2},
      t('Koyunlar'): {'Arpa': 0.5, 'Yonca': 0.8, 'Saman': 0.6},
      t('Keçiler'): {'Arpa': 0.4, 'Yonca': 0.9, 'Saman': 0.5},
    };
    for (final g in rationPlan.entries) {
      for (final item in g.value.entries) {
        await _db.insert('ration_items', RationItem(groupName: g.key, feedId: feedIds[t(item.key)]!, kgPerHead: item.value).toMap());
      }
    }

    for (final h in [
      HealthRecord(animalId: a452, type: HealthType.asi, name: t('Şap aşısı'), date: ahead(1)),
      HealthRecord(animalId: a453, type: HealthType.asi, name: t('Şap aşısı'), date: ahead(1)),
      HealthRecord(animalId: a1120, type: HealthType.asi, name: t('Çiçek aşısı'), date: ahead(3)),
      HealthRecord(animalId: a452, type: HealthType.asi, name: t('İç-dış parazit'), date: ago(108), done: true, cost: m(400)),
      HealthRecord(animalId: a461, type: HealthType.tedavi, name: t('Mastitis (sol ön çeyrek)'), treatment: t('Veterinerin uyguladığı tedavi'), date: ago(3), ongoing: true, withdrawalEnd: ahead(4), withdrawalType: 'Süt', cost: m(850)),
      HealthRecord(animalId: a1121, type: HealthType.tedavi, name: t('Topallık'), treatment: t('Tırnak bakımı ve ağrı kesici'), date: ago(5), withdrawalEnd: ahead(2), withdrawalType: 'Et', cost: m(300)),
    ]) {
      await _db.insert('health_records', h.toMap());
    }

    for (final e in [
      Expense(animalId: a452, category: 'Veteriner', amount: m(850), date: ago(100)),
      Expense(animalId: a452, category: 'Nakliye', amount: m(1500), date: ago(116)),
      Expense(animalId: a452, category: 'İşçilik', amount: m(3000), date: ago(30)),
    ]) {
      await _db.insert('expenses', e.toMap());
    }

    // Örnek süt kayıtları: inek hayvan bazında (sabah/akşam), keçiler toplu.
    final rnd = math.Random(7);
    for (var i = 29; i >= 0; i--) {
      final day = ago(i);
      final base = 27 - i * 0.05;
      await _db.insert('milk_records',
          MilkRecord(date: day, animalId: a461, groupName: t('Sağmal'), species: Species.sigir, session: 'Sabah', liters: (base * 0.55 + rnd.nextDouble()).roundToDouble()).toMap());
      await _db.insert('milk_records',
          MilkRecord(date: day, animalId: a461, groupName: t('Sağmal'), species: Species.sigir, session: 'Akşam', liters: (base * 0.45 + rnd.nextDouble()).roundToDouble()).toMap());
      if (i < 20) {
        await _db.insert('milk_records',
            MilkRecord(date: day, groupName: t('Keçiler'), species: Species.keci, session: 'Günlük', liters: ((2.4 + rnd.nextDouble() * 0.8) * 10).round() / 10).toMap());
      }
    }

    final d = toIso(now);
    for (final task in [
      TaskItem(title: t('Sabah yemlemesi'), whenLabel: 'Sabah', time: '07:00', date: d, repeat: true, doneDate: d),
      TaskItem(title: t('Sağım'), whenLabel: 'Sabah', time: '07:00', date: d, repeat: true),
      TaskItem(title: tf('Tartım günü: {tag}', {'tag': 'TR-34-0452'}), whenLabel: 'Öğle', time: '12:30', date: d),
      TaskItem(title: t('Yonca siparişi ver'), whenLabel: 'Bugün', date: d),
      TaskItem(title: t('Akşam yemlemesi'), whenLabel: 'Akşam', time: '18:00', date: d, repeat: true),
    ]) {
      await _db.insert('tasks', task.toMap());
    }
  }
}

/// Mağazayı widget ağacına verir; değişiklikte ekranlar yeniden çizilir.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);

  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StoreScope>();
    assert(scope != null, 'StoreScope bulunamadı');
    return scope!.notifier!;
  }

  /// Yeniden çizime abone olmadan erişim (buton olaylarında).
  static AppStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<StoreScope>();
    return scope!.notifier!;
  }
}

class ProfitSummary {
  final double sales, milk, purchases, feed, feedEstimated, slaughterFees, vet, other, gainKg, gainValue;
  final int sold, bought;
  const ProfitSummary({
    required this.sales,
    required this.milk,
    required this.purchases,
    required this.feed,
    this.feedEstimated = 0,
    required this.slaughterFees,
    required this.vet,
    required this.other,
    required this.sold,
    required this.bought,
    required this.gainKg,
    required this.gainValue,
  });
  double get income => sales + milk;
  double get expense => purchases + feed + slaughterFees + vet + other;
  double get net => income - expense;
}

/// Yem maliyeti: yemleme kayıtlarından gelen gerçek kısım + kaydı olmayan günlerin rasyon tahmini.
class FeedCost {
  final double actual, estimated;
  final int actualDays, estimatedDays;
  const FeedCost({this.actual = 0, this.estimated = 0, this.actualDays = 0, this.estimatedDays = 0});
  double get total => actual + estimated;
  bool get hasEstimate => estimatedDays > 0 && estimated > 0;
  bool get allEstimated => actualDays == 0;
}
