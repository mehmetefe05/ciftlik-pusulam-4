import '../logic/i18n.dart';

// Veri modelleri. Hepsi SQLite tablolarına birebir karşılık gelir.

double _d(Object? v) => v == null ? 0 : (v as num).toDouble();
double? _dn(Object? v) => v == null ? null : (v as num).toDouble();

class Species {
  static const sigir = 'sigir';
  static const manda = 'manda';
  static const koyun = 'koyun';
  static const keci = 'keci';
  static const all = [sigir, manda, koyun, keci];

  static String label(String s) => t(_raw(s));

  static String _raw(String s) => switch (s) {
        sigir => 'Sığır',
        manda => 'Manda',
        koyun => 'Koyun',
        keci => 'Keçi',
        _ => s,
      };

  static bool isLarge(String s) => s == sigir || s == manda;
}

class AnimalStatus {
  static const aktif = 'aktif';
  static const kesildi = 'kesildi';
  static const satildi = 'satildi';
  static const oldu = 'oldu';

  static String label(String s) => t(_raw(s));

  static String _raw(String s) => switch (s) {
        aktif => 'Aktif',
        kesildi => 'Kesildi',
        satildi => 'Satıldı',
        oldu => 'Öldü',
        _ => s,
      };
}

class Animal {
  int? id;
  String tag;
  String name; // isteğe bağlı ad (Sarıkız, Paşa…)
  String species;
  String breed;
  String sex; // 'Erkek' | 'Dişi'
  String? birthDate; // ISO
  String entryDate; // ISO
  double? entryWeight;
  double? buyPrice;
  String groupName;
  String motherTag;
  String notes;
  String status;
  String? exitDate;
  double? carcassKg;
  double? carcassPrice;
  double? slaughterFee;
  double? salePrice;
  String exitReason;
  String purpose; // besi | sut | damizlik | ''
  // Tahmin modülleri için (hepsi isteğe bağlı)
  double? targetWeight; // kullanıcı hedef kilosu; boşsa ırk referansından
  int? parity; // doğum sayısı
  String? calvingDate; // son doğum tarihi (ISO)
  bool? pregnant; // null: bilinmiyor
  String? inseminationDate; // gebelik için tohumlama/aşım tarihi (ISO)
  double? milkFat; // süt yağı %
  double? milkProtein; // süt proteini %

  Animal({
    this.id,
    required this.tag,
    this.name = '',
    required this.species,
    this.breed = '',
    this.sex = 'Erkek',
    this.birthDate,
    required this.entryDate,
    this.entryWeight,
    this.buyPrice,
    this.groupName = 'Grupsuz',
    this.motherTag = '',
    this.notes = '',
    this.status = AnimalStatus.aktif,
    this.exitDate,
    this.carcassKg,
    this.carcassPrice,
    this.slaughterFee,
    this.salePrice,
    this.exitReason = '',
    this.purpose = '',
    this.targetWeight,
    this.parity,
    this.calvingDate,
    this.pregnant,
    this.inseminationDate,
    this.milkFat,
    this.milkProtein,
  });

  bool get isActive => status == AnimalStatus.aktif;

  /// "TR-34-0452 · Sarıkız" (adı yoksa sadece küpe).
  String get label => name.trim().isEmpty ? tag : '$tag · ${name.trim()}';

  Map<String, Object?> toMap() => {
        'id': id,
        'tag': tag,
        'name': name,
        'species': species,
        'breed': breed,
        'sex': sex,
        'birth_date': birthDate,
        'entry_date': entryDate,
        'entry_weight': entryWeight,
        'buy_price': buyPrice,
        'group_name': groupName,
        'mother_tag': motherTag,
        'notes': notes,
        'status': status,
        'exit_date': exitDate,
        'carcass_kg': carcassKg,
        'carcass_price': carcassPrice,
        'slaughter_fee': slaughterFee,
        'sale_price': salePrice,
        'exit_reason': exitReason,
        'purpose': purpose,
        'target_weight': targetWeight,
        'parity': parity,
        'calving_date': calvingDate,
        'pregnant': pregnant == null ? null : (pregnant! ? 1 : 0),
        'insemination_date': inseminationDate,
        'milk_fat': milkFat,
        'milk_protein': milkProtein,
      };

