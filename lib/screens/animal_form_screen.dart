import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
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

  Future<DateTime?> _pick(DateTime initial) => showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2000),
        lastDate: today(),
        helpText: 'Tarih seçin',
      );

  Future<void> _save() async {
    final s = StoreScope.read(context);
    final tag = _tag.text.trim().toUpperCase();
    if (tag.isEmpty) {
      setState(() => _tagError = 'Küpe numarası girin.');
      return;
    }
    if (s.tagExists(tag, exceptId: widget.existing?.id)) {
      setState(() => _tagError = 'Bu küpe numarası zaten kayıtlı.');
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
        showSnack(context, '$tag kaydedildi');
        Navigator.of(context).pop(id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final groups = s.groups;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Hayvanı Düzenle' : 'Yeni Hayvan Ekle')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          Field(
            label: 'Küpe numarası *',
            controller: _tag,
            hint: 'TR-34-0000',
            upper: true,
            error: _tagError,
            onChanged: (_) {
              if (_tagError != null) setState(() => _tagError = null);
            },
          ),
          const SizedBox(height: 6),
          const Text('Resmî küpe numarasını yazın. Uygulama resmî kayıt sisteminin yerine geçmez.',
              style: TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 16),
          const Text('Tür', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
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
          const Text('Cinsiyet', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(
            options: const [('Erkek', 'Erkek'), ('Dişi', 'Dişi')],
            selected: _sex,
            onSelect: (v) => setState(() => _sex = v),
          ),
          const SizedBox(height: 16),
          const Text('Üretim amacı', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(
            options: const [(Purpose.besi, 'Besi'), (Purpose.sut, 'Süt'), (Purpose.damizlik, 'Damızlık')],
            selected: _purpose,
            onSelect: (v) => setState(() => _purpose = v),
          ),
          if (_purpose == Purpose.sut && _sex == 'Dişi') ...[
            const SizedBox(height: 6),
            const Text('Bu hayvan için Süt Takibi ekranından günlük süt girebilirsiniz.', style: TextStyle(fontSize: 12, color: C.muted)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Field(label: 'Irk', controller: _breed, hint: 'Simental')),
              const SizedBox(width: 10),
              Expanded(
                child: Field(
                  label: 'Alış fiyatı (₺)',
                  controller: _price,
                  hint: 'İsteğe bağlı',
                  number: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!_editing) ...[
            Field(label: 'Giriş ağırlığı (kg)', controller: _weight, hint: 'Tartıldıysa', number: true),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: _DateBox(
                  label: 'İşletmeye giriş',
                  value: fmtDate(_entry),
                  onTap: () async {
                    final d = await _pick(_entry);
                    if (d != null) setState(() => _entry = d);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateBox(
                  label: 'Doğum tarihi',
                  value: _birth == null ? 'Seçin' : fmtDate(_birth!),
                  onTap: () async {
                    final d = await _pick(_birth ?? _entry);
                    if (d != null) setState(() => _birth = d);
                  },
                ),
              ),
            ],
          ),
          if (_birth != null) ...[
            const SizedBox(height: 8),
            InfoBanner(
              'Yaş: ${ageText(toIso(_birth!)) ?? '—'}'
              '${ageClass(_species, _sex, toIso(_birth!), purpose: _purpose) == null ? '' : ' · Sınıf: ${ageClass(_species, _sex, toIso(_birth!), purpose: _purpose)}'}',
              kind: BannerKind.info,
              icon: Ic.calendar,
            ),
          ],
          const SizedBox(height: 14),
          Field(label: 'Besleme grubu / ahır', controller: _group, hint: 'Örn. Besi Grubu A'),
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
          Field(label: 'Anne küpe no (isteğe bağlı)', controller: _mother, upper: true),
          const SizedBox(height: 14),
          Field(label: 'Notlar', controller: _notes, hint: 'Nereden alındı, özel durumlar…', action: TextInputAction.done),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check),
            label: Text(_editing ? 'Değişiklikleri Kaydet' : 'Hayvanı Kaydet'),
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

class _DateBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const _DateBox({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: C.inputBorder, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const AppIcon(Ic.calendar, size: 20, color: C.muted),
                  const SizedBox(width: 8),
                  Expanded(child: Text(value, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700))),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
