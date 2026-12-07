// Yedekleme: bütün kayıtları tek bir dosyaya yazar, paylaşır ve geri yükler.
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../logic/format.dart';
import 'store.dart';

class BackupResult {
  final bool ok;
  final String message; // Türkçe anahtar; ekranda çevrilir
  final Map<String, Object> args;
  const BackupResult(this.ok, this.message, [this.args = const {}]);
}

class Backup {
  static const kind = 'ciftlik-pusulam-yedek';

  /// Yedek dosyasını oluşturur ve telefonun paylaşım menüsünü açar (Drive, WhatsApp, Dosyalar…).
  static Future<BackupResult> export(AppStore s) async {
    try {
      final tables = await s.database.exportAll();
      final animals = (tables['animals'] ?? const []).length;
      final data = {
        'kind': kind,
        'schema': s.database.schemaVersion,
        'created': DateTime.now().toIso8601String(),
        'tables': tables,
      };
      final dir = await getTemporaryDirectory();
      final name = 'ciftlik-pusulam-yedek-${toIso(today())}.json';
      final file = File('${dir.path}/$name');
      await file.writeAsString(jsonEncode(data), flush: true);
      await s.setSetting('lastBackup', DateTime.now().toIso8601String());
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'application/json')], subject: name));
      return BackupResult(true, 'Yedek hazırlandı ({n} hayvan). Paylaşım menüsünden Drive, e-posta veya Dosyalar\'a kaydedin.', {'n': animals});
    } catch (e) {
      return const BackupResult(false, 'Yedek oluşturulamadı.');
    }
  }

  /// Dosya seçtirir, yedeği okur ve doğrular. Geçerliyse içeriği döndürür (henüz yazmaz).
  static Future<(Map<String, dynamic>?, BackupResult?)> pick() async {
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
      if (res == null || res.files.isEmpty) return (null, null); // vazgeçti
      final f = res.files.first;
      final bytes = f.bytes ?? (f.path == null ? null : await File(f.path!).readAsBytes());
      if (bytes == null) return (null, const BackupResult(false, 'Dosya okunamadı.'));
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! Map<String, dynamic> || data['kind'] != kind || data['tables'] is! Map) {
        return (null, const BackupResult(false, 'Bu dosya bir Çiftlik Pusulam yedeği değil.'));
      }
      return (data, null);
    } catch (e) {
      return (null, const BackupResult(false, 'Dosya okunamadı.'));
    }
  }

  static int animalCount(Map<String, dynamic> data) => ((data['tables'] as Map)['animals'] as List?)?.length ?? 0;

  /// Seçilen yedeği mevcut verinin yerine yazar.
  static Future<BackupResult> restore(AppStore s, Map<String, dynamic> data) async {
    try {
      await s.database.importAll(Map<String, dynamic>.from(data['tables'] as Map));
      await s.reloadAll();
      return BackupResult(true, 'Yedek geri yüklendi ({n} hayvan).', {'n': animalCount(data)});
    } catch (e) {
      return const BackupResult(false, 'Yedek geri yüklenemedi; mevcut kayıtlarınız değişmedi.');
    }
  }
}
