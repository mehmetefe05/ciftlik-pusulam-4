import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Ortak çiftlikte "sadece görüntüleme" yetkisi olan kişi kayıt değiştirmeye çalıştı.
class ReadOnlyException implements Exception {
  const ReadOnlyException();
  @override
  String toString() => 'Sadece görüntüleme yetkiniz var.';
}

/// Rastgele benzersiz kimlik (eşitlemede satırları cihazlar arasında eşleştirmek için).
String newUid() {
  final r = math.Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

/// Telefondaki yerel veritabanı. İnternet gerekmez; tüm kayıtlar cihazda tutulur.
class AppDatabase {
  static const _name = 'ciftlik_pusulam.db';
  static const _version = 7;

  Database? _db;

  Database get db {
    final d = _db;
    if (d == null) throw StateError('Veritabanı açılmadı');
    return d;
  }

  Future<void> open() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, _name),
      version: _version,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        final batch = db.batch();
        batch.execute('''
          CREATE TABLE animals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tag TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL DEFAULT '',
            species TEXT NOT NULL,
            breed TEXT NOT NULL DEFAULT '',
            sex TEXT NOT NULL DEFAULT 'Erkek',
            birth_date TEXT,
            entry_date TEXT NOT NULL,
            entry_weight REAL,
            buy_price REAL,
            group_name TEXT NOT NULL DEFAULT 'Grupsuz',
            mother_tag TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'aktif',
            exit_date TEXT,
            carcass_kg REAL,
            carcass_price REAL,
            slaughter_fee REAL,
            sale_price REAL,
            exit_reason TEXT NOT NULL DEFAULT '',
            purpose TEXT NOT NULL DEFAULT '',
            target_weight REAL,
            parity INTEGER,
            calving_date TEXT,
            pregnant INTEGER,
            insemination_date TEXT,
            milk_fat REAL,
            milk_protein REAL
          )''');
        batch.execute('''
          CREATE TABLE weighings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            animal_id INTEGER NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
            date TEXT NOT NULL,
            kg REAL NOT NULL,
            note TEXT NOT NULL DEFAULT ''
          )''');
        batch.execute('''
          CREATE TABLE feeds (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            stock_kg REAL NOT NULL DEFAULT 0,
            price_per_kg REAL NOT NULL DEFAULT 0,
            icon TEXT NOT NULL DEFAULT 'cuval',
            dm REAL,
            cp REAL,
            me REAL,
            ndf REAL
          )''');
        batch.execute('''
          CREATE TABLE ration_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            group_name TEXT NOT NULL,
            feed_id INTEGER NOT NULL REFERENCES feeds(id) ON DELETE CASCADE,
            kg_per_head REAL NOT NULL,
            UNIQUE(group_name, feed_id)
          )''');
        batch.execute('''
          CREATE TABLE feed_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            group_name TEXT NOT NULL DEFAULT '',
            animal_id INTEGER,
            feed_id INTEGER NOT NULL REFERENCES feeds(id) ON DELETE CASCADE,
            kg REAL NOT NULL,
            cost REAL NOT NULL DEFAULT 0,
            planned INTEGER NOT NULL DEFAULT 1
          )''');
        batch.execute('''
          CREATE TABLE health_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            animal_id INTEGER NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
            type TEXT NOT NULL,
            name TEXT NOT NULL DEFAULT '',
            date TEXT NOT NULL,
            done INTEGER NOT NULL DEFAULT 0,
            ongoing INTEGER NOT NULL DEFAULT 0,
            treatment TEXT NOT NULL DEFAULT '',
            withdrawal_end TEXT,
            withdrawal_type TEXT NOT NULL DEFAULT '',
            cost REAL NOT NULL DEFAULT 0
          )''');
        batch.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            animal_id INTEGER NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
            category TEXT NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL
          )''');
        batch.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            when_label TEXT NOT NULL DEFAULT 'Bugün',
            date TEXT NOT NULL,
            done INTEGER NOT NULL DEFAULT 0,
            time TEXT NOT NULL DEFAULT '',
            repeat INTEGER NOT NULL DEFAULT 0,
            done_date TEXT
          )''');
        batch.execute(_milkTable);
        batch.execute(_reproTable);
        batch.execute(_priceTable);
        batch.execute(_rationHistTable);
        batch.execute(_moveTable);
        batch.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )''');
        await batch.commit(noResult: true);
        await _addSyncColumns(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute("ALTER TABLE animals ADD COLUMN purpose TEXT NOT NULL DEFAULT ''");
          await db.execute("ALTER TABLE tasks ADD COLUMN time TEXT NOT NULL DEFAULT ''");
          await db.execute('ALTER TABLE tasks ADD COLUMN repeat INTEGER NOT NULL DEFAULT 0');
          await db.execute('ALTER TABLE tasks ADD COLUMN done_date TEXT');
          await db.execute(_milkTable);
        }
        if (oldVersion < 3) {
          for (final c in [
            'target_weight REAL',
            'parity INTEGER',
            'calving_date TEXT',
            'pregnant INTEGER',
            'insemination_date TEXT',
            'milk_fat REAL',
            'milk_protein REAL',
          ]) {
            await db.execute('ALTER TABLE animals ADD COLUMN $c');
          }
          for (final c in ['dm REAL', 'cp REAL', 'me REAL', 'ndf REAL']) {
            await db.execute('ALTER TABLE feeds ADD COLUMN $c');
          }
        }
        if (oldVersion < 4) {
          await db.execute(_reproTable);
        }
        if (oldVersion < 5) {
          await db.execute(_priceTable);
          await db.execute(_rationHistTable);
          await db.execute(_moveTable);
          // Geçmiş için bugünkü rasyon ve fiyatlar "baştan beri geçerli" kabul edilir.
          await db.execute(
              "INSERT INTO ration_history (date, group_name, feed_id, kg_per_head) SELECT '0000-01-01', group_name, feed_id, kg_per_head FROM ration_items");
          await db.execute(
              "INSERT INTO price_history (kind, ref, date, value) SELECT 'feed', CAST(id AS TEXT), '0000-01-01', price_per_kg FROM feeds");
          await db.execute(
              "INSERT INTO price_history (kind, ref, date, value) SELECT 'milk', substr(key, 11), '0000-01-01', CAST(value AS REAL) FROM settings WHERE key LIKE 'milkPrice\\_%' ESCAPE '\\' AND value <> ''");
        }
        if (oldVersion < 6) {
          await _addSyncColumns(db);
        }
        if (oldVersion < 7) {
          await db.execute("ALTER TABLE animals ADD COLUMN name TEXT NOT NULL DEFAULT ''");
        }
      },
    );
    await _fillUids();
  }

  // ---------------------------------------------------------------- Ortak çiftlik eşitlemesi
  /// Cihazlar arasında eşitlenen tablolar (önce bağımsızlar).
  static const syncTables = [
    'animals',
    'feeds',
    'weighings',
    'ration_items',
    'feed_logs',
    'health_records',
    'expenses',
    'tasks',
    'milk_records',
    'repro_events',
    'price_history',
    'ration_history',
    'group_moves',
  ];

  /// Eşitlenmeyen (bu telefona ait) ayarlar.
  static bool isLocalSetting(String key) =>
      const {
        'onboarded', 'notifications', 'online_at', 'online_try', 'fx_json', 'prices_json', 'premium', 'premiumProduct',
        'testPremium', 'testFree', 'lastBackup', 'backupSnooze', 'bigText', 'feedReminder', 'deviceId', 'region',
      }.contains(key) ||
      key.startsWith('time_') ||
      key.startsWith('unlock_') ||
      key.startsWith('sync_') ||
      key.startsWith('farm_') ||
      key.startsWith('join_') ||
      // Yerel kimlik (id) içeren ya da cihaza özgü anahtarlar eşitlenmez
      key.startsWith('carcassEst_') ||
      key.startsWith('feedPriceAt_') ||
      key.startsWith('terms_') ||
      key.startsWith('tour_');

  static Future<void> _addSyncColumns(Database db) async {
    for (final t in syncTables) {
      final cols = (await db.rawQuery('PRAGMA table_info($t)')).map((c) => c['name']).toSet();
      if (!cols.contains('uid')) await db.execute('ALTER TABLE $t ADD COLUMN uid TEXT');
      await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS ix_${t}_uid ON $t(uid)');
    }
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tbl TEXT NOT NULL,
        uid TEXT NOT NULL,
        op TEXT NOT NULL
      )''');
  }

  /// Kimliği olmayan satırlara kimlik verir (eski kayıtlar, yedekten gelenler).
  Future<void> _fillUids() async {
    for (final t in syncTables) {
      final rows = await db.rawQuery('SELECT id FROM $t WHERE uid IS NULL');
      if (rows.isEmpty) continue;
      final b = db.batch();
      for (final r in rows) {
        b.update(t, {'uid': newUid()}, where: 'id = ?', whereArgs: [r['id']]);
      }
      await b.commit(noResult: true);
    }
  }

  /// Ortak çiftliğe bağlıyken değişiklikler kuyruğa yazılır.
  bool syncEnabled = false;

  /// Sunucudan gelen değişiklik uygulanırken kuyruğa yazılmaz.
  bool applyingRemote = false;

  /// Sadece görüntüleme yetkisi: kayıt değiştirilemez.
  bool readOnly = false;

  /// Yerel değişiklik olduğunda (eşitlemeyi tetiklemek için).
  void Function()? onLocalChange;

  bool _synced(String table) => syncTables.contains(table);

  void _guard(String table) {
    if (readOnly && !applyingRemote && _synced(table)) throw const ReadOnlyException();
  }

  Future<void> _enqueue(String table, String uid, String op) async {
    if (!syncEnabled || applyingRemote) return;
    await db.insert('sync_queue', {'tbl': table, 'uid': uid, 'op': op});
    onLocalChange?.call();
  }

  /// Kuyruktaki bekleyen değişiklikler.
  Future<List<Map<String, Object?>>> pendingQueue({int limit = 400}) => db.query('sync_queue', orderBy: 'id', limit: limit);

  Future<int> pendingCount() async => Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM sync_queue')) ?? 0;

  Future<void> clearQueueUpTo(int id) => db.delete('sync_queue', where: 'id <= ?', whereArgs: [id]);

  /// Bütün kayıtları kuyruğa ekler (çiftlik ilk paylaşıldığında hepsi yüklensin).
  Future<void> enqueueAll() async {
    final b = db.batch();
    for (final t in syncTables) {
      for (final r in await db.query(t, columns: ['uid'])) {
        b.insert('sync_queue', {'tbl': t, 'uid': r['uid'], 'op': 'up'});
      }
    }
    for (final r in await db.query('settings')) {
      final k = r['key'] as String;
      if (!isLocalSetting(k)) b.insert('sync_queue', {'tbl': 'settings', 'uid': k, 'op': 'up'});
    }
    await b.commit(noResult: true);
  }

  Future<void> clearQueue() => db.delete('sync_queue');

  /// Ortak çiftliğe katılırken: bu telefondaki çiftlik kayıtlarını siler (telefona ait ayarlar kalır).
  Future<void> wipeShared() async {
    final b = db.batch();
    for (final t in syncTables.reversed) {
      b.delete(t);
    }
    b.delete('sync_queue');
    await b.commit(noResult: true);
    for (final r in await db.query('settings')) {
      final k = r['key'] as String;
      if (!isLocalSetting(k)) await db.delete('settings', where: 'key = ?', whereArgs: [k]);
    }
  }

  static const _milkTable = '''
    CREATE TABLE IF NOT EXISTS milk_records (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      date TEXT NOT NULL,
      animal_id INTEGER REFERENCES animals(id) ON DELETE CASCADE,
      group_name TEXT NOT NULL DEFAULT '',
      species TEXT NOT NULL DEFAULT 'sigir',
      session TEXT NOT NULL DEFAULT 'Günlük',
      liters REAL NOT NULL
    )''';

  /// Üreme olayları: kızgınlık, tohumlama, gebelik kontrolü, doğum, düşük, kuruya çıkarma.
  static const _reproTable = '''
    CREATE TABLE IF NOT EXISTS repro_events (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      animal_id INTEGER NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      type TEXT NOT NULL,
      result TEXT NOT NULL DEFAULT '',
      sire TEXT NOT NULL DEFAULT '',
      technician TEXT NOT NULL DEFAULT '',
      offspring INTEGER NOT NULL DEFAULT 0,
      note TEXT NOT NULL DEFAULT ''
    )''';

  /// Tarihli fiyatlar (yem, süt).
  static const _priceTable = '''
    CREATE TABLE IF NOT EXISTS price_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      kind TEXT NOT NULL,
      ref TEXT NOT NULL DEFAULT '',
      date TEXT NOT NULL,
      value REAL NOT NULL
    )''';

  /// Rasyon değişiklikleri (grup, yem, tarih, hayvan başı kg).
  static const _rationHistTable = '''
    CREATE TABLE IF NOT EXISTS ration_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      date TEXT NOT NULL,
      group_name TEXT NOT NULL,
      feed_id INTEGER NOT NULL REFERENCES feeds(id) ON DELETE CASCADE,
      kg_per_head REAL NOT NULL
    )''';

  /// Grup geçişleri.
  static const _moveTable = '''
    CREATE TABLE IF NOT EXISTS group_moves (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      animal_id INTEGER NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      from_group TEXT NOT NULL DEFAULT '',
      to_group TEXT NOT NULL DEFAULT ''
    )''';

  /// Yedekte tablolar bu sırayla yazılır ve geri yüklenir (önce bağımsız tablolar).
  static const backupTables = [
    'settings',
    'animals',
    'feeds',
    'weighings',
    'ration_items',
    'feed_logs',
    'health_records',
    'expenses',
    'tasks',
    'milk_records',
    'repro_events',
    'price_history',
    'ration_history',
    'group_moves',
  ];

  int get schemaVersion => _version;

  /// Bütün tabloların ham satırları (kimlikler dahil).
  Future<Map<String, List<Map<String, Object?>>>> exportAll() async {
    return {for (final t in backupTables) t: await db.query(t)};
  }

  /// Mevcut verinin yerine yedeği yazar. Hepsi tek işlemde: hata olursa hiçbir şey değişmez.
  /// Bu kuruluma ait, yedekten geri yüklenmeyen ayarlar (eşitleme kimliği ve ortak çiftlik bağlantısı).
  static bool _deviceBound(String k) =>
      k == 'deviceId' || k.startsWith('farm_') || k.startsWith('sync_') || k.startsWith('join_') || k.startsWith('terms_');

  Future<void> importAll(Map<String, dynamic> tables) async {
    final keep = (await db.query('settings')).where((r) => _deviceBound(r['key'] as String)).toList();
    await db.transaction((txn) async {
      for (final t in backupTables.reversed) {
        await txn.delete(t);
      }
      for (final t in backupTables) {
        final rows = tables[t];
        if (rows is! List) continue;
        final cols = (await txn.rawQuery('PRAGMA table_info($t)')).map((c) => c['name'] as String).toSet();
        for (final r in rows) {
          if (r is! Map) continue;
          final row = <String, Object?>{
            for (final e in r.entries)
              if (cols.contains(e.key)) e.key as String: e.value,
          };
          if (t == 'settings' && _deviceBound('${row['key']}')) continue;
          await txn.insert(t, row, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      for (final r in keep) {
        await txn.insert('settings', r, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<Map<String, Object?>>> all(String table, {String? orderBy}) =>
      db.query(table, orderBy: orderBy);

  Future<int> insert(String table, Map<String, Object?> values) async {
    _guard(table);
    final v = Map<String, Object?>.from(values)..remove('id');
    if (_synced(table)) v['uid'] ??= newUid();
    final id = await db.insert(table, v);
    if (_synced(table)) await _enqueue(table, v['uid'] as String, 'up');
    return id;
  }

  Future<String?> _uidOf(String table, Object? id) async {
    final r = await db.query(table, columns: ['uid'], where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : r.first['uid'] as String?;
  }

  Future<int> update(String table, Map<String, Object?> values) async {
    _guard(table);
    final id = values['id'];
    final v = Map<String, Object?>.from(values)..remove('id');
    final n = await db.update(table, v, where: 'id = ?', whereArgs: [id]);
    if (_synced(table)) {
      final uid = await _uidOf(table, id);
      if (uid != null) await _enqueue(table, uid, 'up');
    }
    return n;
  }

  Future<int> delete(String table, int id) async {
    _guard(table);
    final uid = _synced(table) ? await _uidOf(table, id) : null;
    final n = await db.delete(table, where: 'id = ?', whereArgs: [id]);
    if (uid != null) await _enqueue(table, uid, 'del');
    return n;
  }

  Future<void> setSetting(String key, String value) async {
    final shared = !isLocalSetting(key);
    if (shared && readOnly && !applyingRemote) throw const ReadOnlyException();
    await db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
    if (shared) await _enqueue('settings', key, 'up');
  }

  Future<void> wipe() async {
    final batch = db.batch();
    for (final t in [
      'price_history',
      'ration_history',
      'group_moves',
      'repro_events',
      'milk_records',
      'feed_logs',
      'ration_items',
      'weighings',
      'health_records',
      'expenses',
      'tasks',
      'animals',
      'feeds',
      'settings',
    ]) {
      batch.delete(t);
    }
    await batch.commit(noResult: true);
  }
}
