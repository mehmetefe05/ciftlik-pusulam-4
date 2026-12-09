// Sesli kayıt ayrıştırıcısının otomatik testleri. Her derlemede çalışır; biri bozulursa APK çıkmaz.
import 'package:flutter_test/flutter_test.dart';

import 'package:ciftlik_pusulam/data/models.dart';
import 'package:ciftlik_pusulam/logic/voice_parse.dart';

Animal _a(int id, String tag, String sp, {String name = '', String group = 'Grupsuz', String sex = 'Erkek'}) =>
    Animal(id: id, tag: tag, name: name, species: sp, groupName: group, sex: sex, entryDate: '2026-01-01');

final pasa = _a(1, 'TR340000001234', Species.sigir, name: 'Paşa', group: 'Besi 1');
final a1235 = _a(2, 'TR340000001235', Species.sigir, group: 'Besi 1');
final sarikiz = _a(3, 'TR060000000012', Species.sigir, name: 'Sarıkız', group: 'Sağmal', sex: 'Dişi');
final koyun = _a(4, 'TR060000005012', Species.koyun, group: 'Koyunlar', sex: 'Dişi');
final keci = _a(5, 'TR060000004480', Species.keci, group: 'Keçiler', sex: 'Dişi');
final kisa = _a(6, 'A-77', Species.koyun, group: 'Koyunlar');
final animals = [pasa, a1235, sarikiz, koyun, keci, kisa];

final arpa = Feed(id: 1, name: 'Arpa ezmesi');
final silaj = Feed(id: 2, name: 'Mısır silajı');
final yonca = Feed(id: 3, name: 'Kuru yonca');
final saman = Feed(id: 4, name: 'Buğday samanı');
final besiYemi = Feed(id: 5, name: 'Besi yemi');
final sutYemi = Feed(id: 6, name: 'Süt yemi');
final feeds = [arpa, silaj, yonca, saman, besiYemi, sutYemi];

const groups = ['Besi 1', 'Sağmal', 'Koyunlar', 'Keçiler'];

VoiceCommand p(String s, {List<Animal>? pool}) => parseVoice(s, animals: pool ?? animals, feeds: feeds, groups: groups);

