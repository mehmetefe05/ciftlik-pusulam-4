// Ortak çiftlik: Firebase ile giriş, çiftliği paylaşma, davet kodu, kişi bazlı yetki ve eşitleme.
//
// Firestore yapısı:
//   farms/{farmId}                      {name, owner, created}
//   farms/{farmId}/members/{uid}        {role: sahip|kayit|izleyici, email, name, code}
//   farms/{farmId}/rows/{tablo__uid}    {t, u, d: {sütunlar}, del, at, dev}
//   invites/{kod}                       {farmId, farmName, role, createdBy, created}
//
// Telefondaki SQLite asıl kayıttır; internet yokken çalışılır. Yerel değişiklikler sync_queue'ya yazılır,
// internet olunca yüklenir. Başkalarının değişiklikleri dinlenir ve telefona işlenir (son yazan kazanır).
import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sqflite/sqflite.dart';

import '../data/database.dart';
import '../data/store.dart';
import 'firebase_options.dart';

class FarmRole {
  static const owner = 'sahip';
  static const editor = 'kayit';
  static const viewer = 'izleyici';
  static const all = [owner, editor, viewer];
}

class FarmMember {
  final String uid, role, email, name;
  const FarmMember(this.uid, this.role, this.email, this.name);
}

class CloudService extends ChangeNotifier {
  CloudService._();
  static final CloudService instance = CloudService._();

  AppStore? _store;
  bool ready = false;
  String? initError;
  User? user;

  bool syncing = false;
  int pending = 0;
  DateTime? lastSync;
  String? error; // Türkçe anahtar
  bool removed = false; // sahip bu kişiyi çiftlikten çıkardı

  StreamSubscription<User?>? _authSub; // ignore: unused_field
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _rowSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _memberSub;
  Timer? _pushTimer;
  bool _pushing = false;
  bool _googleReady = false;

  FirebaseFirestore get _fs => FirebaseFirestore.instance;
  AppDatabase get _db => _store!.database;
  Map<String, String> get _set => _store!.settings;

  String? get farmId => (_set['farm_id'] ?? '').isEmpty ? null : _set['farm_id'];
  String get farmName => _set['farm_name'] ?? '';
  String get role => _set['farm_role'] ?? '';
  bool get inFarm => farmId != null;
  bool get isOwner => role == FarmRole.owner;
  bool get canWrite => role == FarmRole.owner || role == FarmRole.editor;

  String get _deviceId => _set['deviceId'] ?? '';

