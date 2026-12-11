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
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sqflite/sqflite.dart';

import '../data/database.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import 'firebase_options.dart';

class FarmRole {
  static const owner = 'sahip';
  static const editor = 'kayit';
  static const viewer = 'izleyici';
  static const pending = 'bekliyor'; // katılmak istedi, sahibin onayını bekliyor
  static const all = [owner, editor, viewer, pending];
}

/// Ortak hesabın bu bölgede açık olup olmadığı. AB ve İngiltere'de, oradaki temsilci
/// yükümlülüğü netleşene kadar kapalı: veriler yalnızca telefonda kalır.
bool cloudAllowedIn(String regionCode) => !const {'DE', 'ES', 'GB'}.contains(regionCode);

/// Çiftlik şifresinin en kısa uzunluğu (yeni çiftlik ve şifre değişikliğinde).
const minFarmPassword = 8;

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
  bool rejected = false; // sahip katılma isteğini reddetti
  int pendingJoins = 0; // (sahip için) onay bekleyen kişi sayısı
  bool quotaExceeded = false; // ücretsiz bulut kotası bugünlük doldu

  StreamSubscription<User?>? _authSub; // ignore: unused_field
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _rowSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _memberSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _pendingSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _joinsSub;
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

  /// Katılma isteği gönderilmiş, sahibin onayı bekleniyor.
  String? get pendingFarmId => (_set['join_farm'] ?? '').isEmpty ? null : _set['join_farm'];
  String get pendingFarmName => _set['join_name'] ?? '';

  /// Bu kurulumun eşitleme kimliği (hesap + kurulum). Yedekten geri yüklemede kopyalanmaz.
  String get _deviceId => '${user?.uid ?? ''}:${_set['deviceId'] ?? ''}';

  /// Firebase'i başlatır. Hata olursa uygulama ortak hesapsız çalışmaya devam eder.
  Future<void> init(AppStore store) async {
    _store = store;
    if (ready) return;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: firebaseOptions);
      // App Check: sunucu yalnızca Google Play'den kurulmuş gerçek uygulamadan gelen isteklere güvensin
      // (Play Integrity). Firebase konsolunda "zorunlu" yapılana kadar sadece ölçülür, hiçbir isteği engellemez.
      // Zorunlu yapmayı uygulama Play'de yayımlandıktan sonra açın: dışarıdan kurulan deneme APK'ları
      // Play Integrity'den geçemez ve zorunluluk açıkken eşitleme yapamaz (bkz. store/firebase-kurulum.md).
      try {
        await FirebaseAppCheck.instance.activate(providerAndroid: const AndroidPlayIntegrityProvider());
      } catch (_) {}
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
        if (u != null && pendingFarmId != null) _watchPending();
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

  // ---------------------------------------------------------------- Çiftlik (ad + şifre)
  /// Çiftlik adının karşılaştırma biçimi: küçük harf, Türkçe karakterler sade, tek boşluk.
  static String normName(String name) {
    const map = {'ç': 'c', 'ğ': 'g', 'ı': 'i', 'İ': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u', 'â': 'a', 'î': 'i', 'û': 'u'};
    final lower = name.trim().replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
    final b = StringBuffer();
    for (final ch in lower.split('')) {
      b.write(map[ch] ?? ch);
    }
    return b.toString().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String _hash(String s) => sha256.convert(utf8.encode(s)).toString();
  static String nameKey(String name) => 'ad_${_hash(normName(name))}';
  static String passKey(String name, String password) => _hash('${normName(name)}|$password');

  CollectionReference<Map<String, dynamic>> get _invites => _fs.collection('invites');

  /// Bu adla kayıtlı çiftliğin kimliği (yoksa null).
  Future<String?> _farmIdForName(String name) async {
    final d = await _invites.doc(nameKey(name)).get().timeout(const Duration(seconds: 30));
    return d.exists ? d.data()!['farmId'] as String? : null;
  }

  /// Bu telefondaki çiftliği [name] adı ve [password] şifresiyle paylaşıma açar; kişi sahip olur.
  Future<String?> createFarm(String name, String password) async {
    final u = user;
    if (u == null) return 'Önce giriş yapın.';
    name = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normName(name).length < 3) return 'Çiftlik adı en az 3 harf olmalı.';
    if (password.length < minFarmPassword) return tf('Şifre en az {n} karakter olmalı.', {'n': minFarmPassword});
    try {
      if (await _farmIdForName(name) != null) {
        return tf("'{name}' adında bir çiftlik zaten kayıtlı. Lütfen ayırt edici bir ad seçin (ör. köy veya ilçe adı ekleyin).", {'name': name});
      }
      final ref = _fs.collection('farms').doc();
      await ref.set({'name': name, 'owner': u.uid, 'created': FieldValue.serverTimestamp()}).timeout(const Duration(seconds: 30));
      await ref.collection('members').doc(u.uid).set({
        'role': FarmRole.owner,
        'email': u.email ?? '',
        'name': u.displayName ?? '',
        'terms': _set['terms_accepted'] ?? '',
        'termsAt': _set['terms_at'] ?? '',
      }).timeout(const Duration(seconds: 30));
      await _writeKeys(ref.id, name, password);
      await _setFarm(ref.id, name, FarmRole.owner);
      await _store!.setSetting('farm_pass', password);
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

  /// Ad rezervasyonu ve şifre belgesini yazar (sahip).
  Future<void> _writeKeys(String fid, String name, String password) async {
    final u = user!;
    final base = {'farmId': fid, 'farmName': name, 'createdBy': u.uid, 'created': FieldValue.serverTimestamp()};
    await _invites.doc(nameKey(name)).set({...base, 'role': 'yok'}).timeout(const Duration(seconds: 30));
    final pk = passKey(name, password);
    await _invites.doc(pk).set({...base, 'role': FarmRole.editor}).timeout(const Duration(seconds: 30));
    await _store!.setSetting('farm_passkey', pk);
    await _store!.setSetting('farm_namekey', nameKey(name));
  }

  /// Sahip: çiftliğin adını ve/veya şifresini değiştirir (eski şifre artık geçmez).
  Future<String?> updateNameAndPassword(String name, String password) async {
    final u = user, fid = farmId;
    if (u == null || fid == null || !isOwner) return 'Bunu sadece çiftliğin sahibi yapabilir.';
    name = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normName(name).length < 3) return 'Çiftlik adı en az 3 harf olmalı.';
    if (password.length < minFarmPassword) return tf('Şifre en az {n} karakter olmalı.', {'n': minFarmPassword});
    try {
      final owner = await _farmIdForName(name);
      if (owner != null && owner != fid) {
        return tf("'{name}' adında bir çiftlik zaten kayıtlı. Lütfen ayırt edici bir ad seçin (ör. köy veya ilçe adı ekleyin).", {'name': name});
      }
      final oldPass = _set['farm_passkey'] ?? '', oldName = _set['farm_namekey'] ?? '';
      await _writeKeys(fid, name, password);
      for (final k in [oldPass, if (oldName != nameKey(name)) oldName]) {
        if (k.isEmpty || k == passKey(name, password)) continue;
        try {
          await _invites.doc(k).delete().timeout(const Duration(seconds: 20));
        } catch (_) {}
      }
      if (name != farmName) {
        await _fs.collection('farms').doc(fid).update({'name': name}).timeout(const Duration(seconds: 20));
        await _store!.setSetting('farm_name', name);
      }
      await _store!.setSetting('farm_pass', password);
      notifyListeners();
      return null;
    } on TimeoutException {
      return 'İnternet bağlantısı yok veya çok yavaş.';
    } catch (_) {
      return 'Kaydedilemedi.';
    }
  }

  /// Sahip için: çiftliğin adı ve şifresi belirlenmiş mi (eski davet kodlu çiftliklerde yok).
  bool get hasPassword => (_set['farm_passkey'] ?? '').isNotEmpty;
  String get savedPassword => _set['farm_pass'] ?? '';

  /// Ad + şifre ile katılmadan önce kontrol: hata mesajı ya da null.
  Future<String?> checkFarm(String name, String password) async {
    if (user == null) return 'Önce giriş yapın.';
    if (name.trim().isEmpty || password.isEmpty) return 'Çiftlik adını ve şifresini yazın.';
    try {
      final fid = await _farmIdForName(name);
      if (fid == null) return 'Bu adla kayıtlı bir çiftlik bulunamadı. Adı sahibinden yazıldığı gibi alın.';
      final d = await _invites.doc(passKey(name, password)).get().timeout(const Duration(seconds: 30));
      if (!d.exists || d.data()?['farmId'] != fid) return 'Şifre yanlış.';
      if (fid == farmId) return 'Bu telefon zaten bu çiftliğe bağlı.';
      return null;
    } on TimeoutException {
      return 'İnternet bağlantısı yok veya çok yavaş.';
    } catch (_) {
      return 'Çiftlik kontrol edilemedi. İnternet bağlantınızı kontrol edin.';
    }
  }

  /// Ad + şifre ile çiftliğe katılma isteği gönderir. Sahip onaylayınca bu telefondaki çiftlik
  /// kayıtları silinir ve ortak çiftliğin kayıtları iner. Şifreyi tahmin eden biri, sahip onaylamadan giremez.
  Future<String?> joinFarm(String name, String password) async {
    final u = user;
    if (u == null) return 'Önce giriş yapın.';
    final code = passKey(name, password);
    try {
      final inv = await _invites.doc(code).get().timeout(const Duration(seconds: 30));
      if (!inv.exists) return 'Şifre yanlış.';
      final m = inv.data()!;
      final fid = m['farmId'] as String;
      await _fs.collection('farms').doc(fid).collection('members').doc(u.uid).set({
        'role': FarmRole.pending,
        'code': code,
        'email': u.email ?? '',
        'name': u.displayName ?? '',
        'terms': _set['terms_accepted'] ?? '',
        'termsAt': _set['terms_at'] ?? '',
        'asked': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 30));
      await _store!.setSetting('join_farm', fid);
      await _store!.setSetting('join_name', m['farmName'] as String? ?? name);
      rejected = false;
      _watchPending();
      notifyListeners();
      return null;
    } on TimeoutException {
      return 'İnternet bağlantısı yok veya çok yavaş.';
    } catch (_) {
      return 'Çiftliğe katılınamadı. Ad veya şifre değişmiş olabilir.';
    }
  }

  /// Katılma isteğinin sonucunu dinler: onaylanınca çiftliğe bağlanır, reddedilince bildirir.
  void _watchPending() {
    final u = user, fid = pendingFarmId;
    if (u == null || fid == null) return;
    _pendingSub?.cancel();
    _pendingSub = _fs.collection('farms').doc(fid).collection('members').doc(u.uid).snapshots().listen((d) async {
      if (d.metadata.isFromCache) return;
      if (!d.exists) {
        rejected = true;
        await _clearPending();
        return;
      }
      final r = d.data()?['role'] as String? ?? FarmRole.pending;
      if (r == FarmRole.pending) return;
      // Onaylandı: ortak çiftliğe geç
      final name = pendingFarmName;
      await _clearPending();
      _stopSync();
      await _db.wipeShared();
      for (final k in ['farm_pass', 'farm_passkey', 'farm_namekey']) {
        await _store!.setSetting(k, '');
      }
      await _setFarm(fid, name, r);
      await _store!.reloadAll();
      _startSync();
      notifyListeners();
    }, onError: (_) {});
  }

  Future<void> _clearPending() async {
    _pendingSub?.cancel();
    _pendingSub = null;
    await _store!.setSetting('join_farm', '');
    await _store!.setSetting('join_name', '');
    notifyListeners();
  }

  /// Gönderilen katılma isteğini geri çeker.
  Future<void> cancelJoin() async {
    final u = user, fid = pendingFarmId;
    if (u != null && fid != null) {
      try {
        await _fs.collection('farms').doc(fid).collection('members').doc(u.uid).delete().timeout(const Duration(seconds: 20));
      } catch (_) {}
    }
    await _clearPending();
  }

  /// Sahip: bekleyen kişiyi onaylar (kayıt girebilir).
  Future<String?> approveMember(String uid) async {
    final fid = farmId;
    if (fid == null || !isOwner) return 'Bunu sadece çiftliğin sahibi yapabilir.';
    try {
      await _fs.collection('farms').doc(fid).collection('members').doc(uid).update({'role': FarmRole.editor}).timeout(const Duration(seconds: 20));
      return null;
    } catch (_) {
      return 'Onaylanamadı. İnternet bağlantınızı kontrol edin.';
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
    _db.readOnly = false; // "sadece görüntüle" rolü şimdilik yok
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
    for (final k in ['farm_id', 'farm_name', 'farm_role', 'sync_lastAt', 'farm_pass', 'farm_passkey', 'farm_namekey']) {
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

  // ---------------------------------------------------------------- Hesap silme
  /// Hesabı ve buluttaki verileri siler.
  /// Sahipse: çiftliğin buluttaki bütün kayıtları, üyelikleri, adı ve şifresi silinir; diğer üyeler ayrılmış olur.
  /// Üyeyse: sadece üyeliği silinir. Her durumda giriş hesabı (Firebase) silinir.
  /// Telefondaki kayıtlara dokunulmaz.
  /// Dönen değer: hata mesajı; 'yeniden-giris' ise kullanıcı tekrar giriş yapıp yeniden denemeli.
  Future<String?> deleteAccount() async {
    final u = user;
    if (u == null) return 'Önce giriş yapın.';
    final fid = farmId;
    try {
      if (fid != null && isOwner) {
        final farm = _fs.collection('farms').doc(fid);
        Future<void> wipe(CollectionReference<Map<String, dynamic>> c) async {
          while (true) {
            final q = await c.limit(400).get().timeout(const Duration(seconds: 40));
            if (q.docs.isEmpty) break;
            final b = _fs.batch();
            for (final d in q.docs) {
              b.delete(d.reference);
            }
            await b.commit().timeout(const Duration(seconds: 40));
          }
        }

        await wipe(farm.collection('rows'));
        // Diğer üyeler önce, kendi üyeliğimiz en son (kurallar sahipliği üyelikle kontrol ediyor)
        final ms = await farm.collection('members').get().timeout(const Duration(seconds: 30));
        for (final d in ms.docs.where((d) => d.id != u.uid)) {
          await d.reference.delete().timeout(const Duration(seconds: 20));
        }
        final inv = await _invites.where('farmId', isEqualTo: fid).where('createdBy', isEqualTo: u.uid).get().timeout(const Duration(seconds: 30));
        for (final d in inv.docs) {
          await d.reference.delete().timeout(const Duration(seconds: 20));
        }
        await farm.collection('members').doc(u.uid).delete().timeout(const Duration(seconds: 20));
        await farm.delete().timeout(const Duration(seconds: 20));
      } else if (fid != null) {
        await _fs.collection('farms').doc(fid).collection('members').doc(u.uid).delete().timeout(const Duration(seconds: 20));
      }
      if (pendingFarmId != null) await cancelJoin();
      await _detach();
      await u.delete().timeout(const Duration(seconds: 30));
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
      await FirebaseAuth.instance.signOut();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') return 'yeniden-giris';
      return 'Hesap silinemedi.';
    } on TimeoutException {
      return 'İnternet bağlantısı yok veya çok yavaş.';
    } catch (_) {
      return 'Hesap silinemedi. İnternet bağlantınızı kontrol edin.';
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
    // Çiftlik adı sahibince değiştirildiyse güncelle
    _fs.collection('farms').doc(fid).get().then((d) async {
      final n = d.data()?['name'] as String?;
      if (n != null && n.isNotEmpty && n != farmName) {
        await _store!.setSetting('farm_name', n);
        notifyListeners();
      }
    }).catchError((_) {});
    final since = int.tryParse(_set['sync_lastAt'] ?? '') ?? 0;
    _rowSub = _rows
        .where('at', isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(since))
        .orderBy('at')
        .snapshots()
        .listen(_onRemote, onError: (e) {
      if (e is FirebaseException) {
        _handleFirebaseError(e);
      } else {
        error = 'Eşitleme yapılamadı. İnternet bağlantınızı kontrol edin.';
      }
      notifyListeners();
    });
    if (isOwner) {
      _joinsSub = _fs
          .collection('farms')
          .doc(fid)
          .collection('members')
          .where('role', isEqualTo: FarmRole.pending)
          .snapshots()
          .listen((q) {
        pendingJoins = q.docs.length;
        notifyListeners();
      }, onError: (_) {});
    }
    _schedulePush(delay: const Duration(seconds: 1));
    unawaited(_refreshPending());
  }

  void _stopSync() {
    _rowSub?.cancel();
    _rowSub = null;
    _memberSub?.cancel();
    _memberSub = null;
    _joinsSub?.cancel();
    _joinsSub = null;
    pendingJoins = 0;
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
      quotaExceeded = false;
    } on TimeoutException {
      error = 'İnternet yok: değişiklikler telefonda bekliyor, bağlantı gelince yüklenecek.';
    } on FirebaseException catch (e) {
      _handleFirebaseError(e);
    } catch (_) {
      error = 'Eşitleme yapılamadı. İnternet bağlantınızı kontrol edin.';
    } finally {
      _pushing = false;
      syncing = false;
      await _refreshPending();
    }
  }

  void _handleFirebaseError(FirebaseException e) {
    if (e.code == 'resource-exhausted') {
      quotaExceeded = true;
      error = 'Ücretsiz bulut kotası bugünlük doldu. Kayıtlarınız telefonda güvende; yarın kendiliğinden eşitlenecek.';
    } else if (e.code == 'unavailable') {
      error = 'İnternet yok: değişiklikler telefonda bekliyor, bağlantı gelince yüklenecek.';
    } else {
      error = 'Eşitleme yapılamadı. İnternet bağlantınızı kontrol edin.';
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
      // Çakışma: bu kayıt bu telefonda da değiştirildi ve henüz yüklenmedi. Sessizce ezmek yerine
      // bu telefondaki hâli korunur (birazdan yüklenir) ve kullanıcıya bildirilir.
      final pendingHere = await db.query('sync_queue', columns: ['id'], where: 'tbl = ? AND uid = ?', whereArgs: [t, u], limit: 1);
      if (pendingHere.isNotEmpty) {
        await _noteConflict(t, u, del);
        return true;
      }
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

  static String _tableLabel(String t) => switch (t) {
        'animals' => 'Hayvan',
        'feeds' => 'Yem',
        'weighings' => 'Tartım',
        'ration_items' => 'Rasyon',
        'feed_logs' => 'Yemleme',
        'health_records' => 'Sağlık kaydı',
        'expenses' => 'Gider',
        'tasks' => 'Görev',
        'milk_records' => 'Süt kaydı',
        'repro_events' => 'Üreme kaydı',
        _ => 'Kayıt',
      };

  /// Çakışmaları (en fazla 30) cihazda saklar; Ortak hesap ekranında gösterilir.
  Future<void> _noteConflict(String t, String u, bool remoteDeleted) async {
    var what = _tableLabel(t);
    if (t == 'animals') {
      final r = await _db.db.query('animals', columns: ['tag'], where: 'uid = ?', whereArgs: [u]);
      if (r.isNotEmpty) what = '$what ${r.first['tag']}';
    }
    final list = conflicts..insert(0, '${DateTime.now().toIso8601String()}|$what|${remoteDeleted ? 1 : 0}');
    await _store!.setSetting('sync_conflicts', list.take(30).join('\n'));
  }

  /// Çakışma kayıtları: (zaman, ne, karşı taraf sildi mi).
  List<String> get conflicts => (_set['sync_conflicts'] ?? '').split('\n').where((e) => e.isNotEmpty).toList();

  Future<void> clearConflicts() async {
    await _store!.setSetting('sync_conflicts', '');
    notifyListeners();
  }

  /// Elle "şimdi eşitle".
  Future<void> syncNow() async {
    if (user == null || farmId == null) return;
    _startSync();
    await push();
  }
}