void main() {
  group('Türkçe sayılar', () {
    final cases = <String, List<double>>{
      'dört yüz seksen beş': [485],
      'dörtyüzseksenbeş kilo': [485],
      'Dört Yüz Seksen Beş Kilo': [485],
      'on iki buçuk': [12.5],
      '18 virgül 5 litre': [18.5],
      'on sekiz virgül beş litre': [18.5],
      '18,5 litre': [18.5],
      '18.5 litre': [18.5],
      '1.500 lira': [1500],
      '12.500 lira': [12500],
      'bin iki yüz': [1200],
      'iki bin beş yüz lira': [2500],
      '2 bin 500 lira': [2500],
      '3 bin lira': [3000],
      'yüz yirmi': [120],
      'yarım kilo': [0.5],
      'on ikiye beş kilo': [12, 5],
      'yirmi yedi kilo': [27],
      'yedi kilo': [7],
      'arpa yedi': [],
      'bir hayvan': [],
      'bir kilo': [1],
      'besi grubu': [],
      'besiye yem': [],
      'üç yüz kırk': [340],
      'beş üç': [5, 3],
      'otuz iki': [32],
      'altmış': [60],
      'doksan dokuz': [99],
      'yüz': [100],
      'bin lira': [1000],
      'önce sonra': [],
      'ona': [10],
    };
    cases.forEach((text, want) {
      test('"$text" → $want', () => expect(numbersIn(text), want));
    });
  });

  group('Tartım', () {
    test('numara + kilo + geldi', () {
      final c = p('1234 numara 480 kilo geldi');
      expect(c.kind, VoiceKind.weigh);
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
    test('Tam küpe, kelimeyle kilo', () {
      final c = p('TR 34 0000 001234 dört yüz seksen beş kilo');
      expect(c.kind, VoiceKind.weigh);
      expect(c.animal, pasa);
      expect(c.amount, 485);
    });
    test('Birimsiz: "1234 480 geldi"', () {
      final c = p('1234 480 geldi');
      expect(c.kind, VoiceKind.weigh);
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
    test('Kelimeyle numara: "on iki numaralı hayvan 300 kilo geldi"', () {
      final c = p('on iki numaralı hayvan 300 kilo geldi');
      expect(c.kind, VoiceKind.weigh);
      expect(c.animal, sarikiz);
      expect(c.amount, 300);
    });
    test('Adla: "Paşa 520 kilo geldi"', () {
      final c = p('Paşa 520 kilo geldi');
      expect(c.animal, pasa);
      expect(c.amount, 520);
      expect(c.kind, VoiceKind.weigh);
    });
    test('Kısa küpe kelimeyle: "yetmiş yedi numara 45 kilo geldi"', () {
      final c = p('yetmiş yedi numara 45 kilo geldi');
      expect(c.animal, kisa);
      expect(c.amount, 45);
    });
    test('Ters sıra: "kırk beş kilo geldi yetmiş yedi"', () {
      final c = p('kırk beş kilo geldi yetmiş yedi');
      expect(c.animal, kisa);
      expect(c.amount, 45);
    });
    test('"1234\'ün kilosu 480"', () {
      final c = p("1234'ün kilosu 480");
      expect(c.kind, VoiceKind.weigh);
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
    test('Ondalık tartım: "1235 numara 512,5 kilo tartıldı"', () {
      final c = p('1235 numara 512,5 kilo tartıldı');
      expect(c.animal, a1235);
      expect(c.amount, 512.5);
    });
    test('Aynı numaraya uyan iki hayvan: ikisi de seçenek olarak gelir', () {
      final other = _a(7, 'TR-35-1234', Species.sigir);
      final c = p('1234 500 kilo geldi', pool: [...animals, other]);
      expect(c.animal, isNull);
      expect(c.animalChoices.toSet(), {pasa, other});
      expect(c.amount, 500);
    });
  });

  group('Yem', () {
    test("Tek hayvana: \"1234'e 5 kilo arpa verdim\"", () {
      final c = p("1234'e 5 kilo arpa verdim");
      expect(c.kind, VoiceKind.feed);
      expect(c.animal, pasa);
      expect(c.feed, arpa);
      expect(c.amount, 5);
    });
    test('Gruba: "besi 1 grubuna 40 kilo saman verdim"', () {
      final c = p('besi 1 grubuna 40 kilo saman verdim');
      expect(c.kind, VoiceKind.feed);
      expect(c.group, 'Besi 1');
      expect(c.animal, isNull);
      expect(c.feed, saman);
      expect(c.amount, 40);
    });
    test('Süt yemi süt kaydı değildir', () {
      final c = p('sağmal grubuna 20 kilo süt yemi verdim');
      expect(c.kind, VoiceKind.feed);
      expect(c.group, 'Sağmal');
      expect(c.feed, sutYemi);
      expect(c.amount, 20);
    });
    test('Hayvan başına', () {
      final c = p('besi 1 grubuna hayvan başına 3 kilo arpa');
      expect(c.kind, VoiceKind.feed);
      expect(c.group, 'Besi 1');
      expect(c.perHead, isTrue);
      expect(c.feed, arpa);
      expect(c.amount, 3);
    });
    test('Dün + iki kelimeli yem', () {
      final c = p("dün 1234'e 6 kilo mısır silajı verdim");
      expect(c.kind, VoiceKind.feed);
      expect(c.daysAgo, 1);
      expect(c.feed, silaj);
      expect(c.animal, pasa);
      expect(c.amount, 6);
    });
    test('Ton', () {
      final c = p('besi 1 grubuna 1 ton saman verdim');
      expect(c.feed, saman);
      expect(c.amount, 1000);
      expect(c.group, 'Besi 1');
    });
    test("Adla ve ondalıkla: \"Sarıkız'a 1,5 kilo süt yemi verdim\"", () {
      final c = p("Sarıkız'a 1,5 kilo süt yemi verdim");
      expect(c.kind, VoiceKind.feed);
      expect(c.animal, sarikiz);
      expect(c.feed, sutYemi);
      expect(c.amount, 1.5);
    });
    test('Ekli yem adı: "koyunlar grubuna 25 kilo yoncayı verdim"', () {
      final c = p('koyunlar grubuna 25 kilo yoncayı verdim');
      expect(c.kind, VoiceKind.feed);
      expect(c.group, 'Koyunlar');
      expect(c.feed, yonca);
      expect(c.amount, 25);
    });
    test('Besi grubuna besi yemi', () {
      final c = p('besi 1 grubuna 30 kilo besi yemi verdim');
      expect(c.kind, VoiceKind.feed);
      expect(c.group, 'Besi 1');
      expect(c.feed, besiYemi);
      expect(c.amount, 30);
    });
    test('"arpa yedi" fiil olarak anlaşılır', () {
      final c = p("1234 5 kilo arpa yedi");
      expect(c.kind, VoiceKind.feed);
      expect(c.animal, pasa);
      expect(c.amount, 5);
    });
    test('Yem adı söylenmediyse yem boş kalır (kullanıcı seçer)', () {
      final c = p("1234'e 5 kilo yem verdim");
      expect(c.kind, VoiceKind.feed);
      expect(c.feed, isNull);
      expect(c.animal, pasa);
    });
  });

  group('Süt', () {
    test('Adla, akşam', () {
      final c = p('Sarıkız akşam on sekiz litre süt verdi');
      expect(c.kind, VoiceKind.milk);
      expect(c.animal, sarikiz);
      expect(c.session, 'Akşam');
      expect(c.amount, 18);
    });
    test('Numarayla, buçuk', () {
      final c = p('12 numara sabah 18 buçuk litre süt');
      expect(c.kind, VoiceKind.milk);
      expect(c.animal, sarikiz);
      expect(c.session, 'Sabah');
      expect(c.amount, 18.5);
    });
    test('Grup, dün sabah', () {
      final c = p('sağmal grubundan dün sabah 240 litre süt sağdık');
      expect(c.kind, VoiceKind.milk);
      expect(c.group, 'Sağmal');
      expect(c.daysAgo, 1);
      expect(c.session, 'Sabah');
      expect(c.amount, 240);
    });
  });

  group('Sağlık', () {
    test('Gruba şap aşısı', () {
      final c = p('besi 1 grubuna şap aşısı yapıldı');
      expect(c.kind, VoiceKind.health);
      expect(c.healthType, HealthType.asi);
      expect(c.group, 'Besi 1');
      expect(c.healthName, 'Şap');
    });
    test('Tek hayvana aşı ve ücret', () {
      final c = p("1234'e şap aşısı yaptım 200 lira");
      expect(c.kind, VoiceKind.health);
      expect(c.animal, pasa);
      expect(c.healthName, 'Şap');
      expect(c.cost, 200);
    });
    test('Tedavi', () {
      final c = p('5012 numaralı koyuna antibiyotik iğnesi yapıldı');
      expect(c.kind, VoiceKind.health);
      expect(c.healthType, HealthType.tedavi);
      expect(c.animal, koyun);
      expect(c.healthName, 'Antibiyotik');
    });
    test('Tüm hayvanlara iç parazit', () {
      final c = p('tüm hayvanlara iç parazit ilacı verildi');
      expect(c.kind, VoiceKind.health);
      expect(c.allAnimals, isTrue);
      expect(c.healthType, HealthType.tedavi);
      expect(c.healthName, 'İç parazit');
    });
    test('Muayene', () {
      final c = p("veteriner 1234'e baktı");
      expect(c.kind, VoiceKind.health);
      expect(c.healthType, HealthType.muayene);
      expect(c.animal, pasa);
    });
    test('Keçilere enterotoksemi', () {
      final c = p('keçiler grubuna enterotoksemi aşısı');
      expect(c.kind, VoiceKind.health);
      expect(c.group, 'Keçiler');
      expect(c.healthName, 'Enterotoksemi');
    });
  });

  group('Gider', () {
    test('Veteriner', () {
      final c = p('1234 için veterinere 1500 lira ödedim');
      expect(c.kind, VoiceKind.expense);
      expect(c.animal, pasa);
      expect(c.amount, 1500);
      expect(c.expenseCategory, 'Veteriner');
    });
    test('Gruba nakliye', () {
      final c = p('besi 1 grubuna 3000 lira nakliye ödedim');
      expect(c.kind, VoiceKind.expense);
      expect(c.group, 'Besi 1');
      expect(c.amount, 3000);
      expect(c.expenseCategory, 'Nakliye');
    });
    test('İlaç parası gider sayılır', () {
      final c = p('1235 için ilaç parası 750 lira ödedim');
      expect(c.kind, VoiceKind.expense);
      expect(c.animal, a1235);
      expect(c.amount, 750);
      expect(c.expenseCategory, 'Aşı & ilaç');
    });
    test('Kelimeyle tutar', () {
      final c = p('1234 için iki bin beş yüz lira nakliye');
      expect(c.kind, VoiceKind.expense);
      expect(c.amount, 2500);
    });
  });

  group('Gerçek söyleyiş biçimleri', () {
    test('Anahtar kelime yok: "1234 480" tartım sayılır', () {
      final c = p('1234 480');
      expect(c.kind, VoiceKind.weigh);
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
    test('Karışık: "1234 4 yüz 80 kilo"', () {
      final c = p('1234 4 yüz 80 kilo');
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
    test('Bölünmüş küpe: "TR 34 00 00 00 12 34 480 kg"', () {
      final c = p('TR 34 00 00 00 12 34 480 kg');
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
    test('Kelimeyle küpe: "bin iki yüz otuz dört numara dört yüz seksen kilo"', () {
      final c = p('bin iki yüz otuz dört numara dört yüz seksen kilo');
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
    test('Süt kelimesi olmadan litre', () {
      final c = p('Sarıkız 18 lt');
      expect(c.kind, VoiceKind.milk);
      expect(c.animal, sarikiz);
      expect(c.amount, 18);
    });
    test('Miktar önce, hayvan sonra', () {
      final c = p("5 kilo arpa 1234'e");
      expect(c.kind, VoiceKind.feed);
      expect(c.animal, pasa);
      expect(c.feed, arpa);
      expect(c.amount, 5);
    });
    test('TL ve binlik nokta', () {
      final c = p('1234 nakliyesi 1.500 TL');
      expect(c.kind, VoiceKind.expense);
      expect(c.amount, 1500);
      expect(c.expenseCategory, 'Nakliye');
    });
    test('Dün akşam süt', () {
      final c = p('dün akşam 12 numara 16,5 litre süt');
      expect(c.kind, VoiceKind.milk);
      expect(c.daysAgo, 1);
      expect(c.session, 'Akşam');
      expect(c.animal, sarikiz);
      expect(c.amount, 16.5);
    });
  });

  group('Diğer', () {
    test('Anlaşılmayan cümle', () {
      final c = p('merhaba nasılsın');
      expect(c.kind, VoiceKind.unknown);
      expect(c.hasTarget, isFalse);
    });
    test('Alternatifler arasından en eksiksiz olan seçilir', () {
      final c = parseBest(['merhaba', '1234 480 kilo geldi'], animals: animals, feeds: feeds, groups: groups);
      expect(c.animal, pasa);
      expect(c.amount, 480);
    });
  });
}
