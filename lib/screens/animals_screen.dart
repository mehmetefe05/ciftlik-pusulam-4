import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animal_detail_screen.dart';
import 'animal_form_screen.dart';

class AnimalsScreen extends StatefulWidget {
  const AnimalsScreen({super.key});

  @override
  State<AnimalsScreen> createState() => _AnimalsScreenState();
}

class _AnimalsScreenState extends State<AnimalsScreen> {
  final _query = TextEditingController();
  String _filter = 'all';
  String? _groupFilter;
  int? _justAdded;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final id = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => const AnimalFormScreen()));
    if (id != null && mounted) {
      setState(() {
        _justAdded = id;
        _filter = 'all';
        _query.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final q = _query.text.trim().toLowerCase();
    final list = s.animals.where((a) {
      final inFilter = _filter == 'arsiv' ? !a.isActive : a.isActive && (_filter == 'all' || a.species == _filter);
      final inGroup = _filter == 'arsiv' || _groupFilter == null || a.groupName == _groupFilter;
      return inFilter && inGroup && (q.isEmpty || a.tag.toLowerCase().contains(q));
    }).toList()
      ..sort((a, b) {
        if (a.id == _justAdded) return -1;
        if (b.id == _justAdded) return 1;
        return a.tag.compareTo(b.tag);
      });
    final active = s.activeAnimals.length;
    final archived = s.animals.length - active;
    final speciesPresent = Species.all.where((sp) => s.animals.any((a) => a.species == sp)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Hayvanlarım')),
            Text(tf('{a} aktif · {b} arşivde', {'a': active, 'b': archived}), style: const TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: t('Küpe no ile ara'),
                prefixIcon: const Padding(padding: EdgeInsets.all(12), child: AppIcon(Ic.search, size: 20, color: C.muted)),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: t('Aramayı temizle'),
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _query.clear()),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 58,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
              children: [
                for (final f in [
                  ('all', t('Tümü')),
                  ...speciesPresent.map((sp) => (sp, Species.label(sp))),
                  ('arsiv', t('Arşiv')),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _filter == f.$1,
                      onSelected: (_) => setState(() => _filter = f.$1),
                      labelStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _filter == f.$1 ? C.cream : C.ink2,
                      ),
                      selectedColor: C.green,
                      backgroundColor: Colors.white,
                      showCheckmark: false,
                      side: const BorderSide(color: C.border),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    ),
                  ),
              ],
            ),
          ),
          if (_filter != 'arsiv' && s.groups.length > 1)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
                children: [
                  for (final g in <String?>[null, ...s.groups])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: g == null ? null : Icon(Icons.groups_2_outlined, size: 18, color: _groupFilter == g ? C.green : C.muted),
                        label: Text(g ?? t('Tüm gruplar')),
                        selected: _groupFilter == g,
                        onSelected: (_) => setState(() => _groupFilter = g),
                        labelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _groupFilter == g ? C.green : C.ink2),
                        selectedColor: C.leafBg,
                        backgroundColor: Colors.white,
                        showCheckmark: false,
                        side: BorderSide(color: _groupFilter == g ? C.green : C.border),
                      ),
                    ),
                ],
              ),
            ),
          if (_groupFilter != null && _filter != 'arsiv')
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(tf('{g}: {n} hayvan', {'g': _groupFilter!, 'n': list.length}), style: const TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w600)),
            ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(30),
                      child: Text(
                        s.animals.isEmpty
                            ? t('Henüz hayvan eklenmedi.\nAşağıdaki butonla ilk hayvanınızı ekleyin.')
                            : t('Bu aramaya uyan hayvan yok.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: C.muted, fontSize: 15),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _AnimalRow(animal: list[i], highlight: list[i].id == _justAdded),
                  ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add, size: 24),
            label: Text(t('Yeni Hayvan Ekle')),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), elevation: 3),
          ),
        ),
      ),
    );
  }
}

class _AnimalRow extends StatelessWidget {
  final Animal animal;
  final bool highlight;
  const _AnimalRow({required this.animal, required this.highlight});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = animal;
    final w = s.lastWeight(a);
    final soon = toIso(today().add(const Duration(days: 3)));
    final vaccineDue = s.pendingVaccines.any((h) => h.animalId == a.id && h.date.compareTo(soon) <= 0);
    final withdrawal = s.withdrawalFor(a.id!);
    final tint = switch (a.species) {
      Species.koyun => const Color(0xFFEFEDE6),
      Species.keci => C.oliveBg,
      _ => C.rustBg,
    };
    return AppCard(
      padding: const EdgeInsets.all(12),
      borderColor: highlight ? C.green : C.border,
      borderWidth: highlight ? 2 : 1,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalDetailScreen(animalId: a.id!))),
      child: Row(
        children: [
          IconTile(Ic.forSpecies(a.species), fg: a.isActive ? C.rust : C.muted, bg: tint, box: 50, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.tag, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(
                  a.isActive
                      ? [
                          ageClass(a.species, a.sex, a.birthDate, purpose: a.purpose, calved: s.hasMilk(a)) ??
                              (a.breed.isEmpty ? Species.label(a.species) : a.breed),
                          ageText(a.birthDate) ?? t(a.sex),
                          a.groupName,
                        ].join(' · ')
                      : '${AnimalStatus.label(a.status)} · ${fmtIsoDate(a.exitDate)}',
                  style: const TextStyle(fontSize: 13, color: C.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(w == null ? '—' : fmtKg(w), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              if (!a.isActive) const SizedBox(height: 3),
              if (!a.isActive) Pill(AnimalStatus.label(a.status), bg: C.sand, fg: C.ink2),
              if (a.isActive && withdrawal != null) ...[const SizedBox(height: 3), Pill(t('Arınmada'), bg: C.blueBg, fg: C.blue)],
              if (a.isActive && vaccineDue) ...[const SizedBox(height: 3), Pill(t('Aşı yakın'), bg: C.redBg, fg: C.red)],
            ],
          ),
        ],
      ),
    );
  }
}
