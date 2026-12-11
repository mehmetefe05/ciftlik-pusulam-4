import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../platform/tag_scanner.dart';
import '../logic/i18n.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/nutrition.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'premium_screen.dart';
import '../logic/animal_names.dart';

/// Yeni hayvan ekleme veya mevcut hayvanı düzenleme.
class AnimalFormScreen extends StatefulWidget {
  final Animal? existing;
  const AnimalFormScreen({super.key, this.existing});

  @override
  State<AnimalFormScreen> createState() => _AnimalFormScreenState();
}

class _AnimalFormScreenState extends State<AnimalFormScreen> {
  late final TextEditingController _tag;
  late final TextEditingController _name;
  late final TextEditingController _breed;
  late final TextEditingController _weight;
  late final TextEditingController _price;
  late final TextEditingController _group;
  late final TextEditingController _mother;
  late final TextEditingController _notes;
  late final TextEditingController _target;
  late final TextEditingController _parity;
  late final TextEditingController _fat;
  late final TextEditingController _protein;
  DateTime? _calving;
  DateTime? _insemination;
  bool? _pregnant;
  late String _species;
  late String _sex;
  late String _purpose;
  late DateTime _entry;
  DateTime? _birth;
  String? _tagError;
  bool _saving = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _tag = TextEditingController(text: a?.tag ?? '');
    _name = TextEditingController(text: a?.name ?? '');
    _breed = TextEditingController(text: a?.breed ?? '');
    _weight = TextEditingController(text: a?.entryWeight == null ? '' : fmtInput(a!.entryWeight!, decimals: 1));
    _price = TextEditingController(text: a?.buyPrice == null ? '' : a!.buyPrice!.round().toString());
    _group = TextEditingController(text: a?.groupName ?? '');
    _mother = TextEditingController(text: a?.motherTag ?? '');
    _notes = TextEditingController(text: a?.notes ?? '');
    _species = a?.species ?? StoreScope.read(context).farmSpecies.first;
    _sex = a?.sex ?? 'Erkek';
    final farm = StoreScope.read(context).farmType;
    _purpose = a?.purpose ??
        switch (farm) {
          FarmType.besi => Purpose.besi,
          FarmType.sut => Purpose.sut,
          FarmType.damizlik => Purpose.damizlik,
          _ => '',
        };
    _entry = a == null ? today() : fromIso(a.entryDate);
    _birth = a?.birthDate == null ? null : fromIso(a!.birthDate!);
    _target = TextEditingController(text: a?.targetWeight == null ? '' : fmtInput(a!.targetWeight!, decimals: 1));
    _parity = TextEditingController(text: a?.parity == null ? '' : '${a!.parity}');
    _fat = TextEditingController(text: a?.milkFat == null ? '' : fmtInput(a!.milkFat!, decimals: 2));
    _protein = TextEditingController(text: a?.milkProtein == null ? '' : fmtInput(a!.milkProtein!, decimals: 2));
    _calving = a?.calvingDate == null ? null : fromIso(a!.calvingDate!);
    _insemination = a?.inseminationDate == null ? null : fromIso(a!.inseminationDate!);
    _pregnant = a?.pregnant;
  }

  @override
  void dispose() {
    for (final c in [_tag, _name, _breed, _weight, _price, _group, _mother, _notes, _target, _parity, _fat, _protein]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _female => _sex == 'Dişi';

  double? _num(TextEditingController c) {
    final v = parseNum(c.text);
    return v == null || v <= 0 ? null : v;
  }

  int? _int(TextEditingController c) {
    final v = parseNum(c.text);
    return v == null || v < 0 ? null : v.round();
  }

  Future<void> _save() async {
    final s = StoreScope.read(context);
    final tag = _tag.text.trim().toUpperCase();
    if (tag.isEmpty) {
      setState(() => _tagError = t('Küpe numarası girin.'));
      return;
    }
    if (s.tagExists(tag, exceptId: widget.existing?.id)) {
      setState(() => _tagError = t('Bu küpe numarası zaten kayıtlı.'));
      return;
    }
    if (widget.existing == null && !await ensureCanAddAnimal(context)) return;
    if (!mounted) return;
    setState(() => _saving = true);
    final group = _group.text.trim().isEmpty ? 'Grupsuz' : _group.text.trim();
    var recordMove = true;
    if (_editing && widget.existing!.groupName != group) {
      final moved = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t('Grup değişti')),
          content: Text(tf('{a} → {b}. Hayvan bugün mü taşındı, yoksa grup yanlış mı girilmişti?', {'a': widget.existing!.groupName, 'b': group})),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('Yanlış girilmişti'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('Bugün taşındı'))),
          ],
        ),
      );
      if (moved == null) {
        setState(() => _saving = false);
        return;
      }
      recordMove = moved;
    }
    if (_editing) {
      final a = widget.existing!
        ..tag = tag
        ..name = _name.text.trim()
        ..species = _species
        ..sex = _sex
        ..breed = _breed.text.trim()
        ..entryDate = toIso(_entry)
        ..birthDate = _birth == null ? null : toIso(_birth!)
        ..buyPrice = parseNum(_price.text)
        ..groupName = group
        ..motherTag = _mother.text.trim().toUpperCase()
        ..notes = _notes.text.trim()
        ..purpose = _purpose
        ..targetWeight = _num(_target)
        ..parity = _female ? _int(_parity) : null
        ..calvingDate = _female && _calving != null ? toIso(_calving!) : null
        ..pregnant = _female ? _pregnant : null
        ..inseminationDate = _female && _pregnant == true && _insemination != null ? toIso(_insemination!) : null
        ..milkFat = _female ? _num(_fat) : null
        ..milkProtein = _female ? _num(_protein) : null;
      await s.updateAnimal(a, recordMove: recordMove);
      if (mounted) Navigator.of(context).pop(a.id);
    } else {
      final id = await s.addAnimal(Animal(
        tag: tag,
        name: _name.text.trim(),
        species: _species,
        sex: _sex,
        breed: _breed.text.trim(),
        entryDate: toIso(_entry),
        birthDate: _birth == null ? null : toIso(_birth!),
        entryWeight: parseNum(_weight.text),
        buyPrice: parseNum(_price.text),
        groupName: group,
        motherTag: _mother.text.trim().toUpperCase(),
        notes: _notes.text.trim(),
        purpose: _purpose,
        targetWeight: _num(_target),
        parity: _female ? _int(_parity) : null,
        calvingDate: _female && _calving != null ? toIso(_calving!) : null,
        pregnant: _female ? _pregnant : null,
        inseminationDate: _female && _pregnant == true && _insemination != null ? toIso(_insemination!) : null,
        milkFat: _female ? _num(_fat) : null,
        milkProtein: _female ? _num(_protein) : null,
      ));
      if (mounted) {
        showSnack(context, tf('{tag} kaydedildi', {'tag': tag}));
        Navigator.of(context).pop(id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final groups = s.groups;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? t('Hayvanı Düzenle') : t('Yeni Hayvan Ekle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Field(
                  label: t('Küpe numarası *'),
                  controller: _tag,
                  hint: Region.current.tagHint,
                  upper: true,
                  error: _tagError,
                  onChanged: (_) {
                    if (_tagError != null) setState(() => _tagError = null);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ScanTagButton(
                  activeOnly: false,
                  onResult: (r) => setState(() {
                    _tag.text = r.tag;
                    _tagError = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(Region.current.tagNote, style: const TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 14),
          Field(
            label: t('Adı (isteğe bağlı)'),
            controller: _name,
            hint: t('Örn. Sarıkız'),
            suffix: IconButton(
              tooltip: t('Rastgele ad öner'),
              icon: const Icon(Icons.casino_outlined, color: C.green),
              onPressed: () {
                final s = StoreScope.read(context);
                final used = {for (final x in s.animals) x.name.trim().toLowerCase()}..remove('');
                setState(() => _name.text = randomAnimalName(_sex, avoid: used, current: _name.text.trim()));
              },
            ),
          ),
          const SizedBox(height: 16),
          Text(t('Tür'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, sp) in StoreScope.of(context).speciesChoices(_species).indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _speciesButton(sp)),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Text(t('Cinsiyet'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(
            options: [('Erkek', t('Erkek')), ('Dişi', t('Dişi'))],
            selected: _sex,
            onSelect: (v) => setState(() => _sex = v),
          ),
          const SizedBox(height: 16),
          Text(t('Üretim amacı'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(
            options: [(Purpose.besi, Purpose.label(Purpose.besi)), (Purpose.sut, Purpose.label(Purpose.sut)), (Purpose.damizlik, Purpose.label(Purpose.damizlik))],
            selected: _purpose,
            onSelect: (v) => setState(() => _purpose = v),
          ),
          if (_purpose == Purpose.sut && _sex == 'Dişi') ...[
            const SizedBox(height: 6),
            Text(t('Bu hayvan için Süt Takibi ekranından günlük süt girebilirsiniz.'), style: TextStyle(fontSize: 12, color: C.muted)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Field(label: t('Irk'), controller: _breed, hint: 'Simental', onChanged: (_) => setState(() {}))),
              const SizedBox(width: 10),
              Expanded(
                child: Field(
                  label: tf('Alış fiyatı ({cur})', {'cur': cur}),
                  controller: _price,
                  hint: t('İsteğe bağlı'),
                  number: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _breedHelper(),
          const SizedBox(height: 14),
          if (!_editing) ...[
            Field(label: t('Giriş ağırlığı (kg)'), controller: _weight, hint: t('Tartıldıysa'), number: true),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: DateField(
                  label: t('İşletmeye giriş'),
                  value: _entry,
                  firstDate: DateTime(1990),
                  lastDate: today(),
                  onChanged: (d) {
                    if (d != null) setState(() => _entry = d);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DateField(
                  label: t('Doğum tarihi'),
                  value: _birth,
                  allowEmpty: true,
                  firstDate: DateTime(1990),
                  lastDate: today(),
                  onChanged: (d) => setState(() => _birth = d),
                ),
              ),
            ],
          ),
          if (_birth != null) ...[
            const SizedBox(height: 8),
            InfoBanner(
              '${t('Yaş')}: ${ageText(toIso(_birth!)) ?? '—'}'
              '${ageClass(_species, _sex, toIso(_birth!), purpose: _purpose) == null ? '' : ' · ${t('Sınıf')}: ${ageClass(_species, _sex, toIso(_birth!), purpose: _purpose)}'}',
              kind: BannerKind.info,
              icon: Ic.calendar,
            ),
          ],
          const SizedBox(height: 14),
          Field(
            label: t('Hedef kilo (isteğe bağlı)'),
            controller: _target,
            number: true,
            hint: _defaultTargetHint(),
          ),
          if (_female) ...[
            const SizedBox(height: 18),
            _milkSection(),
          ],
          const SizedBox(height: 14),
          Field(label: t('Besleme grubu / ahır'), controller: _group, hint: t('Örn. Besi Grubu A')),
          if (groups.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in groups)
                  ActionChip(
                    label: Text(g),
                    onPressed: () => setState(() => _group.text = g),
                    backgroundColor: _group.text == g ? C.leafBg : Colors.white,
                    side: BorderSide(color: _group.text == g ? C.green : C.border),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Field(label: t('Anne küpe no (isteğe bağlı)'), controller: _mother, upper: true),
          const SizedBox(height: 14),
          Field(label: t('Notlar'), controller: _notes, hint: t('Nereden alındı, özel durumlar…'), action: TextInputAction.done),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check),
            label: Text(_editing ? t('Değişiklikleri Kaydet') : t('Hayvanı Kaydet')),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          ),
        ),
      ),
    );
  }

  String _defaultTargetHint() {
    final b = matchBreed(_species, _breed.text);
    if (b == null || !b.verified) return t('Örn. 600');
    if (_purpose == Purpose.besi) return t('Besi sonu hedef kilonuz');
    return tf('Boş bırakılırsa ergin ağırlık: {kg}', {'kg': fmtKg(_female ? b.matureF : b.matureM)});
  }

  /// Bilinen ırkları önerir ve yazılan ırkın referansla eşleşip eşleşmediğini gösterir.
  Widget _breedHelper() {
    final known = breedsOf(_species);
    final match = matchBreed(_species, _breed.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final b in known)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text(b.name, style: const TextStyle(fontSize: 12.5)),
                    onPressed: () => setState(() => _breed.text = b.name),
                    backgroundColor: match?.key == b.key ? C.leafBg : Colors.white,
                    side: BorderSide(color: match?.key == b.key ? C.green : C.border),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _breed.text.trim().isEmpty
              ? t('Irkı listeden seçerseniz yaşa göre gelişim ve süt tahmini yapılabilir.')
              : match == null
                  ? t('Bu ırk için referans veri yok (veya melez): yaşa göre değerlendirme yapılmaz, sadece gerçek kilo artışı gösterilir.')
                  : tf('Referans: {breed}', {'breed': match.name}),
          style: TextStyle(fontSize: 12, color: match == null ? C.muted : C.green, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _milkSection() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('Süt ve gebelik bilgileri'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(t('Süt tahmini için kullanılır. Bilmediklerinizi boş bırakın.'), style: const TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Field(label: t('Doğum sayısı'), controller: _parity, number: true, hint: t('Örn. 2'))),
              const SizedBox(width: 10),
              Expanded(
                child: DateField(
                  label: t('Son doğum tarihi'),
                  value: _calving,
                  allowEmpty: true,
                  firstDate: DateTime(2000),
                  lastDate: today(),
                  onChanged: (d) => setState(() => _calving = d),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(t('Gebelik durumu'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<int>(
            height: 44,
            options: [(0, t('Bilinmiyor')), (1, t('Gebe değil')), (2, t('Gebe'))],
            selected: _pregnant == null ? 0 : (_pregnant! ? 2 : 1),
            onSelect: (v) => setState(() => _pregnant = v == 0 ? null : v == 2),
          ),
          if (_pregnant == true) ...[
            const SizedBox(height: 10),
            DateField(
              label: t('Tohumlama / aşım tarihi'),
              value: _insemination,
              allowEmpty: true,
              firstDate: DateTime(2000),
              lastDate: today(),
              onChanged: (d) => setState(() => _insemination = d),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Field(label: t('Süt yağı (%)'), controller: _fat, number: true, hint: t('Boşsa ırk ort.'))),
              const SizedBox(width: 10),
              Expanded(child: Field(label: t('Süt proteini (%)'), controller: _protein, number: true, hint: t('Boşsa ırk ort.'))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _speciesButton(String sp) {
    final on = _species == sp;
    return Material(
      color: on ? C.leafBg : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: on ? C.green : C.border, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _species = sp),
        child: SizedBox(
          height: 78,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(Ic.forSpecies(sp), size: 30, color: C.green),
              const SizedBox(height: 4),
              Text(Species.label(sp), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