  /// Firebase'i başlatır. Hata olursa uygulama ortak hesapsız çalışmaya devam eder.
  Future<void> init(AppStore store) async {
    _store = store;
    if (ready) return;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: firebaseOptions);
      if ((_set['deviceId'] ?? '').isEmpty) await store.setSetting('deviceId', newUid());
      _db.onLocalChange = _schedulePush;
      if (inFarm) _applyRole(role);
      _authSub = FirebaseAuth.instance.authStateChanges().listen((u) {
        user = u;
        if (u != null && inFarm) {
          _startSync();
        } else {
          _stopSync();
        }
        notifyListeners();
      });
      ready = true;
    } catch (e) {
      initError = 'Bulut bağlantısı başlatılamadı.';
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- Giriş
  Future<String?> signInGoogle() async {
    try {
      final g = GoogleSignIn.instance;
      if (!_googleReady) {
        await g.initialize(serverClientId: googleWebClientId);
        _googleReady = true;
      }
      final acc = await g.authenticate();
      final idToken = acc.authentication.idToken;
      if (idToken == null) return 'Google ile giriş yapılamadı.';
      await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return 'Giriş iptal edildi.';
      return 'Google ile giriş yapılamadı.';
    } catch (_) {
      return 'Google ile giriş yapılamadı.';
    }
  }

  Future<String?> signInEmail(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    } catch (_) {
      return 'Giriş yapılamadı. İnternet bağlantınızı kontrol edin.';
    }
  }

  Future<String?> registerEmail(String email, String password, String name) async {
    try {
      final c = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: password);
      if (name.trim().isNotEmpty) await c.user?.updateDisplayName(name.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    } catch (_) {
      return 'Hesap oluşturulamadı. İnternet bağlantınızı kontrol edin.';
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    } catch (_) {
      return 'E-posta gönderilemedi.';
    }
  }

  String _authError(String code) => switch (code) {
        'invalid-email' => 'E-posta adresi geçersiz.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'E-posta veya şifre hatalı.',
        'email-already-in-use' => 'Bu e-posta ile zaten hesap var. Giriş yapın.',
        'weak-password' => 'Şifre en az 6 karakter olmalı.',
        'too-many-requests' => 'Çok fazla deneme. Biraz sonra tekrar deneyin.',
        'network-request-failed' => 'İnternet bağlantısı yok.',
        _ => 'İşlem yapılamadı.',
      };

  Future<void> signOut() async {
    _stopSync();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
  }

  String get displayName => user?.displayName ?? user?.email ?? '';

  // ---------------------------------------------------------------- Çiftlik
  /// Bu telefondaki çiftliği paylaşıma açar: kişi sahip olur, bütün kayıtlar yüklenir.
  Future<String?> createFarm(String name) async {
    final u = user;
    if (u == null) return 'Önce giriş yapın.';
    try {
      final ref = _fs.collection('farms').doc();
      await ref.set({'name': name, 'owner': u.uid, 'created': FieldValue.serverTimestamp()}).timeout(const Duration(seconds: 30));
      await ref.collection('members').doc(u.uid).set({
        'role': FarmRole.owner,
        'email': u.email ?? '',
        'name': u.displayName ?? '',
      }).timeout(const Duration(seconds: 30));
      await _setFarm(ref.id, name, FarmRole.owner);
      await _db.clearQueue();
      await _db.enqueueAll();
      _startSync();
      return null;
    } on TimeoutException {
      return 'İnternet bağlantısı yok veya çok yavaş.';
    } catch (_) {
      return 'Çiftlik oluşturulamadı.';
    }
  }

  Future<void> _setFarm(String id, String name, String role) async {
    final s = _store!;
    await s.setSetting('farm_id', id);
    await s.setSetting('farm_name', name);
    await s.setSetting('farm_role', role);
    await s.setSetting('sync_lastAt', '0');
    _applyRole(role);
  }

  void _applyRole(String role) {
    _db.syncEnabled = true;
    _db.readOnly = role == FarmRole.viewer;
  }

  static const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Davet kodu oluşturur (sadece sahip). Kod, kişinin yetkisini taşır.
  Future<(String?, String?)> createInvite(String role) async {
    final u = user, fid = farmId;
    if (u == null || fid == null || !isOwner) return (null, 'Davet kodunu sadece çiftliğin sahibi oluşturabilir.');
    final r = math.Random.secure();
    final code = List.generate(6, (_) => _codeChars[r.nextInt(_codeChars.length)]).join();
    try {
      await _fs.collection('invites').doc(code).set({
        'farmId': fid,
        'farmName': farmName,
        'role': role,
        'createdBy': u.uid,
        'created': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 30));
      return (code, null);
    } on TimeoutException {
      return (null, 'İnternet bağlantısı yok veya çok yavaş.');
    } catch (_) {
      return (null, 'Davet kodu oluşturulamadı.');
    }
  }

  /// Koda bakar: (çiftlik adı, yetki) ya da hata.
  Future<(String?, String?, String?)> checkInvite(String code) async {
    try {
      final d = await _fs.collection('invites').doc(code.trim().toUpperCase()).get().timeout(const Duration(seconds: 30));
      if (!d.exists) return (null, null, 'Davet kodu bulunamadı.');
      final m = d.data()!;
      return (m['farmName'] as String? ?? '', m['role'] as String? ?? FarmRole.viewer, null);
    } on TimeoutException {
      return (null, null, 'İnternet bağlantısı yok veya çok yavaş.');
    } catch (_) {
      return (null, null, 'Davet kodu okunamadı.');
    }
  }

  /// Davet koduyla çiftliğe katılır. Bu telefondaki çiftlik kayıtları silinir, ortak çiftliğin kayıtları iner.
  Future<String?> joinFarm(String code) async {
    final u = user;
    if (u == null) return 'Önce giriş yapın.';
    final c = code.trim().toUpperCase();
    try {
      final inv = await _fs.collection('invites').doc(c).get().timeout(const Duration(seconds: 30));
      if (!inv.exists) return 'Davet kodu bulunamadı.';
      final m = inv.data()!;
      final fid = m['farmId'] as String;
      final role = m['role'] as String? ?? FarmRole.viewer;
      await _fs.collection('farms').doc(fid).collection('members').doc(u.uid).set({
        'role': role,
        'code': c,
        'email': u.email ?? '',
        'name': u.displayName ?? '',
      }).timeout(const Duration(seconds: 30));
      _stopSync();
      await _db.wipeShared();
      await _setFarm(fid, m['farmName'] as String? ?? '', role);
      await _store!.reloadAll();
      _startSync();
      return null;
    } on TimeoutException {
      return 'İnternet bağlantısı yok veya çok yavaş.';
    } catch (_) {
      return 'Çiftliğe katılınamadı. Kod geçersiz olabilir.';
    }
  }

  /// Çiftlikten ayrılır (sahip değilse üyeliği silinir). Telefondaki kayıtlar kalır.
  Future<void> leaveFarm() async {
    final u = user, fid = farmId;
    if (u != null && fid != null && !isOwner) {
      try {
        await _fs.collection('farms').doc(fid).collection('members').doc(u.uid).delete().timeout(const Duration(seconds: 20));
      } catch (_) {}
    }
    await _detach();
  }

  Future<void> _detach() async {
    _stopSync();
    final s = _store!;
    for (final k in ['farm_id', 'farm_name', 'farm_role', 'sync_lastAt']) {
      await s.setSetting(k, '');
    }
    _db.syncEnabled = false;
    _db.readOnly = false;
    await _db.clearQueue();
    notifyListeners();
  }

  Future<List<FarmMember>> members() async {
    final fid = farmId;
    if (fid == null) return [];
    final q = await _fs.collection('farms').doc(fid).collection('members').get();
    return [
      for (final d in q.docs)
        FarmMember(d.id, d.data()['role'] as String? ?? '', d.data()['email'] as String? ?? '', d.data()['name'] as String? ?? ''),
    ]..sort((a, b) => FarmRole.all.indexOf(a.role).compareTo(FarmRole.all.indexOf(b.role)));
  }

  Future<String?> setMemberRole(String uid, String role) async {
    final fid = farmId;
    if (fid == null || !isOwner) return 'Yetkileri sadece çiftliğin sahibi değiştirebilir.';
    try {
      await _fs.collection('farms').doc(fid).collection('members').doc(uid).update({'role': role}).timeout(const Duration(seconds: 20));
      return null;
    } catch (_) {
      return 'Yetki değiştirilemedi.';
    }
  }

  Future<String?> removeMember(String uid) async {
    final fid = farmId;
    if (fid == null || !isOwner) return 'Kişileri sadece çiftliğin sahibi çıkarabilir.';
    try {
      await _fs.collection('farms').doc(fid).collection('members').doc(uid).delete().timeout(const Duration(seconds: 20));
      return null;
    } catch (_) {
      return 'Kişi çıkarılamadı.';
    }
  }

  // ---------------------------------------------------------------- Eşitleme
  CollectionReference<Map<String, dynamic>> get _rows => _fs.collection('farms').doc(farmId).collection('rows');

  void _startSync() {
    final u = user, fid = farmId;
    if (u == null || fid == null) return;
    _stopSync();
    removed = false;
    _applyRole(role);
    // Kendi üyeliğini dinle: sahip yetkiyi değiştirirse ya da çıkarırsa hemen uygula.
    _memberSub = _fs.collection('farms').doc(fid).collection('members').doc(u.uid).snapshots().listen((d) async {
      if (!d.exists) {
        if (!d.metadata.isFromCache) {
          removed = true;
          await _detach();
        }
        return;
      }
      final r = d.data()?['role'] as String? ?? FarmRole.viewer;
      if (r != role) {
        await _store!.setSetting('farm_role', r);
        _applyRole(r);
        notifyListeners();
      }
    }, onError: (_) {});
    final since = int.tryParse(_set['sync_lastAt'] ?? '') ?? 0;
    _rowSub = _rows
        .where('at', isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(since))
        .orderBy('at')
        .snapshots()
        .listen(_onRemote, onError: (_) {
      error = 'Eşitleme yapılamadı. İnternet bağlantınızı kontrol edin.';
      notifyListeners();
    });
    _schedulePush(delay: const Duration(seconds: 1));
    unawaited(_refreshPending());
  }

  void _stopSync() {
    _rowSub?.cancel();
    _rowSub = null;
    _memberSub?.cancel();
    _memberSub = null;
    _pushTimer?.cancel();
  }

  void _schedulePush({Duration delay = const Duration(seconds: 3)}) {
    _pushTimer?.cancel();
    _pushTimer = Timer(delay, () => unawaited(push()));
  }

  Future<void> _refreshPending() async {
    pending = await _db.pendingCount();
    notifyListeners();
  }

  /// Bekleyen yerel değişiklikleri yükler.
  Future<void> push() async {
    if (_pushing || user == null || farmId == null || !canWrite) return;
    _pushing = true;
    syncing = true;
    notifyListeners();
    try {
      final idToUid = <String, Map<int, String>>{};
      Future<String?> uidFor(String table, Object? id) async {
        if (id == null) return null;
        final m = idToUid.putIfAbsent(table, () => {});
        if (!m.containsKey(id as int)) {
          final r = await _db.db.query(table, columns: ['uid'], where: 'id = ?', whereArgs: [id]);
          if (r.isNotEmpty) m[id] = r.first['uid'] as String;
        }
        return m[id];
      }

      while (true) {
        final q = await _db.pendingQueue(limit: 400);
        if (q.isEmpty) break;
        final last = <String, Map<String, Object?>>{};
        for (final r in q) {
          last['${r['tbl']}|${r['uid']}'] = r;
        }
        final batch = _fs.batch();
        for (final e in last.values) {
          final t = e['tbl'] as String, u = e['uid'] as String;
          final ref = _rows.doc('${t}__$u');
          Map<String, dynamic>? data;
          if (e['op'] != 'del') {
            if (t == 'settings') {
              final r = await _db.db.query('settings', where: 'key = ?', whereArgs: [u]);
              if (r.isNotEmpty) data = {'value': r.first['value']};
            } else {
              final r = await _db.db.query(t, where: 'uid = ?', whereArgs: [u]);
              if (r.isNotEmpty) data = await _toRemote(t, r.first, uidFor);
            }
          }
          batch.set(ref, {
            't': t,
            'u': u,
            'd': data ?? <String, dynamic>{},
            'del': data == null,
            'at': FieldValue.serverTimestamp(),
            'dev': _deviceId,
          });
        }
        await batch.commit().timeout(const Duration(seconds: 40));
        await _db.clearQueueUpTo(q.last['id'] as int);
      }
      lastSync = DateTime.now();
      error = null;
    } on TimeoutException {
      error = 'İnternet yok: değişiklikler telefonda bekliyor, bağlantı gelince yüklenecek.';
    } catch (_) {
      error = 'Eşitleme yapılamadı. İnternet bağlantınızı kontrol edin.';
    } finally {
      _pushing = false;
      syncing = false;
      await _refreshPending();
    }
  }

  /// Hangi sütun hangi tablonun kimliğini tutuyor (cihazlar arası kimliğe çevrilir).
  static const _fk = <String, Map<String, String>>{
    'weighings': {'animal_id': 'animals'},
    'ration_items': {'feed_id': 'feeds'},
    'feed_logs': {'animal_id': 'animals', 'feed_id': 'feeds'},
    'health_records': {'animal_id': 'animals'},
    'expenses': {'animal_id': 'animals'},
    'milk_records': {'animal_id': 'animals'},
    'repro_events': {'animal_id': 'animals'},
    'ration_history': {'feed_id': 'feeds'},
    'group_moves': {'animal_id': 'animals'},
  };

  Future<Map<String, dynamic>> _toRemote(String t, Map<String, Object?> row, Future<String?> Function(String, Object?) uidFor) async {
    final d = <String, dynamic>{};
    final fk = _fk[t] ?? const {};
    for (final e in row.entries) {
      if (e.key == 'id' || e.key == 'uid') continue;
      final target = fk[e.key];
      if (target != null) {
        d['${e.key}@'] = await uidFor(target, e.value);
      } else {
        d[e.key] = e.value;
      }
    }
    if (t == 'price_history' && row['kind'] == 'feed') {
      d['ref@'] = await uidFor('feeds', int.tryParse('${row['ref']}'));
    }
    return d;
  }

  /// Sunucudan gelen satırı yerel satıra çevirir. Bağlı olduğu hayvan/yem henüz yoksa null.
  Future<Map<String, Object?>?> _fromRemote(String t, Map<String, dynamic> d) async {
    final row = <String, Object?>{};
    final fk = _fk[t] ?? const {};
    for (final e in d.entries) {
      if (e.key.endsWith('@')) continue;
      row[e.key] = e.value;
    }
    for (final f in fk.entries) {
      final u = d['${f.key}@'];
      if (u == null) {
        row[f.key] = null;
        continue;
      }
      final r = await _db.db.query(f.value, columns: ['id'], where: 'uid = ?', whereArgs: [u]);
      if (r.isEmpty) return null;
      row[f.key] = r.first['id'];
    }
    if (t == 'price_history' && d['kind'] == 'feed' && d['ref@'] != null) {
      final r = await _db.db.query('feeds', columns: ['id'], where: 'uid = ?', whereArgs: [d['ref@']]);
      if (r.isEmpty) return null;
      row['ref'] = '${r.first['id']}';
    }
    return row;
  }

  static int _priority(String t) => switch (t) { 'settings' => 0, 'animals' => 1, 'feeds' => 1, _ => 2 };

  Future<void> _onRemote(QuerySnapshot<Map<String, dynamic>> snap) async {
    var maxAt = int.tryParse(_set['sync_lastAt'] ?? '') ?? 0;
    final docs = <Map<String, dynamic>>[];
    for (final ch in snap.docChanges) {
      if (ch.type == DocumentChangeType.removed) continue;
      final doc = ch.doc;
      if (doc.metadata.hasPendingWrites) continue;
      final m = doc.data();
      if (m == null) continue;
      final at = m['at'];
      if (at is Timestamp) maxAt = math.max(maxAt, at.millisecondsSinceEpoch);
      if (m['dev'] == _deviceId) continue; // kendi gönderdiğimiz
      docs.add(m);
    }
    if (docs.isNotEmpty) {
      docs.sort((a, b) => _priority(a['t'] as String).compareTo(_priority(b['t'] as String)));
      _db.applyingRemote = true;
      try {
        var left = docs;
        for (var pass = 0; pass < 2 && left.isNotEmpty; pass++) {
          final orphans = <Map<String, dynamic>>[];
          for (final m in left) {
            if (!await _applyOne(m)) orphans.add(m);
          }
          left = orphans;
        }
      } finally {
        _db.applyingRemote = false;
      }
      await _store!.reloadAll();
      _applyRole(role);
    }
    await _store!.setSetting('sync_lastAt', '$maxAt');
    lastSync = DateTime.now();
    error = null;
    notifyListeners();
  }

  /// Tek değişikliği uygular. Bağlı olduğu kayıt henüz yoksa false (sonra tekrar denenir).
  Future<bool> _applyOne(Map<String, dynamic> m) async {
    final t = m['t'] as String, u = m['u'] as String;
    final del = m['del'] == true;
    final d = Map<String, dynamic>.from(m['d'] as Map? ?? const {});
    final db = _db.db;
    try {
      if (t == 'settings') {
        if (AppDatabase.isLocalSetting(u)) return true;
        if (del) {
          await db.delete('settings', where: 'key = ?', whereArgs: [u]);
        } else {
          await db.insert('settings', {'key': u, 'value': '${d['value'] ?? ''}'}, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        return true;
      }
      if (!AppDatabase.syncTables.contains(t)) return true;
      if (del) {
        await db.delete(t, where: 'uid = ?', whereArgs: [u]);
        return true;
      }
      final row = await _fromRemote(t, d);
      if (row == null) return false;
      final cols = (await db.rawQuery('PRAGMA table_info($t)')).map((c) => c['name'] as String).toSet();
      row.removeWhere((k, _) => !cols.contains(k) || k == 'id');
      row['uid'] = u;
      final existing = await db.query(t, columns: ['id'], where: 'uid = ?', whereArgs: [u]);
      if (existing.isNotEmpty) {
        await db.update(t, row, where: 'uid = ?', whereArgs: [u]);
        return true;
      }
      // Aynı küpe / yem adı / rasyon kalemi başka kimlikle varsa onu bu kimliğe bağla.
      final natural = switch (t) {
        'animals' => ('tag = ?', [row['tag']]),
        'feeds' => ('name = ?', [row['name']]),
        'ration_items' => ('group_name = ? AND feed_id = ?', [row['group_name'], row['feed_id']]),
        _ => null,
      };
      if (natural != null) {
        final same = await db.query(t, columns: ['id'], where: natural.$1, whereArgs: natural.$2);
        if (same.isNotEmpty) {
          await db.update(t, row, where: 'id = ?', whereArgs: [same.first['id']]);
          return true;
        }
      }
      await db.insert(t, row);
      return true;
    } catch (_) {
      return true; // bozuk satır: atla, eşitlemeyi durdurma
    }
  }

  /// Elle "şimdi eşitle".
  Future<void> syncNow() async {
    if (user == null || farmId == null) return;
    _startSync();
    await push();
  }
}
