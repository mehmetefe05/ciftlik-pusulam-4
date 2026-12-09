// Hızlı kayıt: ana ekrandaki "Hızlı kayıt" düğmesinden en sık işlemlere tek dokunuşla ulaşma.
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/reproduction.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animal_filter.dart';
import 'animal_form_screen.dart';
import 'feed_screen.dart';
import 'health_screen.dart';
import 'milk_screen.dart';
import 'premium_screen.dart';
import 'repro_screen.dart';
import 'tools_screen.dart';
import 'voice_entry.dart';

Future<void> showQuickEntry(BuildContext context) => showAppSheet<void>(
      context,
      title: t('Hızlı kayıt'),
      builder: (ctx) {
        final s = StoreScope.read(context);
        void close(Future<void> Function() next) {
          Navigator.of(ctx).pop();
          next();
        }

        void push(Widget w) => close(() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w)));
        final items = <(String, String, Color, Color, VoidCallback)>[
          if (voiceEntryAvailable) (Ic.mic, t('Sesle kayıt'), C.green, C.leafBg, () => close(() => startVoiceEntry(context))),
          (Ic.scale, t('Tartım'), C.blue, C.blueBg, () => close(() => _quickWeigh(context))),
          (Ic.scale, t('Toplu tartım'), C.blue, C.blueBg, () => push(const BulkWeighScreen())),
          (Ic.syringe, t('Sağlık / aşı'), C.red, C.redBg, () => close(() => showHealthForm(context))),
          if (s.showMilkModule) (Ic.milk, t('Süt'), C.blue, C.blueBg, () => push(const MilkScreen())),
          (Ic.sack, t('Yemleme'), C.brown, C.brownBg, () => push(const FeedScreen())),
          (Ic.sack, t('Yem stoğu ekle'), C.brown, C.brownBg, () => close(() => showAddStock(context))),
          if (s.breedingFemales.isNotEmpty) (Ic.heart, t('Üreme kaydı'), C.rust, C.rustBg, () => close(() => _quickRepro(context))),
          (Ic.cow, t('Yeni hayvan'), C.green, C.leafBg, () => close(() async {
                if (!await ensureCanAddAnimal(context) || !context.mounted) return;
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AnimalFormScreen()));
              })),
        ];
        return GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 8,
          childAspectRatio: 0.78,
          children: [
            for (final (icon, label, fg, bg, onTap) in items)
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconTile(icon, fg: fg, bg: bg, box: 52, size: 30),
                    const SizedBox(height: 6),
                    Text(label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.15)),
                  ],
                ),
              ),
          ],
        );
      },
    );

/// Küpe veya adla arayıp hayvan seçtirir.
Future<Animal?> pickAnimal(BuildContext context, {bool Function(Animal)? filter, String? title, bool readySort = false}) => showAppSheet<Animal>(
      context,
      title: title ?? t('Hayvan seçin'),
      builder: (_) => _AnimalPicker(filter: filter, readySort: readySort),
    );

class _AnimalPicker extends StatefulWidget {
  final bool Function(Animal)? filter;
  final bool readySort;
  const _AnimalPicker({this.filter, this.readySort = false});

  @override
  State<_AnimalPicker> createState() => _AnimalPickerState();
}

class _AnimalPickerState extends State<_AnimalPicker> {
  late final _f = AnimalFilter(sort: widget.readySort ? 'ready' : 'tag');

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final base = s.activeAnimals.where((a) => widget.filter == null || widget.filter!(a)).toList();
    final list = _f.apply(s, base);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimalFilterBar(
          filter: _f,
          base: base,
          shown: list.length,
          onChanged: () => setState(() {}),
          onScan: (r) {
            if (r.animal != null && base.any((a) => a.id == r.animal!.id)) {
              Navigator.of(context).pop(r.animal);
            } else {
              setState(() {
                _f.ctrl.text = r.tag;
                _f.q = r.tag;
              });
            }
          },
        ),
        if (list.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(t('Hayvan bulunamadı.'), textAlign: TextAlign.center, style: const TextStyle(color: C.muted))),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.45),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final a in list.take(300))
                Builder(builder: (_) {
                  final r = _f.readiness(s, a);
                  return AnimalRowTile(
                    animal: a,
                    kg: s.lastWeight(a),
                    subRight: r == null ? null : (r.reached ? t('hedefte') : r.text),
                    subRightColor: r == null ? null : (r.reached ? C.green : C.amber),
                    onTap: () => Navigator.of(context).pop(a),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _quickWeigh(BuildContext context) async {
  final a = await pickAnimal(context, title: t('Kimi tarttınız?'));
  if (a == null || !context.mounted) return;
  await showAppSheet<void>(context, title: tf('{tag} tartımı', {'tag': a.label}), builder: (_) => _QuickWeighForm(animal: a));
}

class _QuickWeighForm extends StatefulWidget {
  final Animal animal;
  const _QuickWeighForm({required this.animal});

  @override
  State<_QuickWeighForm> createState() => _QuickWeighFormState();
}

class _QuickWeighFormState extends State<_QuickWeighForm> {
  final _kg = TextEditingController();
  DateTime _date = today();

  @override
  void dispose() {
    _kg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final last = s.lastWeight(widget.animal);
    final kg = parseNum(_kg.text);
    final odd = kg != null && last != null && last > 0 && ((kg - last) / last).abs() > 0.3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (last != null) Text(tf('Son tartım: {kg}', {'kg': fmtKg(last)}), style: const TextStyle(color: C.muted)),
        const SizedBox(height: 8),
        Field(label: t('Kilo (kg)'), controller: _kg, number: true, onChanged: (_) => setState(() {})),
        if (odd) ...[
          const SizedBox(height: 6),
          Text(t('Son tartımdan çok farklı, kontrol edin'), style: const TextStyle(color: C.warnInk, fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 10),
        DateField(label: t('Tarih'), value: _date, lastDate: today(), onChanged: (d) => setState(() => _date = d ?? _date)),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: kg == null || kg <= 0
              ? null
              : () async {
                  await s.addWeighing(widget.animal.id!, toIso(_date), kg);
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  showSnack(context, tf('{tag}: {kg} kaydedildi', {'tag': widget.animal.label, 'kg': fmtKg(kg)}));
                },
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(t('Kaydet')),
        ),
      ],
    );
  }
}

Future<void> _quickRepro(BuildContext context) async {
  final s = StoreScope.read(context);
  final a = await pickAnimal(context, title: t('Hangi dişi?'), filter: s.canBreed);
  if (a == null || !context.mounted) return;
  await showAddReproSheet(context, a);
}
