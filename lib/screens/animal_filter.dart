import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/readiness.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../platform/tag_scanner.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';

/// Hayvan listelerinde ortak arama / tür / ahır / sıralama durumu.
class AnimalFilter {
  String q = '';
  final ctrl = TextEditingController();
  String? species;
  String? group;
  String sort;
  final Map<int, Readiness?> _ready = {};
  AnimalFilter({this.sort = 'tag'});

  Readiness? readiness(AppStore s, Animal a) => _ready.putIfAbsent(a.id!, () => s.readinessOf(a));

  List<Animal> apply(AppStore s, List<Animal> base) {
    final qq = q.trim().toLowerCase();
    final list = base
        .where((a) => species == null || a.species == species)
        .where((a) => group == null || a.groupName == group)
        .where((a) => qq.isEmpty || a.tag.toLowerCase().contains(qq) || a.name.toLowerCase().contains(qq))
        .toList();
    switch (sort) {
      case 'heavy':
        list.sort((a, b) => (s.lastWeight(b) ?? 0).compareTo(s.lastWeight(a) ?? 0));
      case 'ready':
        double key(Animal a) {
          final r = readiness(s, a);
          if (r == null) return 1e6 - (s.lastWeight(a) ?? 0);
          if (r.reached) return -r.percent;
          return (r.days ?? 9999).toDouble();
        }
        list.sort((a, b) => key(a).compareTo(key(b)));
      default:
        list.sort((a, b) => a.tag.compareTo(b.tag));
    }
    return list;
  }
}

String _sortLabel(String v) => switch (v) { 'heavy' => t('En ağır önce'), 'ready' => t('Hedefe en yakın'), _ => t('Küpe no') };

/// Arama kutusu, tür ve ahır çipleri, sayı satırı ve sıralama menüsü.
class AnimalFilterBar extends StatelessWidget {
  final AnimalFilter filter;
  final List<Animal> base;
  final int shown;
  final VoidCallback onChanged;
  final String? countText; // "4 hayvan · 3 seçili" gibi
  final ValueChanged<ScanResult>? onScan; // kamerayla küpe okununca
  final Widget? action; // "Görünenleri seç" gibi
  final bool autofocus;

  const AnimalFilterBar({
    super.key,
    required this.filter,
    required this.base,
    required this.shown,
    required this.onChanged,
    this.countText,
    this.onScan,
    this.action,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final speciesList = [for (final sp in Species.all) if (base.any((a) => a.species == sp)) sp];
    final groupList = {for (final a in base) a.groupName}.where((g) => g.trim().isNotEmpty).toList()..sort();
    Widget chip(String label, bool sel, VoidCallback onTap, {String? icon}) => Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: ChoiceChip(
            showCheckmark: false,
            selected: sel,
            avatar: icon == null ? null : AppIcon(icon, size: 18, color: sel ? C.cream : C.green),
            label: Text(label),
            selectedColor: C.green,
            backgroundColor: Colors.white,
            side: BorderSide(color: sel ? C.green : C.inputBorder),
            labelStyle: TextStyle(fontWeight: FontWeight.w700, color: sel ? C.cream : C.ink),
            onSelected: (_) {
              onTap();
              onChanged();
            },
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          autofocus: autofocus,
          controller: filter.ctrl,
          onChanged: (v) {
            filter.q = v;
            onChanged();
          },
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: t('Küpe no veya ad ile ara'),
            suffixIcon: ScanTagButton(onResult: (r) {
              if (onScan != null) {
                onScan!(r);
              } else {
                filter.ctrl.text = r.tag;
                filter.q = r.tag;
                onChanged();
              }
            }),
          ),
        ),
        const SizedBox(height: 8),
        if (speciesList.length > 1)
          Wrap(children: [
            chip(t('Tümü'), filter.species == null, () => filter.species = null),
            for (final sp in speciesList)
              chip('${Species.label(sp)} ${base.where((a) => a.species == sp).length}', filter.species == sp, () => filter.species = sp,
                  icon: Ic.forSpecies(sp)),
          ]),
        if (groupList.length > 1)
          Wrap(children: [
            chip(t('Tüm ahırlar'), filter.group == null, () => filter.group = null),
            for (final g in groupList) chip(g, filter.group == g, () => filter.group = g),
          ]),
        Row(
          children: [
            Expanded(child: Text(countText ?? tf('{n} hayvan', {'n': shown}), style: const TextStyle(fontSize: 13, color: C.muted))),
            if (action != null) action!,
            PopupMenuButton<String>(
              initialValue: filter.sort,
              tooltip: t('Sırala'),
              onSelected: (v) {
                filter.sort = v;
                onChanged();
              },
              itemBuilder: (_) => [
                for (final v in ['tag', 'heavy', 'ready']) PopupMenuItem(value: v, child: Text(_sortLabel(v))),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.sort, size: 18, color: C.green),
                  const SizedBox(width: 4),
                  Text(_sortLabel(filter.sort), style: const TextStyle(fontWeight: FontWeight.w700, color: C.green)),
                ]),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Listede bir hayvan satırı: figür, küpe · ad, ırk · ahır, sağda kilo ve alt satır.
class AnimalRowTile extends StatelessWidget {
  final Animal animal;
  final double? kg;
  final String? subRight;
  final Color? subRightColor;
  final bool selected;
  final bool? checked; // null: işaret kutusu yok
  final VoidCallback? onTap;

  const AnimalRowTile({
    super.key,
    required this.animal,
    this.kg,
    this.subRight,
    this.subRightColor,
    this.selected = false,
    this.checked,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = animal;
    final on = selected || checked == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: on ? C.leafBg : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: on ? C.green : C.border, width: on ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                if (checked != null) ...[
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: checked! ? C.green : Colors.white,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: checked! ? C.green : C.inputBorder, width: 2),
                    ),
                    child: checked! ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 10),
                ],
                IconTile(Ic.forSpecies(a.species), fg: C.green, bg: on ? Colors.white : C.leafBg, box: 40, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      Text([a.breed.isEmpty ? Species.label(a.species) : a.breed, a.groupName].where((x) => x.isNotEmpty).join(' · '),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: C.ink2)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(kg == null ? '—' : fmtKg(kg!), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    if (subRight != null)
                      Text(subRight!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: subRightColor ?? C.muted)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
