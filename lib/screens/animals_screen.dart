import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../platform/tag_scanner.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animal_detail_screen.dart';
import 'animal_form_screen.dart';
import 'tools_screen.dart';

class AnimalsScreen extends StatefulWidget {
  const AnimalsScreen({super.key});

  @override
  State<AnimalsScreen> createState() => _AnimalsScreenState();
}

class _AnimalsScreenState extends State<AnimalsScreen> {
  final _query = TextEditingController();
  String _filter = 'all';
  String? _groupFilter;
  bool _byGroup = false;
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
      return inFilter && inGroup && (q.isEmpty || a.tag.toLowerCase().contains(q) || a.name.toLowerCase().contains(q));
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () => showToolsSheet(context),
              icon: const Icon(Icons.checklist_rtl, size: 20),
              label: Text(t('Toplu işlem'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              style: TextButton.styleFrom(
                foregroundColor: C.green,
                backgroundColor: C.cream,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: ChoiceRow<bool>(
              height: 42,
              options: [(false, t('Liste')), (true, t('Besleme grupları'))],
              selected: _byGroup,
              onSelect: (v) => setState(() => _byGroup = v),
            ),
          ),
          if (!_byGroup)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: t('Küpe no veya ad ile ara'),
                prefixIcon: const Padding(padding: EdgeInsets.all(12), child: AppIcon(Ic.search, size: 20, color: C.muted)),
                suffixIcon: _query.text.isEmpty
                    ? ScanTagButton(
                        activeOnly: false,
                        onResult: (r) {
                          if (r.animal != null) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalDetailScreen(animalId: r.animal!.id!)));
                          } else {
                            setState(() => _query.text = r.tag);
                          }
                        },
                      )
                    : IconButton(
                        tooltip: t('Aramayı temizle'),
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _query.clear()),
                      ),
              ),
            ),
          ),
          if (_byGroup)
            Expanded(
              child: _GroupsView(
                onShowGroup: (g) => setState(() {
                  _byGroup = false;
                  _filter = 'all';
                  _groupFilter = g;
                }),
              ),
            ),
          if (!_byGroup) ...[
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
                      avatar: speciesIcons[f.$1] == null ? null : AppIcon(speciesIcons[f.$1]!, size: 18, color: _filter == f.$1 ? C.cream : C.green),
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
          if (_filter != 'arsiv' && s.groups.isNotEmpty)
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
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: a.tag),
                    if (a.name.trim().isNotEmpty)
                      TextSpan(text: '  ${a.name.trim()}', style: const TextStyle(fontWeight: FontWeight.w600, color: C.green)),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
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

/// Besleme gruplarını ayrı ayrı gösterir: hangi grupta hangi hayvanlar var, kiloları ve aylık artışları.
class _GroupsView extends StatelessWidget {
  final ValueChanged<String> onShowGroup;
  const _GroupsView({required this.onShowGroup});

  static const _palette = [C.green, C.rust, C.blue, C.olive, C.amber, C.brown, C.red];

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final groups = s.groups.where((g) => s.animalsInGroup(g).isNotEmpty).toList();
    final total = s.activeAnimals.length;
    if (groups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Text(t('Henüz aktif hayvan yok. Hayvan eklerken "Besleme grubu" yazarsanız burada gruplara ayrılır.'),
              textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 15)),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: [
        // ---- Hayvanların gruplara dağılımı
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tf('{n} aktif hayvan, {g} besleme grubunda', {'n': total, 'g': groups.length}),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              SegmentBar(
                height: 18,
                segments: [
                  for (var i = 0; i < groups.length; i++)
                    (s.animalsInGroup(groups[i]).length / (total == 0 ? 1 : total), _palette[i % _palette.length]),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < groups.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(color: _palette[i % _palette.length], borderRadius: BorderRadius.circular(3)),
                        ),
                        const SizedBox(width: 6),
                        Text('${t(groups[i])} · ${s.animalsInGroup(groups[i]).length}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.ink2)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < groups.length; i++) ...[
          _GroupCard(group: groups[i], color: _palette[i % _palette.length], onShow: () => onShowGroup(groups[i])),
          const SizedBox(height: 12),
        ],
        Text(t('Çubuk uzunluğu hayvanın son tartımını, yeşil sayı aylık ortalama kilo artışını gösterir. Hayvana dokunarak ayrıntısını açabilirsiniz.'),
            style: const TextStyle(fontSize: 12, color: C.muted)),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  final String group;
  final Color color;
  final VoidCallback onShow;
  const _GroupCard({required this.group, required this.color, required this.onShow});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final animals = s.animalsInGroup(group)..sort((a, b) => (s.lastWeight(b) ?? 0).compareTo(s.lastWeight(a) ?? 0));
    final weights = [for (final a in animals) s.lastWeight(a)].whereType<double>().toList();
    final avgW = weights.isEmpty ? null : weights.reduce((a, b) => a + b) / weights.length;
    final gains = [for (final a in animals) s.growth(a)?.monthly].whereType<double>().toList();
    final avgGain = gains.isEmpty ? null : gains.reduce((a, b) => a + b) / gains.length;
    final maxW = weights.isEmpty ? 1.0 : weights.reduce((a, b) => a > b ? a : b);
    final dayCost = s.rationCostPerHead(group) * animals.length;
    final speciesCounts = <String, int>{};
    for (final a in animals) {
      speciesCounts[a.species] = (speciesCounts[a.species] ?? 0) + 1;
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              border: Border(left: BorderSide(color: color, width: 5)),
            ),
            child: Row(
              children: [
                Icon(Icons.groups_2_outlined, color: color, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t(group), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                      Text(
                        [for (final e in speciesCounts.entries) '${e.value} ${Species.label(e.key).toLowerCase()}'].join(' · '),
                        style: const TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Text(tf('{n} baş', {'n': animals.length}), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Row(
              children: [
                Expanded(child: _mini(t('Ort. kilo'), avgW == null ? '—' : fmtKg(avgW))),
                Expanded(child: _mini(t('Ort. aylık artış'), avgGain == null ? '—' : fmtSignedKg(avgGain), valueColor: C.green)),
                Expanded(child: _mini(t('Günlük yem'), dayCost > 0 ? fmtMoney(dayCost) : '—')),
              ],
            ),
          ),
          const Divider(height: 16),
          for (final a in animals)
            InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalDetailScreen(animalId: a.id!))),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: Text(a.tag, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final w = s.lastWeight(a);
                          final frac = w == null ? 0.0 : (w / maxW).clamp(0.04, 1.0);
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              height: 18,
                              width: c.maxWidth * frac,
                              decoration: BoxDecoration(color: color.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(5)),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 104,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(s.lastWeight(a) == null ? '—' : fmtKg(s.lastWeight(a)!),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                          if (s.growth(a) != null)
                            Text(tf('{x}/ay', {'x': fmtSignedKg(s.growth(a)!.monthly)}),
                                style: const TextStyle(fontSize: 11.5, color: C.green, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: TextButton.icon(
              onPressed: onShow,
              icon: const Icon(Icons.list_alt, size: 20),
              label: Text(t('Bu grubu listede göster')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mini(String label, String value, {Color valueColor = C.ink}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: C.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: valueColor)),
        ],
      );
}
