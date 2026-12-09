// Üreme takibi: gebeler, toplu koç katımı ve doğum öncesi hatırlatmalar.
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ciftlik_pusulam/data/models.dart';
import 'package:ciftlik_pusulam/data/reproduction.dart';
import 'package:ciftlik_pusulam/data/store.dart';
import 'package:ciftlik_pusulam/logic/format.dart';

String ago(int n) => toIso(today().subtract(Duration(days: n)));

Future<AppStore> freshStore() async {
  final path = p.join(await databaseFactory.getDatabasesPath(), 'ciftlik_pusulam.db');
  await databaseFactory.deleteDatabase(path);
  final s = AppStore();
  await s.init();
  return s;
}

Future<Animal> female(AppStore s, String tag, String sp) async {
  final id = await s.addAnimal(Animal(tag: tag, species: sp, sex: 'Dişi', birthDate: ago(1200), entryDate: ago(400)));
  return s.animals.firstWhere((a) => a.id == id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('Gebe inek: beklenen doğum ve 7/1 gün kala hatırlatma', () async {
    final s = await freshStore();
    final cow = await female(s, 'TR-1', Species.sigir);
    await s.addRepro(ReproEvent(animalId: cow.id!, date: ago(200), type: ReproType.insemination));
    await s.addRepro(ReproEvent(animalId: cow.id!, date: ago(160), type: ReproType.check, result: 'gebe'));
    final a = s.animals.firstWhere((x) => x.id == cow.id);
    final r = s.reproInfo(a);
    expect(r.state, ReproState.pregnant);
    expect(r.expectedBirth, fromIso(ago(200)).add(const Duration(days: 283)));
    final rem = s.birthReminders();
    expect(rem.length, 2);
    expect(rem.first.$2, r.expectedBirth!.subtract(const Duration(days: 7)));
    expect(rem.last.$2, r.expectedBirth!.subtract(const Duration(days: 1)));
  });

  test('Tarihi bilinmeyen gebe: durum gebe, doğum tarihi yok, hatırlatma yok', () async {
    final s = await freshStore();
    final cow = await female(s, 'TR-2', Species.sigir);
    cow.pregnant = true;
    await s.updateAnimal(cow, recordMove: false);
    final r = s.reproInfo(s.animals.firstWhere((x) => x.id == cow.id));
    expect(r.state, ReproState.pregnant);
    expect(r.expectedBirth, isNull);
    expect(s.birthReminders(), isEmpty);
  });

  test('Toplu koç katımı: koç sürüdeyken dönem bugüne kadar uzar, çıkarılınca sabitlenir', () async {
    final s = await freshStore();
    final e1 = await female(s, 'K-1', Species.koyun);
    final e2 = await female(s, 'K-2', Species.koyun);
    await s.addReproBatch([
      for (final a in [e1, e2]) ReproEvent(animalId: a.id!, date: ago(40), type: ReproType.mating, sire: 'Karabaş'),
    ]);
    var r = s.reproInfo(s.animals.firstWhere((x) => x.id == e1.id));
    expect(r.byMating, isTrue);
    expect(r.state, ReproState.inseminated);
    expect(r.expectedBirth, fromIso(ago(40)).add(const Duration(days: 150)));
    expect(r.birthUntil, today().add(const Duration(days: 150)));
    expect(r.sire, 'Karabaş');

    final events = s.repro.where((e) => e.type == ReproType.mating).toList();
    expect(events.length, 2);
    await s.endMating(events, ago(5));
    r = s.reproInfo(s.animals.firstWhere((x) => x.id == e1.id));
    expect(r.birthUntil, fromIso(ago(5)).add(const Duration(days: 150)));

    // Gebelik kontrolü gebe → gebe, dönem korunur
    await s.addRepro(ReproEvent(animalId: e1.id!, date: ago(1), type: ReproType.check, result: 'gebe'));
    r = s.reproInfo(s.animals.firstWhere((x) => x.id == e1.id));
    expect(r.state, ReproState.pregnant);
    expect(r.byMating, isTrue);

    // Boş çıkan koyun katımdan düşer
    await s.addRepro(ReproEvent(animalId: e2.id!, date: ago(1), type: ReproType.check, result: 'bos'));
    expect(s.reproInfo(s.animals.firstWhere((x) => x.id == e2.id)).state, ReproState.open);

    // Katım grubu için doğum döneminden 7 gün önce tek bildirim
    final rem = s.birthReminders();
    expect(rem.length, 1);
    expect(rem.first.$2, fromIso(ago(40)).add(const Duration(days: 143)));
  });

  test('Doğumdan sonra eski katım hesaba girmez', () async {
    final s = await freshStore();
    final e = await female(s, 'K-3', Species.koyun);
    await s.addReproBatch([ReproEvent(animalId: e.id!, date: ago(160), type: ReproType.mating, result: ago(120))]);
    await s.addRepro(ReproEvent(animalId: e.id!, date: ago(5), type: ReproType.birth, result: 'canli', offspring: 1));
    final r = s.reproInfo(s.animals.firstWhere((x) => x.id == e.id));
    expect(r.byMating, isFalse);
    expect(r.state, ReproState.postpartum);
  });
}
