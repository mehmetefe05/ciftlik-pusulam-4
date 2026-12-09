import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/format.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final vaccines = s.pendingVaccines;
    final treatments = s.ongoingTreatments;
    final withdrawals = s.activeWithdrawals;
    final history = s.health.where((h) => (h.type == HealthType.asi && h.done) || (h.type != HealthType.asi && !h.ongoing)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final tabs = [
      (vaccines.length, t('Aşı bekleyen'), C.amber),
      (treatments.length, t('Tedavide'), C.red),
      (withdrawals.length, t('İlaç arınma'), C.blue),
      (history.length, t('Geçmiş'), C.ink2),
    ];
    final List<HealthRecord> current = switch (_tab) {
      0 => vaccines,
      1 => treatments,
      2 => withdrawals,
      _ => history.take(40).toList(),
    };

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Sağlık & Aşı')),
            Text(t('Veteriner kayıtları'), style: TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    selected: _tab == i,
                    button: true,
                    child: Material(
                      color: _tab == i ? Colors.white : const Color(0xFFF0EADC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: _tab == i ? C.green : C.border, width: 2),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _tab = i),
                        child: SizedBox(
                          height: 76,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('${tabs[i].$1}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: tabs[i].$3)),
                              Text(tabs[i].$2,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: C.ink2, height: 1.15)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (_tab == 2)
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: InfoBanner(
                t('İlaç arınma süresi bitmeden bu hayvanların eti kesime, sütü satışa gönderilmemeli. Süreyi veterinerinizin ve ilaç prospektüsünün belirttiği şekilde girin.'),
                
              ),
            ),
          if (current.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Text(t('Bu listede kayıt yok.'), textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 15)),
            ),
          for (final h in current)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: HealthRow(record: h, showTag: true, withdrawalView: _tab == 2),
            ),
          const SizedBox(height: 6),
          Text(t('Uygulama teşhis koymaz, ilaç veya doz önermez. Kayıtlar veterinerinizin verdiği bilgilere göre tutulur.'),
              style: TextStyle(fontSize: 12, color: C.muted)),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: s.activeAnimals.isEmpty ? null : () => showHealthForm(context),
            icon: const Icon(Icons.add),
            label: Text(t('Sağlık Kaydı Ekle')),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), elevation: 3),
          ),
        ),
      ),
    );
  }
}

class HealthRow extends StatelessWidget {
  final HealthRecord record;
  final bool showTag;
  final bool withdrawalView;
  const HealthRow({super.key, required this.record, this.showTag = true, this.withdrawalView = false});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final h = record;
    final an = s.animalById(h.animalId);
    final tag = an?.label ?? '—';

