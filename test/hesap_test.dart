// Para hesaplarının otomatik testleri. Her derlemede çalışır; biri bozulursa APK çıkmaz.
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ciftlik_pusulam/data/models.dart';
import 'package:ciftlik_pusulam/data/readiness.dart';
import 'package:ciftlik_pusulam/data/reproduction.dart';
import 'package:ciftlik_pusulam/data/store.dart';
import 'package:ciftlik_pusulam/logic/assistant.dart';
import 'package:ciftlik_pusulam/logic/calc.dart';
import 'package:ciftlik_pusulam/logic/format.dart';
import 'package:ciftlik_pusulam/platform/feedback.dart';
import 'package:ciftlik_pusulam/platform/tag_scanner.dart';

String daysAgo(int n) => toIso(today().subtract(Duration(days: n)));

Future<AppStore> freshStore() async {
  final path = p.join(await databaseFactory.getDatabasesPath(), 'ciftlik_pusulam.db');
  await databaseFactory.deleteDatabase(path);
  final s = AppStore();
  await s.init();
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('Karkas', () {
    test('Sığır, orta besi, 600 kg: sıcak %54–58, soğuk %2,5 fire', () {
      final e = estimateCarcass(Species.sigir, 'orta', 600);
      expect(e.hot.min, closeTo(324, 0.01));
      expect(e.hot.max, closeTo(348, 0.01));
      expect(e.cold.min, closeTo(324 * 0.975, 0.01));
      expect(e.cold.max, closeTo(348 * 0.975, 0.01));
    });

    test('Kendi ortalamasıyla tahmin: soğuk karkas canlı × oran ± 1 puan', () {
      final e = estimateCarcassOwn(Species.sigir, 600, 0.55);
      expect(e.cold.min, closeTo(324, 0.01));
      expect(e.cold.max, closeTo(336, 0.01));
      expect(e.cold.mid, closeTo(330, 0.01));
    });

    test('Başa baş fiyatı = toplam masraf / ortalama soğuk karkas', () {
      final e = estimateCarcass(Species.sigir, 'orta', 600);
      const total = 132150.0;
      final be = total / e.cold.mid;
      // 600 kg orta: soğuk karkas ortası 327,6 kg
      expect(e.cold.mid, closeTo(327.6, 0.01));
      expect(be, closeTo(403.39, 0.01));
    });
  });

  group('Yem masrafı', () {
    test('Kayıt yoksa rasyondan: 10 gün × 10 kg × 10 ₺ = 1.000 ₺', () async {
      final s = await freshStore();
      await s.addStock(name: 'Arpa', kg: 5000, price: 10, icon: 'arpa');
      final feedId = s.feeds.first.id!;
      final id = await s.addAnimal(Animal(tag: 'T1', species: Species.sigir, entryDate: daysAgo(10), groupName: 'G'));
      await s.setRation('G', feedId, 10, date: daysAgo(10));
      final a = s.animalById(id)!;
      final c = s.feedCostOf(a);
      expect(c.estimatedDays, 10);
      expect(c.total, closeTo(1000, 0.01));
    });

    test('Fiyat değişince eski günler eski fiyatla kalır', () async {
      final s = await freshStore();
      await s.addStock(name: 'Arpa', kg: 5000, price: 10, icon: 'arpa');
      final f = s.feeds.first;
      final id = await s.addAnimal(Animal(tag: 'T1', species: Species.sigir, entryDate: daysAgo(10), groupName: 'G'));
      await s.setRation('G', f.id!, 10, date: daysAgo(10));
      f.pricePerKg = 20;
      await s.updateFeed(f, priceDate: daysAgo(5));
      final c = s.feedCostOf(s.animalById(id)!);
      // 5 gün × 100 ₺ + 5 gün × 200 ₺
      expect(c.total, closeTo(1500, 0.01));
    });

    test('Yemleme kaydı grubun hayvanlarına bölünür', () async {
      final s = await freshStore();
      await s.addStock(name: 'Arpa', kg: 5000, price: 10, icon: 'arpa');
      final feedId = s.feeds.first.id!;
      final a1 = await s.addAnimal(Animal(tag: 'T1', species: Species.sigir, entryDate: daysAgo(3), groupName: 'G'));
      await s.addAnimal(Animal(tag: 'T2', species: Species.sigir, entryDate: daysAgo(3), groupName: 'G'));
      await s.setRation('G', feedId, 10, date: daysAgo(3));
      // Dün gruba 30 kg verildi (300 ₺): hayvan başı 150 ₺
      await s.feedGroup('G', {feedId: 30}, planned: {feedId: 20}, date: daysAgo(1));
      final c = s.feedCostOf(s.animalById(a1)!);
      expect(c.actualDays, 1);
      expect(c.actual, closeTo(150, 0.01));
      // Diğer 2 gün rasyondan: 2 × 100 ₺
      expect(c.estimated, closeTo(200, 0.01));
    });
  });

  group('Kâr/zarar', () {
    test('Ardışık dönemlerin yem masrafı, tek dönemin toplamına eşittir (ay sonu günü kaybolmaz)', () async {
      final s = await freshStore();
      await s.addStock(name: 'Arpa', kg: 50000, price: 10, icon: 'arpa');
      final feedId = s.feeds.first.id!;
      await s.addAnimal(Animal(tag: 'T1', species: Species.sigir, entryDate: daysAgo(40), groupName: 'G'));
      await s.setRation('G', feedId, 10, date: daysAgo(40));
      final start = today().subtract(const Duration(days: 40));
      final mid = today().subtract(const Duration(days: 20));
      final end = today().subtract(const Duration(days: 1));
      final whole = s.profitFor(start, end).feed;
      final a = s.profitFor(start, mid).feed;
      final b = s.profitFor(mid.add(const Duration(days: 1)), end).feed;
      expect(a + b, closeTo(whole, 0.01));
      // 40 tam gün × 100 ₺
      expect(whole, closeTo(4000, 0.01));
    });
  });

  group('Kendi randımanı ve kesime hazır', () {
    test('Tahmini kaydedilen kesim ortalamaya girmez', () async {
      final s = await freshStore();
      Future<void> kes(String tag, double live, double carcass, {bool est = false}) async {
        final id = await s.addAnimal(Animal(tag: tag, species: Species.sigir, entryDate: daysAgo(100), entryWeight: live));
        final a = s.animalById(id)!;
        await s.exitAnimal(a, status: AnimalStatus.kesildi, date: daysAgo(1), carcassKg: carcass, carcassPrice: 500, slaughterFee: 0);
        await s.markCarcassEstimate(a, est);
      }

      await kes('K1', 600, 330); // %55
      expect(s.ownDressing(Species.sigir), isNull); // en az 2 kesim gerekir
      await kes('K2', 500, 285); // %57
      await kes('K3', 500, 200, est: true); // tahmini, sayılmaz
      final own = s.ownDressing(Species.sigir)!;
      expect(own.n, 2);
      expect(own.pct, closeTo(0.56, 0.0001));
    });

    test('Hedef kiloya ulaşan hayvan "kesime hazır" listesinde', () async {
      final s = await freshStore();
      final id = await s.addAnimal(
          Animal(tag: 'H1', species: Species.sigir, entryDate: daysAgo(60), entryWeight: 500, targetWeight: 600, purpose: Purpose.besi));
      await s.addWeighing(id, daysAgo(0), 612);
      final r = s.readinessOf(s.animalById(id)!);
      expect(r, isNotNull);
      expect(r!.reached, isTrue);
      expect(s.readyForSlaughter().map((e) => e.$1.id), contains(id));
    });

    test('Hedef kilosu olmayan hayvan için tahmin uydurulmaz', () async {
      final s = await freshStore();
      final id = await s.addAnimal(Animal(tag: 'H2', species: Species.sigir, entryDate: daysAgo(60), entryWeight: 500));
      expect(s.readinessOf(s.animalById(id)!), isNull);
    });
  });

  group('Küpe okuma', () {
    test('Boşluklu TR küpesi tek numaraya çevrilir', () {
      final c = tagCandidates('T.C. TARIM\nTR 06 0001 2345\nSIGIR', const []);
      expect(c.first, 'TR0600012345');
    });
    test('Barkod varsa önce o gelir', () {
      final c = tagCandidates('TR 06 0001 2345', const ['TR0600012345']);
      expect(c.first, 'TR0600012345');
      expect(c.where((e) => e == 'TR0600012345').length, 1);
    });
    test('Kısaltılmış kayıtla eşleşme: son rakamlar tek hayvana uyarsa', () async {
      final s = await freshStore();
      await s.addAnimal(Animal(tag: 'TR-0142', species: Species.sigir, entryDate: daysAgo(10)));
      await s.addAnimal(Animal(tag: 'TR-0157', species: Species.sigir, entryDate: daysAgo(10)));
      final a = matchAnimal(s, tagCandidates('TR 06 0000 0142', const []));
      expect(a?.tag, 'TR-0142');
    });
  });
  group('Üreme', () {
  test('Gebe inek: beklenen doğum ve 7/1 gün kala hatırlatma', () async {
    final s = await freshStore();
    final cow = await _female(s, 'TR-1', Species.sigir);
    await s.addRepro(ReproEvent(animalId: cow.id!, date: _ago(200), type: ReproType.insemination));
    await s.addRepro(ReproEvent(animalId: cow.id!, date: _ago(160), type: ReproType.check, result: 'gebe'));
    final a = s.animals.firstWhere((x) => x.id == cow.id);
    final r = s.reproInfo(a);
    expect(r.state, ReproState.pregnant);
    expect(r.expectedBirth, fromIso(_ago(200)).add(const Duration(days: 283)));
    final rem = s.birthReminders();
    expect(rem.length, 2);
    expect(rem.first.$2, r.expectedBirth!.subtract(const Duration(days: 7)));
    expect(rem.last.$2, r.expectedBirth!.subtract(const Duration(days: 1)));
  });

  test('Tarihi bilinmeyen gebe: durum gebe, doğum tarihi yok, hatırlatma yok', () async {
    final s = await freshStore();
    final cow = await _female(s, 'TR-2', Species.sigir);
    cow.pregnant = true;
    await s.updateAnimal(cow, recordMove: false);
    final r = s.reproInfo(s.animals.firstWhere((x) => x.id == cow.id));
    expect(r.state, ReproState.pregnant);
    expect(r.expectedBirth, isNull);
    expect(s.birthReminders(), isEmpty);
  });

  test('Toplu koç katımı: koç sürüdeyken dönem bugüne kadar uzar, çıkarılınca sabitlenir', () async {
    final s = await freshStore();
    final e1 = await _female(s, 'K-1', Species.koyun);
    final e2 = await _female(s, 'K-2', Species.koyun);
    await s.addReproBatch([
      for (final a in [e1, e2]) ReproEvent(animalId: a.id!, date: _ago(40), type: ReproType.mating, sire: 'Karabaş'),
    ]);
    var r = s.reproInfo(s.animals.firstWhere((x) => x.id == e1.id));
    expect(r.byMating, isTrue);
    expect(r.state, ReproState.inseminated);
    expect(r.expectedBirth, fromIso(_ago(40)).add(const Duration(days: 150)));
    expect(r.birthUntil, today().add(const Duration(days: 150)));
    expect(r.sire, 'Karabaş');

    final events = s.repro.where((e) => e.type == ReproType.mating).toList();
    expect(events.length, 2);
    await s.endMating(events, _ago(5));
    r = s.reproInfo(s.animals.firstWhere((x) => x.id == e1.id));
    expect(r.birthUntil, fromIso(_ago(5)).add(const Duration(days: 150)));

    // Gebelik kontrolü gebe → gebe, dönem korunur
    await s.addRepro(ReproEvent(animalId: e1.id!, date: _ago(1), type: ReproType.check, result: 'gebe'));
    r = s.reproInfo(s.animals.firstWhere((x) => x.id == e1.id));
    expect(r.state, ReproState.pregnant);
    expect(r.byMating, isTrue);

    // Boş çıkan koyun katımdan düşer
    await s.addRepro(ReproEvent(animalId: e2.id!, date: _ago(1), type: ReproType.check, result: 'bos'));
    expect(s.reproInfo(s.animals.firstWhere((x) => x.id == e2.id)).state, ReproState.open);

    // Katım grubu için doğum döneminden 7 gün önce tek bildirim
    final rem = s.birthReminders();
    expect(rem.length, 1);
    expect(rem.first.$2, fromIso(_ago(40)).add(const Duration(days: 143)));
  });

  test('Doğumdan sonra eski katım hesaba girmez', () async {
    final s = await freshStore();
    final e = await _female(s, 'K-3', Species.koyun);
    await s.addReproBatch([ReproEvent(animalId: e.id!, date: _ago(160), type: ReproType.mating, result: _ago(120))]);
    await s.addRepro(ReproEvent(animalId: e.id!, date: _ago(5), type: ReproType.birth, result: 'canli', offspring: 1));
    final r = s.reproInfo(s.animals.firstWhere((x) => x.id == e.id));
    expect(r.byMating, isFalse);
    expect(r.state, ReproState.postpartum);
  });
  });

  group('İşletme türüne göre ekranlar', () {
    test('Büyükbaş işletmesi koyun-keçi seçeneklerini görmez', () async {
      final s = await freshStore();
      await s.setSetting('farmType', FarmType.besi);
      expect(s.farmSpecies, [Species.sigir, Species.manda]);
      expect(s.showsSmallRuminants, isFalse);
      await s.setSetting('farmType', FarmType.sut);
      expect(s.farmSpecies, [Species.sigir, Species.manda]);
    });

    test('Küçükbaş işletmesi sığır-manda seçeneklerini görmez', () async {
      final s = await freshStore();
      await s.setSetting('farmType', FarmType.koyun);
      expect(s.farmSpecies, [Species.koyun, Species.keci]);
      expect(s.showsCattle, isFalse);
      await s.setSetting('farmType', FarmType.keci);
      expect(s.farmSpecies, [Species.koyun, Species.keci]);
    });

    test('Karma ve damızlık işletme hepsini görür', () async {
      final s = await freshStore();
      await s.setSetting('farmType', FarmType.karma);
      expect(s.farmSpecies, Species.all);
      await s.setSetting('farmType', FarmType.damizlik);
      expect(s.farmSpecies, Species.all);
    });

    test('Sürüde başka türden aktif hayvan varsa o tür de görünür', () async {
      final s = await freshStore();
      await s.setSetting('farmType', FarmType.koyun);
      await s.addAnimal(Animal(tag: 'TR-9', species: Species.sigir, entryDate: daysAgo(5)));
      expect(s.farmSpecies, [Species.sigir, Species.koyun, Species.keci]);
    });

    test('Seçili tür listede yoksa seçim düğmelerine eklenir', () async {
      final s = await freshStore();
      await s.setSetting('farmType', FarmType.besi);
      expect(s.speciesChoices(Species.sigir), [Species.sigir, Species.manda]);
      expect(s.speciesChoices(Species.keci), [Species.sigir, Species.manda, Species.keci]);
    });
  });

  group('Kayıt geri bildirimi (hafif titreşim)', () {
    test('Varsayılan: titreşim açık, onay sesi kapalı', () {
      expect(AppFeedback.hapticsOn({}), isTrue);
      expect(AppFeedback.soundOn({}), isFalse);
      expect(AppFeedback.hapticsOn({'haptics': '0'}), isFalse);
      expect(AppFeedback.soundOn({'confirmSound': '1'}), isTrue);
    });

    test('Art arda tekrar etmez: 1,5 saniyeden kısa arayla ikinci tık yok', () {
      final t0 = DateTime(2026, 12, 11, 10);
      expect(AppFeedback.shouldFire(t0, null), isTrue);
      expect(AppFeedback.shouldFire(t0.add(const Duration(milliseconds: 400)), t0), isFalse);
      expect(AppFeedback.shouldFire(t0.add(const Duration(seconds: 2)), t0), isTrue);
    });

    test('Kayıt kaydedilince bir kez haber verir, ayar değişikliğinde vermez', () async {
      final s = await freshStore();
      final id = await s.addAnimal(Animal(tag: 'T1', species: Species.sigir, entryDate: daysAgo(10), groupName: 'G'));
      final calls = <bool>[];
      s.onRecordSaved = calls.add;
      await s.addWeighing(id, daysAgo(0), 400);
      expect(calls, [false]);
      await s.setSetting('bigText', '1');
      expect(calls, [false]);
      s.onRecordSaved = null;
    });

    test('Kayıtla yem stoğu uyarısı çıkarsa uyarı olarak bildirilir', () async {
      final s = await freshStore();
      await s.addStock(name: 'Arpa', kg: 100, price: 10, icon: 'arpa');
      await s.addAnimal(Animal(tag: 'T1', species: Species.sigir, entryDate: daysAgo(10), groupName: 'G'));
      final calls = <bool>[];
      s.onRecordSaved = calls.add;
      await s.setRation('G', s.feeds.first.id!, 10, date: daysAgo(0));
      expect(s.alerts.any((a) => a.$2), isTrue);
      expect(calls, [true]);
      // Aynı uyarı ikinci kayıtta yeniden "yeni uyarı" sayılmaz
      await s.addWeighing(s.animals.first.id!, daysAgo(0), 410);
      expect(calls, [true, false]);
      s.onRecordSaved = null;
    });
  });

  group('Asistan', () {
    test('Hayvan sayısı, tek hayvan, yem stoğu, fiyat, nasıl yapılır', () async {
      final s = await freshStore();
      final id = await s.addAnimal(Animal(tag: 'TR340000001234', species: Species.sigir, entryDate: _ago(30)));
      await s.addAnimal(Animal(tag: 'TR340000001235', species: Species.sigir, entryDate: _ago(30)));
      await s.addAnimal(Animal(tag: 'K-1', species: Species.koyun, sex: 'Dişi', entryDate: _ago(30)));
      await s.addStock(name: 'Arpa ezmesi', kg: 500, price: 9.5, icon: 'cuval');

      var a = answerQuestion(s, 'Kaç hayvanım var?');
      expect(a.text, contains('3 aktif hayvan'));

      a = answerQuestion(s, '1234 ne durumda');
      expect(a.actions.single.target, AssistantTarget.animal);
      expect(a.actions.single.id, id);

      a = answerQuestion(s, 'Yem stoğum kaç gün yeter?');
      expect(a.text, contains('Arpa ezmesi'));

      a = answerQuestion(s, 'Arpanın fiyatı ne?');
      expect(a.text, contains('Arpa ezmesi'));
      expect(a.text, contains('/kg'));

      a = answerQuestion(s, 'Nasıl hayvan eklerim?');
      expect(a.actions.first.target, AssistantTarget.animals);

      a = answerQuestion(s, 'Rasyonu nereden görürüm?');
      expect(a.actions.first.target, AssistantTarget.ration);

      a = answerQuestion(s, 'Bu ay kâr ne durumda?');
      expect(a.actions.first.target, AssistantTarget.profit);

      a = answerQuestion(s, 'Karkas fiyatı ne?');
      expect(a.text, contains('Karkas fiyatı'));

      a = answerQuestion(s, 'yarın yağmur yağacak mı');
      expect(a.text, contains('anlayamadım'));
      expect(a.suggestions, isNotEmpty);
    });
  });
}

String _ago(int n) => toIso(today().subtract(Duration(days: n)));

Future<Animal> _female(AppStore s, String tag, String sp) async {
  final id = await s.addAnimal(Animal(tag: tag, species: sp, sex: 'Dişi', birthDate: _ago(1200), entryDate: _ago(400)));
  return s.animals.firstWhere((a) => a.id == id);
}
