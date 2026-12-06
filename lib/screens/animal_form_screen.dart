import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Yeni hayvan ekleme veya mevcut hayvanı düzenleme.
class AnimalFormScreen extends StatefulWidget {
  final Animal? existing;
  const AnimalFormScreen({super.key, this.existing});

  @override
  State<AnimalFormScreen> createState() => _AnimalFormScreenState();
}

class _AnimalFormScreenState extends State<AnimalFormScreen> {
  late final TextEditingController _tag;
  late final TextEditingController _breed;
  late final TextEditingController _weight;
  late final TextEditingController _price;
  late final TextEditingController _group;
  late final TextEditingController _mother;
  late final TextEditingController _notes;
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
    _breed = TextEditingController(text: a?.breed ?? '');
    _weight = TextEditingController(text: a?.entryWeight == null ? '' : fmtInput(a!.entryWeight!, decimals: 1));
    _price = TextEditingController(text: a?.buyPrice == null ? '' : a!.buyPrice!.round().toString());
    _group = TextEditingController(text: a?.groupName ?? '');
    _mother = TextEditingController(text: a?.motherTag ?? '');
    _notes = TextEditingController(text: a?.notes ?? '');
    _species = a?.species ?? Species.sigir;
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
  }

  @override
  void dispose() {
    for (final c in [_tag, _breed, _weight, _price, _group, _mother, _notes]) {
      c.dispose();
    }
    super.dispose();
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
    setState(() => _saving = true);
    final group = _group.text.trim().isEmpty ? 'Grupsuz' : _group.text.trim();
    if (_editing) {
      final a = widget.existing!
        ..tag = tag
        ..species = _species
        ..sex = _sex
        ..breed = _breed.text.trim()
        ..entryDate = toIso(_entry)
        ..birthDate = _birth == null ? null : toIso(_birth!)
        ..buyPrice = parseNum(_price.text)
        ..groupName = group
        ..motherTag = _mother.text.trim().toUpperCase()
        ..notes = _notes.text.trim()
        ..purpose = _purpose;
      await s.updateAnimal(a);
      if (mounted) Navigator.of(context).pop(a.id);
    } else {
      final id = await s.addAnimal(Animal(
        tag: tag,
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
          Field(
            label: t('Küpe numarası *'),
            controller: _tag,
            hint: Region.current.tagHint,
            upper: true,
            error: _tagError,
            onChanged: (_) {
              if (_tagError != null) setState(() => _tagError = null);
            },
          ),
          const SizedBox(height: 6),
          Text(Region.current.tagNote, style: const TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 16),
          Text(t('Tür'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < Species.all.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _speciesButton(Species.all[i])),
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
            options: const [(Purpose.besi, Purpose.label(Purpose.besi)), (Purpose.sut, Purpose.label(Purpose.sut)), (Purpose.damizlik, Purpose.label(Purpose.damizlik))],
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
              Expanded(child: Field(label: t('Irk'), controller: _breed, hint: 'Simental')),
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