    if (withdrawalView && h.withdrawalEnd != null) {
      final left = daysBetween(today(), fromIso(h.withdrawalEnd!));
      return AppCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: C.redBg, borderRadius: BorderRadius.circular(14)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$left', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.red, height: 1)),
                  Text(t('gün'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.red)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    if (an != null) ...[AppIcon(Ic.forSpecies(an.species), size: 18, color: C.green), const SizedBox(width: 6)],
                    Flexible(child: Text(tag, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
                  ]),
                  Text(tf('{name} · {type} yasağı', {'name': h.name, 'type': t(h.withdrawalType)}), style: const TextStyle(fontSize: 13, color: C.muted)),
                  Text(tf('Bitiş: {date}', {'date': fmtIsoDate(h.withdrawalEnd)}), style: const TextStyle(fontSize: 13, color: C.muted)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final isVaccine = h.type == HealthType.asi;
    final pending = isVaccine && !h.done;
    final ongoing = h.type == HealthType.tedavi && h.ongoing;
    final tint = pending ? C.warnBg : (ongoing ? C.redBg : C.leafBg);
    final fg = pending ? C.amber : (ongoing ? C.red : C.green);
    final subtitle = <String>[
      if (showTag) tag,
      isVaccine ? (h.done ? tf('{date} yapıldı', {'date': fmtIsoDate(h.date)}) : relativeDay(h.date)) : fmtIsoDate(h.date),
      if (h.cost > 0) fmtMoney(h.cost),
    ].join(' · ');

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(isVaccine ? Ic.syringe : Ic.heart, fg: fg, bg: tint, box: 44, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isVaccine ? h.name : '${HealthType.label(h.type)}: ${h.name}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    Text(subtitle, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                  ],
                ),
              ),
              if (pending)
                FilledButton(
                  onPressed: () async {
                    h
                      ..done = true
                      ..date = toIso(today());
                    await s.updateHealth(h);
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size(90, 46)),
                  child: Text(t('Yapıldı')),
                ),
              if (isVaccine && h.done) Icon(Icons.check_circle, color: C.green, semanticLabel: t('Yapıldı')),
              if (h.type == HealthType.tedavi) Pill(ongoing ? t('Sürüyor') : t('İyileşti'), bg: ongoing ? C.redBg : C.leafBg, fg: ongoing ? C.red : C.green),
            ],
          ),
          if (h.treatment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(tf('Uygulanan: {x}', {'x': h.treatment}), style: const TextStyle(fontSize: 13, color: C.ink2)),
          ],
          if (h.withdrawalEnd != null) ...[
            const SizedBox(height: 4),
            Text(tf('Arınma ({type}): {date} tarihine kadar', {'type': t(h.withdrawalType), 'date': fmtIsoDate(h.withdrawalEnd)}),
                style: const TextStyle(fontSize: 12.5, color: C.blue, fontWeight: FontWeight.w600)),
          ],
          if (ongoing) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () async {
                  h.ongoing = false;
                  await s.updateHealth(h);
                },
                child: Text(t('İyileşti olarak işaretle')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> showHealthForm(BuildContext context, {Animal? presetAnimal}) {
  return showAppSheet<void>(context, title: t('Yeni Sağlık Kaydı'), builder: (_) => _HealthForm(presetAnimal: presetAnimal));
}

class _HealthForm extends StatefulWidget {
  final Animal? presetAnimal;
  const _HealthForm({this.presetAnimal});

  @override
  State<_HealthForm> createState() => _HealthFormState();
}

class _HealthFormState extends State<_HealthForm> {
  String _type = HealthType.asi;
  int? _animalId;
  final _name = TextEditingController();
  final _treatment = TextEditingController();
  final _days = TextEditingController();
  final _cost = TextEditingController();
  String _withdrawalType = '';
  DateTime _date = today();
  String? _error;

  @override
  void initState() {
    super.initState();
    _animalId = widget.presetAnimal?.id;
  }

  @override
  void dispose() {
    for (final c in [_name, _treatment, _days, _cost]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final s = StoreScope.read(context);
    if (_animalId == null) {
      setState(() => _error = t('Hayvanı seçin.'));
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = _type == HealthType.asi ? t('Aşı adını yazın.') : t('Veterinerin teşhisini/notunu yazın.'));
      return;
    }
    final days = parseNum(_days.text)?.round() ?? 0;
    final hasWithdrawal = _type != HealthType.asi && _withdrawalType.isNotEmpty && days > 0;
    await s.addHealth(HealthRecord(
      animalId: _animalId!,
      type: _type,
      name: _name.text.trim(),
      date: toIso(_date),
      done: false,
      ongoing: _type == HealthType.tedavi,
      treatment: _treatment.text.trim(),
      withdrawalEnd: hasWithdrawal ? toIso(_date.add(Duration(days: days))) : null,
      withdrawalType: hasWithdrawal ? _withdrawalType : '',
      cost: parseNum(_cost.text) ?? 0.0,
    ));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final animals = s.activeAnimals;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceRow<String>(
          options: [(HealthType.asi, HealthType.label(HealthType.asi)), (HealthType.tedavi, HealthType.label(HealthType.tedavi)), (HealthType.muayene, HealthType.label(HealthType.muayene))],
          selected: _type,
          onSelect: (v) => setState(() => _type = v),
        ),
        const SizedBox(height: 12),
        if (widget.presetAnimal == null) ...[
          Text(t('Hayvan'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            value: _animalId,
            isExpanded: true,
            hint: Text(t('Küpe no seçin')),
            items: [
              for (final a in animals)
                DropdownMenuItem(
                  value: a.id,
                  child: Row(children: [
                    AppIcon(Ic.forSpecies(a.species), size: 20, color: C.green),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${a.label} · ${a.breed.isEmpty ? Species.label(a.species) : a.breed}', overflow: TextOverflow.ellipsis)),
                  ]),
                ),
            ],
            onChanged: (v) => setState(() => _animalId = v),
          ),
          const SizedBox(height: 12),
        ],
        Field(
          label: _type == HealthType.asi ? t('Aşı adı') : (_type == HealthType.tedavi ? t('Veterinerin teşhisi') : t('Muayene notu')),
          controller: _name,
          hint: _type == HealthType.asi ? t('Şap aşısı') : '',
        ),
        const SizedBox(height: 12),
        DateField(
          label: _type == HealthType.asi ? t('Aşı tarihi') : t('Tarih'),
          value: _date,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          onChanged: (d) {
            if (d != null) setState(() => _date = d);
          },
        ),
        if (_type != HealthType.asi) ...[
          const SizedBox(height: 12),
          Field(label: t('Uygulanan tedavi (veterinerden)'), controller: _treatment),
          const SizedBox(height: 12),
          Text(t('İlaç arınma süresi'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(
            options: [('', t('Yok')), ('Et', t('Et')), ('Süt', t('Süt')), ('Et ve süt', t('Et + süt'))],
            selected: _withdrawalType,
            height: 44,
            onSelect: (v) => setState(() => _withdrawalType = v),
          ),
          if (_withdrawalType.isNotEmpty) ...[
            const SizedBox(height: 10),
            Field(label: t('Kaç gün? (veterinerin söylediği)'), controller: _days, number: true, hint: t('Örn. 7')),
          ],
        ],
        const SizedBox(height: 12),
        Field(label: tf('Masraf ({cur}, isteğe bağlı)', {'cur': cur}), controller: _cost, number: true),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: C.red, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 14),
        FilledButton(onPressed: _save, child: Text(t('Kaydet'))),
      ],
    );
  }
}
