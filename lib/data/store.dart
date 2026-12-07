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
  Map<String, String> settings = {};

  Future<void> init() async {
    await _db.open();
    await _reload();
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
    await _reload();
  }

  // ---------------------------------------------------------------- Ayarlar
  bool get onboarded => settings['onboarded'] == '1';
  String get farmerName => settings['farmerName'] ?? '';
  String get farmType => settings['farmType'] ?? FarmType.besi;
  /// Ayarlarda saklanan sayı (her zaman noktalı ondalıkla saklanır).
  double? settingNum(String key) => double.tryParse(settings[key] ?? '');

  String get regionCode => Region.current.code;

  double get defaultCarcassPrice => settingNum('carcassPrice') ?? Region.carcass ?? 0;
  bool get notificationsOn => settings['notifications'] != '0';

  static const defaultTimes = {'Sabah': '07:00', 'Öğle': '12:30', 'Akşam': '18:00'};
  String slotTime(String slot) => settings['time_$slot'] ?? defaultTimes[slot] ?? '';

  /// Süt alım fiyatı (₺/litre). İnek için Ulusal Süt Konseyi tavsiye fiyatı (1 Mayıs 2026: 24,30 TL,
  /// %3,6 yağ / %3,2 protein) varsayılan alınır; diğer türlerde kullanıcı kendi fiyatını girer.
  double milkPrice(String species) =>
      settingNum('milkPrice_$species') ?? (species == Species.sigir ? (Region.milk ?? 0) : 0);

  Future<void> setSetting(String key, String value) async {
    if (key == 'region' && value != settings['region']) {
      Region.set(value);
      // Bölge değişince elle girilmiş fiyatlar eski para birimindedir: o bölgenin güncel varsayılanına dön.
      for (final k in settings.keys.where((k) => k == 'carcassPrice' || k.startsWith('milkPrice_')).toList()) {
        await _db.setSetting(k, '');
        settings.remove(k);
      }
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
  }

  Future<void> deleteRepro(ReproEvent e) async {
    await _db.delete('repro_events', e.id!);
    await _reload();
    await _syncRepro(e.animalId);
  }

  /// Hayvan kartındaki gebelik, tohumlama, son doğum ve doğum sayısını üreme kayıtlarından yeniden hesaplar.
  /// Üreme kaydı olmayan hayvanda elle girilmiş bilgilere dokunmaz.
  Future<void> _syncRepro(int animalId) async {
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
    final ins = after.where((e) => e.type == ReproType.insemination).toList();
    final checks = after.where((e) => e.type == ReproType.check).toList();
    if (lastEnd.type.isNotEmpty && ins.isEmpty) {
      a.pregnant = false;
      a.inseminationDate = null;
    }
    if (ins.isNotEmpty) {
      a.inseminationDate = ins.last.date;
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
    await _reload();
  }

  Future<void> updateAnimal(Animal a) async {
    await _db.update('animals', a.toMap());
    await _reload();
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

  Future<void> setRation(String g, int feedId, double kgPerHead) async {
    RationItem? existing;
    for (final r in rations) {
      if (r.groupName == g && r.feedId == feedId) existing = r;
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
  }

  /// Bir yemin tüm gruplardaki günlük toplam kullanımı (kg).
  double dailyUseKg(int feedId) {
    var total = 0.0;
    for (final r in rations.where((r) => r.feedId == feedId)) {
      total += r.kgPerHead * animalsInGroup(r.groupName).length;
    }
    return total;
  }

  /// Stok kaç gün yeter? Kullanım yoksa null.
  int? daysLeft(Feed f) {
    final use = dailyUseKg(f.id!);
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

  /// Rasyona göre bu hayvanın çiftlikteki süresince yediği yemin tahmini tutarı.
  double estimatedFeedCost(Animal a) {
    final end = a.isActive || a.exitDate == null ? today() : fromIso(a.exitDate!);
    final days = math.max(0, daysBetween(fromIso(a.entryDate), end));
    return rationCostPerHead(a.groupName) * days;
  }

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
    if (existing != null) {
      existing
        ..stockKg += kg
        ..pricePerKg = price > 0 ? price : existing.pricePerKg;
      await _db.update('feeds', existing.toMap());
    } else {
      await _db.insert('feeds', Feed(name: name, stockKg: kg, pricePerKg: price, icon: icon).toMap());
    }
    await _reload();
  }

  Future<void> updateFeed(Feed f) async {
    await _db.update('feeds', f.toMap());
    await _reload();
  }

  List<FeedLog> groupLogsOn(String g, String date) =>
      feedLogs.where((l) => l.groupName == g && l.date == date && l.animalId == null).toList();

  bool fedToday(String g) => groupLogsOn(g, toIso(today())).isNotEmpty;

  /// Gruba bugün verilen yemi kaydeder ve stoktan düşer. kgByFeed: feedId -> verilen toplam kg.
  Future<void> feedGroup(String g, Map<int, double> kgByFeed, {required Map<int, double> planned}) async {
    final date = toIso(today());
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
          cost: give * f.pricePerKg,
          planned: (entry.value - plan).abs() < 0.05,
        ).toMap(),
      );
      f.stockKg -= give;
      await _db.update('feeds', f.toMap());
    }
    await _reload();
  }

  Future<void> undoGroupFeeding(String g) async {
    for (final l in groupLogsOn(g, toIso(today()))) {
      final f = feedById(l.feedId);
      if (f != null) {
        f.stockKg += l.kg;
        await _db.update('feeds', f.toMap());
      }
      await _db.delete('feed_logs', l.id!);
    }
    await _reload();
  }

  /// Tek hayvana verilen yem (ör. sesli kayıt).
  Future<void> feedSingle(Animal a, Feed f, double kg) async {
    final give = math.min(kg, f.stockKg);
    await _db.insert(
      'feed_logs',
      FeedLog(
        date: toIso(today()),
        groupName: a.groupName,
        animalId: a.id,
        feedId: f.id!,
        kg: give,
        cost: give * f.pricePerKg,
        planned: false,
      ).toMap(),
    );
    f.stockKg -= give;
    await _db.update('feeds', f.toMap());
    await _reload();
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
  }

  Future<void> updateHealth(HealthRecord h) async {
    await _db.update('health_records', h.toMap());
    await _reload();
  }

  // ---------------------------------------------------------------- Giderler ve kârlılık
  List<Expense> expensesOf(int animalId) => expenses.where((e) => e.animalId == animalId).toList();

  Future<void> addExpense(Expense e) async {
    await _db.insert('expenses', e.toMap());
    await _reload();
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
    var sales = 0.0, purchases = 0.0, feed = 0.0, slaughterFees = 0.0, vet = 0.0, other = 0.0, milkIncome = 0.0;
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
      // Yem: dönem içinde çiftlikte kaldığı gün × grup rasyonu
      final start = fromIso(a.entryDate).isAfter(from) ? fromIso(a.entryDate) : from;
      final endAnimal = a.isActive || a.exitDate == null ? today() : fromIso(a.exitDate!);
      final end = endAnimal.isBefore(to) ? endAnimal : to;
      final days = daysBetween(start, end);
      if (days > 0) feed += rationCostPerHead(a.groupName) * days;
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
      milkIncome += m.liters * milkPrice(m.species);
    }
    return ProfitSummary(
      sales: sales,
      milk: milkIncome,
      purchases: purchases,
      feed: feed,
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

  Future<void> rescheduleNotifications() =>
      Notifier.rescheduleAll(tasks, enabled: notificationsOn, todayIso: toIso(today()));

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
    final perDay = included.fold(0.0, (t, a) => t + rationCostPerHead(a.groupName));
    return perDay * days;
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
  final double sales, milk, purchases, feed, slaughterFees, vet, other, gainKg, gainValue;
  final int sold, bought;
  const ProfitSummary({
    required this.sales,
    required this.milk,
    required this.purchases,
    required this.feed,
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