  factory Animal.fromMap(Map<String, Object?> m) => Animal(
        id: m['id'] as int?,
        tag: (m['tag'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        species: (m['species'] ?? Species.sigir) as String,
        breed: (m['breed'] ?? '') as String,
        sex: (m['sex'] ?? 'Erkek') as String,
        birthDate: m['birth_date'] as String?,
        entryDate: (m['entry_date'] ?? '') as String,
        entryWeight: _dn(m['entry_weight']),
        buyPrice: _dn(m['buy_price']),
        groupName: (m['group_name'] ?? 'Grupsuz') as String,
        motherTag: (m['mother_tag'] ?? '') as String,
        notes: (m['notes'] ?? '') as String,
        status: (m['status'] ?? AnimalStatus.aktif) as String,
        exitDate: m['exit_date'] as String?,
        carcassKg: _dn(m['carcass_kg']),
        carcassPrice: _dn(m['carcass_price']),
        slaughterFee: _dn(m['slaughter_fee']),
        salePrice: _dn(m['sale_price']),
        exitReason: (m['exit_reason'] ?? '') as String,
        purpose: (m['purpose'] ?? '') as String,
        targetWeight: _dn(m['target_weight']),
        parity: (m['parity'] as num?)?.toInt(),
        calvingDate: m['calving_date'] as String?,
        pregnant: m['pregnant'] == null ? null : (m['pregnant'] as num) == 1,
        inseminationDate: m['insemination_date'] as String?,
        milkFat: _dn(m['milk_fat']),
        milkProtein: _dn(m['milk_protein']),
      );
}

class Weighing {
  int? id;
  int animalId;
  String date; // ISO
  double kg;
  String note;

  Weighing({this.id, required this.animalId, required this.date, required this.kg, this.note = ''});

  Map<String, Object?> toMap() => {'id': id, 'animal_id': animalId, 'date': date, 'kg': kg, 'note': note};

  factory Weighing.fromMap(Map<String, Object?> m) => Weighing(
        id: m['id'] as int?,
        animalId: m['animal_id'] as int,
        date: m['date'] as String,
        kg: _d(m['kg']),
        note: (m['note'] ?? '') as String,
      );
}

class Feed {
  int? id;
  String name;
  double stockKg;
  double pricePerKg;
  String icon; // arpa | silaj | yonca | saman | cuval
  // Besin değerleri (boşsa yem tablosundaki ortalama kullanılır)
  double? dm; // kuru madde, yemin %'si
  double? cp; // ham protein, KM'nin %'si
  double? me; // metabolik enerji, MJ/kg KM
  double? ndf; // NDF, KM'nin %'si

  Feed({
    this.id,
    required this.name,
    this.stockKg = 0,
    this.pricePerKg = 0,
    this.icon = 'cuval',
    this.dm,
    this.cp,
    this.me,
    this.ndf,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'stock_kg': stockKg,
        'price_per_kg': pricePerKg,
        'icon': icon,
        'dm': dm,
        'cp': cp,
        'me': me,
        'ndf': ndf,
      };

  factory Feed.fromMap(Map<String, Object?> m) => Feed(
        id: m['id'] as int?,
        name: m['name'] as String,
        stockKg: _d(m['stock_kg']),
        pricePerKg: _d(m['price_per_kg']),
        icon: (m['icon'] ?? 'cuval') as String,
        dm: _dn(m['dm']),
        cp: _dn(m['cp']),
        me: _dn(m['me']),
        ndf: _dn(m['ndf']),
      );
}

/// Bir besleme grubunun hayvan başı günlük rasyonundaki bir kalem.
class RationItem {
  int? id;
  String groupName;
  int feedId;
  double kgPerHead;

  RationItem({this.id, required this.groupName, required this.feedId, required this.kgPerHead});

  Map<String, Object?> toMap() =>
      {'id': id, 'group_name': groupName, 'feed_id': feedId, 'kg_per_head': kgPerHead};

  factory RationItem.fromMap(Map<String, Object?> m) => RationItem(
        id: m['id'] as int?,
        groupName: m['group_name'] as String,
        feedId: m['feed_id'] as int,
        kgPerHead: _d(m['kg_per_head']),
      );
}

/// Verilen yem kaydı (gruba ya da tek hayvana). Stoktan düşülen miktar.
class FeedLog {
  int? id;
  String date; // ISO
  String groupName;
  int? animalId;
  int feedId;
  double kg;
  double cost;
  bool planned; // rasyon miktarı mı, kullanıcı değiştirdi mi

  FeedLog({
    this.id,
    required this.date,
    this.groupName = '',
    this.animalId,
    required this.feedId,
    required this.kg,
    this.cost = 0,
    this.planned = true,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'date': date,
        'group_name': groupName,
        'animal_id': animalId,
        'feed_id': feedId,
        'kg': kg,
        'cost': cost,
        'planned': planned ? 1 : 0,
      };

  factory FeedLog.fromMap(Map<String, Object?> m) => FeedLog(
        id: m['id'] as int?,
        date: m['date'] as String,
        groupName: (m['group_name'] ?? '') as String,
        animalId: m['animal_id'] as int?,
        feedId: m['feed_id'] as int,
        kg: _d(m['kg']),
        cost: _d(m['cost']),
        planned: (m['planned'] ?? 1) == 1,
      );
}

class HealthType {
  static const asi = 'asi';
  static const tedavi = 'tedavi';
  static const muayene = 'muayene';

  static String label(String s) => t(_raw(s));

  static String _raw(String s) => switch (s) {
        asi => 'Aşı',
        tedavi => 'Tedavi',
        muayene => 'Muayene',
        _ => s,
      };
}

class HealthRecord {
  int? id;
  int animalId;
  String type;
  String name; // aşı adı / veterinerin teşhisi / muayene notu
  String date; // ISO; aşı için planlanan tarih
  bool done; // aşı yapıldı mı
  bool ongoing; // tedavi sürüyor mu
  String treatment; // uygulanan tedavi (veterinerden)
  String? withdrawalEnd; // ISO
  String withdrawalType; // 'Et', 'Süt', 'Et ve süt' veya ''
  double cost;

  HealthRecord({
    this.id,
    required this.animalId,
    required this.type,
    required this.name,
    required this.date,
    this.done = false,
    this.ongoing = false,
    this.treatment = '',
    this.withdrawalEnd,
    this.withdrawalType = '',
    this.cost = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'animal_id': animalId,
        'type': type,
        'name': name,
        'date': date,
        'done': done ? 1 : 0,
        'ongoing': ongoing ? 1 : 0,
        'treatment': treatment,
        'withdrawal_end': withdrawalEnd,
        'withdrawal_type': withdrawalType,
        'cost': cost,
      };

  factory HealthRecord.fromMap(Map<String, Object?> m) => HealthRecord(
        id: m['id'] as int?,
        animalId: m['animal_id'] as int,
        type: m['type'] as String,
        name: (m['name'] ?? '') as String,
        date: m['date'] as String,
        done: (m['done'] ?? 0) == 1,
        ongoing: (m['ongoing'] ?? 0) == 1,
        treatment: (m['treatment'] ?? '') as String,
        withdrawalEnd: m['withdrawal_end'] as String?,
        withdrawalType: (m['withdrawal_type'] ?? '') as String,
        cost: _d(m['cost']),
      );
}

class Expense {
  int? id;
  int animalId;
  String category;
  double amount;
  String date;

  Expense({this.id, required this.animalId, required this.category, required this.amount, required this.date});

  Map<String, Object?> toMap() =>
      {'id': id, 'animal_id': animalId, 'category': category, 'amount': amount, 'date': date};

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
        id: m['id'] as int?,
        animalId: m['animal_id'] as int,
        category: m['category'] as String,
        amount: _d(m['amount']),
        date: m['date'] as String,
      );
}

class TaskItem {
  int? id;
  String title;
  String whenLabel; // Sabah / Öğle / Akşam / Saat / Bugün
  String time; // "HH:mm" veya '' (bildirim yok)
  String date; // ISO; tekrar eden işte başlangıç günü
  bool done; // tek seferlik iş için
  bool repeat; // her gün tekrarlanır
  String? doneDate; // tekrar eden işin en son tamamlandığı gün

  TaskItem({
    this.id,
    required this.title,
    this.whenLabel = 'Bugün',
    this.time = '',
    required this.date,
    this.done = false,
    this.repeat = false,
    this.doneDate,
  });

  bool isDoneOn(String isoDay) => repeat ? doneDate == isoDay : done;

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'when_label': whenLabel,
        'time': time,
        'date': date,
        'done': done ? 1 : 0,
        'repeat': repeat ? 1 : 0,
        'done_date': doneDate,
      };

  factory TaskItem.fromMap(Map<String, Object?> m) => TaskItem(
        id: m['id'] as int?,
        title: m['title'] as String,
        whenLabel: (m['when_label'] ?? 'Bugün') as String,
        time: (m['time'] ?? '') as String,
        date: m['date'] as String,
        done: (m['done'] ?? 0) == 1,
        repeat: (m['repeat'] ?? 0) == 1,
        doneDate: m['done_date'] as String?,
      );
}

/// Süt kaydı: tek hayvan için (animalId dolu) ya da bir grubun/ahırın toplamı (animalId boş).
class MilkRecord {
  int? id;
  String date; // ISO
  int? animalId;
  String groupName;
  String species;
  String session; // Sabah | Akşam | Günlük
  double liters;

  MilkRecord({
    this.id,
    required this.date,
    this.animalId,
    this.groupName = '',
    required this.species,
    this.session = 'Günlük',
    required this.liters,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'date': date,
        'animal_id': animalId,
        'group_name': groupName,
        'species': species,
        'session': session,
        'liters': liters,
      };

  factory MilkRecord.fromMap(Map<String, Object?> m) => MilkRecord(
        id: m['id'] as int?,
        date: m['date'] as String,
        animalId: m['animal_id'] as int?,
        groupName: (m['group_name'] ?? '') as String,
        species: (m['species'] ?? Species.sigir) as String,
        session: (m['session'] ?? 'Günlük') as String,
        liters: _d(m['liters']),
      );
}

class Purpose {
  static const besi = 'besi';
  static const sut = 'sut';
  static const damizlik = 'damizlik';

  static String label(String p) => t(_raw(p));

  static String _raw(String p) => switch (p) {
        besi => 'Besi',
        sut => 'Süt',
        damizlik => 'Damızlık',
        _ => 'Belirtilmedi',
      };
}

class FarmType {
  static const besi = 'besi';
  static const sut = 'sut';
  static const koyun = 'koyun';
  static const keci = 'keci';
  static const damizlik = 'damizlik';
  static const karma = 'karma';

  static const all = [besi, sut, koyun, keci, damizlik, karma];

  static String label(String s) => t(_raw(s));

  static String _raw(String s) => switch (s) {
        besi => 'Büyükbaş besicilik',
        sut => 'Süt sığırcılığı',
        koyun => 'Koyun yetiştiriciliği',
        keci => 'Keçi yetiştiriciliği',
        damizlik => 'Damızlık işletmesi',
        karma => 'Karma hayvancılık',
        _ => s,
      };
}


/// Üreme olayı türleri.
class ReproType {
  static const heat = 'kizginlik';
  static const insemination = 'tohumlama';
  static const check = 'gebelik_kontrol';
  static const birth = 'dogum';
  static const abortion = 'dusuk';
  static const dryOff = 'kuruya_cikma';
  // Koyun/keçide toplu koç-teke katımı: tarih = koçun katıldığı gün, result = çıkarıldığı gün ('' ise hâlâ sürüde)
  static const mating = 'koc_katimi';
  static const all = [heat, insemination, check, birth, abortion, dryOff];
  static String label(String type) => switch (type) {
        heat => t('Kızgınlık'),
        insemination => t('Tohumlama / aşım'),
        check => t('Gebelik kontrolü'),
        birth => t('Doğum'),
        abortion => t('Düşük (yavru atma)'),
        dryOff => t('Kuruya çıkarma'),
        mating => t('Koç / teke katımı'),
        _ => type,
      };
}

class ReproEvent {
  int? id;
  int animalId;
  String date;
  String type;
  String result; // kontrol: 'gebe' | 'bos'; doğum: 'canli' | 'olu'
  String sire; // boğa / sperma / koç / teke
  String technician;
  int offspring; // doğumda yavru sayısı
  String note;
  ReproEvent({
    this.id,
    required this.animalId,
    required this.date,
    required this.type,
    this.result = '',
    this.sire = '',
    this.technician = '',
    this.offspring = 0,
    this.note = '',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'animal_id': animalId,
        'date': date,
        'type': type,
        'result': result,
        'sire': sire,
        'technician': technician,
        'offspring': offspring,
        'note': note,
      };

  factory ReproEvent.fromMap(Map<String, Object?> m) => ReproEvent(
        id: m['id'] as int?,
        animalId: m['animal_id'] as int,
        date: m['date'] as String,
        type: m['type'] as String,
        result: (m['result'] ?? '') as String,
        sire: (m['sire'] ?? '') as String,
        technician: (m['technician'] ?? '') as String,
        offspring: ((m['offspring'] ?? 0) as num).toInt(),
        note: (m['note'] ?? '') as String,
      );
}

/// Tarihli fiyat: yem fiyatı (kind='feed', ref=yem kimliği) veya süt fiyatı (kind='milk', ref=tür).
/// O tarihten bir sonraki kayda kadar geçerlidir. '0000-01-01' tarihi "kayıt öncesinden beri" demektir.
class PriceEntry {
  int? id;
  String kind;
  String ref;
  String date;
  double value;
  PriceEntry({this.id, required this.kind, required this.ref, required this.date, required this.value});

  Map<String, Object?> toMap() => {'id': id, 'kind': kind, 'ref': ref, 'date': date, 'value': value};

  factory PriceEntry.fromMap(Map<String, Object?> m) => PriceEntry(
        id: m['id'] as int?,
        kind: m['kind'] as String,
        ref: (m['ref'] ?? '') as String,
        date: m['date'] as String,
        value: _d(m['value']),
      );
}

/// Rasyon değişikliği: o tarihten itibaren grubun hayvan başı günlük [kgPerHead] miktarı (0 = rasyondan çıkarıldı).
class RationChange {
  int? id;
  String date;
  String groupName;
  int feedId;
  double kgPerHead;
  RationChange({this.id, required this.date, required this.groupName, required this.feedId, required this.kgPerHead});

  Map<String, Object?> toMap() =>
      {'id': id, 'date': date, 'group_name': groupName, 'feed_id': feedId, 'kg_per_head': kgPerHead};

  factory RationChange.fromMap(Map<String, Object?> m) => RationChange(
        id: m['id'] as int?,
        date: m['date'] as String,
        groupName: (m['group_name'] ?? '') as String,
        feedId: m['feed_id'] as int,
        kgPerHead: _d(m['kg_per_head']),
      );
}

/// Hayvanın bir gruptan diğerine geçişi.
class GroupMove {
  int? id;
  int animalId;
  String date;
  String fromGroup;
  String toGroup;
  GroupMove({this.id, required this.animalId, required this.date, required this.fromGroup, required this.toGroup});

  Map<String, Object?> toMap() =>
      {'id': id, 'animal_id': animalId, 'date': date, 'from_group': fromGroup, 'to_group': toGroup};

  factory GroupMove.fromMap(Map<String, Object?> m) => GroupMove(
        id: m['id'] as int?,
        animalId: m['animal_id'] as int,
        date: m['date'] as String,
        fromGroup: (m['from_group'] ?? '') as String,
        toGroup: (m['to_group'] ?? '') as String,
      );
}
