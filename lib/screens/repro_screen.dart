import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/reproduction.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

// ====================================================================== Ortak parçalar

String reproStateLabel(ReproState s) => switch (s) {
      ReproState.pregnant => t('Gebe'),
      ReproState.inseminated => t('Tohumlandı, kontrol bekliyor'),
      ReproState.postpartum => t('Doğum sonrası dinlenmede'),
      ReproState.open => t('Boş'),
      ReproState.young => t('Henüz damızlık yaşında değil'),
    };

(Color, Color) reproStateColors(ReproState s) => switch (s) {
      ReproState.pregnant => (C.leafBg, C.green),
      ReproState.inseminated => (C.blueBg, C.blue),
      ReproState.postpartum => (C.oliveBg, C.olive),
      ReproState.open => (C.warnBg, C.warnInk),
      ReproState.young => (C.sand, C.ink2),
    };

class ReproStatePill extends StatelessWidget {
  final ReproState state;
  const ReproStatePill(this.state, {super.key});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = reproStateColors(state);
    return Pill(reproStateLabel(state), bg: bg, fg: fg);
  }
}

String _when(DateTime d) {
  final n = daysBetween(today(), d);
  final rel = n == 0 ? t('bugün') : (n > 0 ? tf('{n} gün sonra', {'n': n}) : tf('{n} gün önce', {'n': -n}));
  return '${fmtDate(d)} · $rel';
}

/// Hayvanın üreme durumunu özetleyen satırlar.
List<Widget> reproDetailRows(ReproInfo r, Animal a) => [
      if (r.insemination != null)
        KeyValueRow(t('Son tohumlama'), '${fmtDate(r.insemination!)}${r.sire.isEmpty ? '' : ' · ${r.sire}'}'),
      if (r.daysPregnant != null && (r.state == ReproState.pregnant || r.state == ReproState.inseminated))
        KeyValueRow(t('Tohumlamadan beri'), tf('{n} gün', {'n': r.daysPregnant!})),
      if (r.state == ReproState.inseminated && r.checkDue != null)
        KeyValueRow(t('Gebelik kontrolü'), r.checkDue!.isAfter(today()) ? tf('{date} tarihinden sonra', {'date': fmtDate(r.checkDue!)}) : t('Zamanı geldi'),
            valueColor: r.checkDue!.isAfter(today()) ? C.ink : C.red),
      if (r.state == ReproState.inseminated && r.nextHeat != null)
        KeyValueRow(t('Tutmazsa kızgınlık'), _when(r.nextHeat!)),
      if (r.expectedBirth != null)
        KeyValueRow(r.state == ReproState.pregnant ? t('Beklenen doğum') : t('Tutarsa doğum'), _when(r.expectedBirth!), bold: r.state == ReproState.pregnant),
      if (r.dryOff != null)
        KeyValueRow(t('Kuruya çıkarma'), r.driedOff ? t('Kuruya çıkarıldı') : _when(r.dryOff!)),
      if (r.lastBirth != null) KeyValueRow(t('Son doğum'), _when(r.lastBirth!)),
      if ((a.parity ?? 0) > 0) KeyValueRow(t('Doğum sayısı'), '${a.parity}'),
      if (r.state == ReproState.postpartum && r.readyDate != null) KeyValueRow(t('Tohumlamaya hazır'), _when(r.readyDate!)),
      if (r.state == ReproState.open && r.nextHeat != null) KeyValueRow(t('Beklenen kızgınlık'), _when(r.nextHeat!)),
      if (r.state == ReproState.open && r.daysOpen != null && r.daysOpen! > ReproConst.longOpen(a.species))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: InfoBanner(tf('Doğumdan beri {n} gündür boş. Veteriner kontrolü önerilir.', {'n': r.daysOpen!}), kind: BannerKind.warn),
        ),
    ];

/// Hayvan detayındaki "Üreme" kartı.
class ReproCard extends StatelessWidget {
  final Animal animal;
  const ReproCard({super.key, required this.animal});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final r = s.reproInfo(animal);
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalReproScreen(animalId: animal.id!))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIcon(Ic.heart, size: 26, color: C.rust),
              const SizedBox(width: 8),
              Expanded(child: Text(t('Üreme'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              ReproStatePill(r.state),
            ],
          ),
          const SizedBox(height: 6),
          ...reproDetailRows(r, animal),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => showAddReproSheet(context, animal),
                  icon: const Icon(Icons.add),
                  label: Text(t('Üreme kaydı')),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalReproScreen(animalId: animal.id!))),
                child: Text(t('Geçmiş')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ====================================================================== Hayvanın üreme geçmişi

class AnimalReproScreen extends StatelessWidget {
  final int animalId;
  const AnimalReproScreen({super.key, required this.animalId});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = s.animals.where((x) => x.id == animalId).firstOrNull;
    if (a == null) return Scaffold(appBar: AppBar(), body: Center(child: Text(t('Hayvan bulunamadı.'))));
    final r = s.reproInfo(a);
    final events = s.reproOf(a.id!)..sort((x, y) => y.date.compareTo(x.date));
    return Scaffold(
      appBar: AppBar(title: Text(tf('{tag} · Üreme', {'tag': a.tag}))),
      floatingActionButton: a.isActive
          ? FloatingActionButton.extended(
              onPressed: () => showAddReproSheet(context, a),
              icon: const Icon(Icons.add),
              label: Text(t('Üreme kaydı')),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(alignment: Alignment.centerLeft, child: ReproStatePill(r.state)),
                const SizedBox(height: 6),
                ...reproDetailRows(r, a),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionTitle(tf('Kayıtlar ({n})', {'n': events.length})),
          const SizedBox(height: 6),
          if (events.isEmpty)
            Text(t('Henüz üreme kaydı yok. Kızgınlık, tohumlama, gebelik kontrolü ve doğumları buraya girin.'),
                style: const TextStyle(color: C.muted))
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < events.length; i++) ...[
                    _EventRow(e: events[i]),
                    if (i < events.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(t('Yanlış girilen kaydı silmek için üzerine basılı tutun.'), style: const TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 8),
          Text(
            t('Tarihler türün ortalama süreleriyle hesaplanır (sığırda gebelik ~283, mandada ~310, koyun ve keçide ~150 gün; kızgınlık döngüsü ~21 gün, koyunda ~17 gün). Kesin gebelik için veteriner muayenesi gerekir.'),
            style: const TextStyle(fontSize: 11.5, color: C.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  final ReproEvent e;
  const _EventRow({required this.e});

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      if (e.type == ReproType.check) e.result == 'gebe' ? t('Gebe') : t('Boş'),
      if (e.type == ReproType.birth) ...[
        e.result == 'olu' ? t('Ölü doğum') : t('Canlı'),
        if (e.offspring > 0) tf('{n} yavru', {'n': e.offspring}),
      ],
      if (e.sire.isNotEmpty) e.sire,
      if (e.technician.isNotEmpty) e.technician,
      if (e.note.isNotEmpty) e.note,
    ];
    final icon = switch (e.type) {
      ReproType.insemination => Icons.science_outlined,
      ReproType.check => Icons.fact_check_outlined,
      ReproType.birth => Icons.child_friendly_outlined,
      ReproType.heat => Icons.local_fire_department_outlined,
      ReproType.abortion => Icons.heart_broken_outlined,
      _ => Icons.water_drop_outlined,
    };
    return InkWell(
      onLongPress: () async {
        final ok = await confirm(context,
            title: t('Kaydı sil'), message: tf('{item} silinsin mi?', {'item': '${ReproType.label(e.type)} · ${fmtIsoDate(e.date)}'}), ok: t('Sil'), danger: true);
        if (ok && context.mounted) await StoreScope.read(context).deleteRepro(e);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: C.rust),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ReproType.label(e.type), style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (details.isNotEmpty) Text(details.join(' · '), style: const TextStyle(fontSize: 12.5, color: C.muted)),
                ],
              ),
            ),
            Text(fmtIsoDate(e.date), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.ink2)),
          ],
        ),
      ),
    );
  }
}

// ====================================================================== Kayıt ekleme

Future<void> showAddReproSheet(BuildContext context, Animal a) =>
    showAppSheet(context, title: tf('{tag} · Üreme kaydı', {'tag': a.tag}), builder: (_) => _AddReproForm(animal: a));

class _AddReproForm extends StatefulWidget {
  final Animal animal;
  const _AddReproForm({required this.animal});

  @override
  State<_AddReproForm> createState() => _AddReproFormState();
}

class _AddReproFormState extends State<_AddReproForm> {
  late String _type;
  DateTime? _date = today();
  String _result = 'gebe';
  String _birth = 'canli';
  int _count = 1;
  bool _addCalves = true;
  final _sire = TextEditingController();
  final _tech = TextEditingController();
  final _note = TextEditingController();
  final _calfTags = [TextEditingController(), TextEditingController(), TextEditingController()];
  final _calfSex = ['Dişi', 'Dişi', 'Dişi'];
  String? _error;

  @override
  void initState() {
    super.initState();
    // Duruma göre en olası kayıt türü seçili gelsin
    final r = StoreScope.read(context).reproInfo(widget.animal);
    _type = switch (r.state) {
      ReproState.inseminated => ReproType.check,
      ReproState.pregnant => ReproType.birth,
      _ => ReproType.insemination,
    };
  }

  @override
  void dispose() {
    for (final c in [_sire, _tech, _note, ..._calfTags]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_date == null) {
      setState(() => _error = t('Tarihi girin.'));
      return;
    }
    final s = StoreScope.read(context);
    final calves = <(String, String)>[];
    if (_type == ReproType.birth && _birth == 'canli' && _addCalves) {
      for (var i = 0; i < _count; i++) {
        final tag = _calfTags[i].text.trim().toUpperCase();
        if (tag.isEmpty) {
          setState(() => _error = t('Yavruların küpe numarasını girin ya da "Yavruları hayvan olarak ekle"yi kapatın.'));
          return;
        }
        if (s.animals.any((x) => x.tag == tag)) {
          setState(() => _error = tf('{tag} küpe numarası zaten kayıtlı.', {'tag': tag}));
          return;
        }
        calves.add((tag, _calfSex[i]));
      }
    }
    await s.addRepro(
      ReproEvent(
        animalId: widget.animal.id!,
        date: toIso(_date!),
        type: _type,
        result: _type == ReproType.check ? _result : (_type == ReproType.birth ? _birth : ''),
        sire: _type == ReproType.insemination ? _sire.text.trim() : '',
        technician: _type == ReproType.insemination ? _tech.text.trim() : '',
        offspring: _type == ReproType.birth ? _count : 0,
        note: _note.text.trim(),
      ),
      calves: calves,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    showSnack(context, calves.isEmpty ? t('Üreme kaydı eklendi') : tf('Üreme kaydı eklendi, {n} yavru Hayvanlarım\'a eklendi', {'n': calves.length}));
  }

  @override
  Widget build(BuildContext context) {
    final sp = widget.animal.species;
    final young = switch (sp) { 'sigir' => t('Buzağı'), 'manda' => t('Malak'), 'koyun' => t('Kuzu'), _ => t('Oğlak') };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(t('Kayıt türü'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final ty in ReproType.all)
              ChoiceChip(
                label: Text(ReproType.label(ty)),
                selected: _type == ty,
                showCheckmark: false,
                selectedColor: C.leafBg,
                backgroundColor: Colors.white,
                side: BorderSide(color: _type == ty ? C.green : C.border),
                onSelected: (_) => setState(() {
                  _type = ty;
                  _error = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        DateField(label: t('Tarih'), value: _date, lastDate: today(), firstDate: DateTime(2000), onChanged: (d) => setState(() => _date = d)),
        if (_type == ReproType.insemination) ...[
          const SizedBox(height: 12),
          Field(label: t('Boğa / sperma / koç / teke'), controller: _sire, hint: t('Örn. sperma kodu veya boğa adı')),
          const SizedBox(height: 12),
          Field(label: t('Tohumlayan (isteğe bağlı)'), controller: _tech, hint: t('Veteriner, teknisyen veya doğal aşım')),
        ],
        if (_type == ReproType.check) ...[
          const SizedBox(height: 12),
          Text(t('Sonuç'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(
            options: [('gebe', t('Gebe')), ('bos', t('Boş'))],
            selected: _result,
            onSelect: (v) => setState(() => _result = v),
          ),
        ],
        if (_type == ReproType.birth) ...[
          const SizedBox(height: 12),
          ChoiceRow<String>(
            options: [('canli', t('Canlı doğum')), ('olu', t('Ölü doğum'))],
            selected: _birth,
            onSelect: (v) => setState(() => _birth = v),
          ),
          const SizedBox(height: 12),
          Text(tf('{young} sayısı', {'young': young}), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<int>(
            options: const [(1, '1'), (2, '2'), (3, '3')],
            selected: _count,
            onSelect: (v) => setState(() => _count = v),
          ),
          if (_birth == 'canli') ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _addCalves,
              onChanged: (v) => setState(() => _addCalves = v),
              title: Text(tf('{young} Hayvanlarım\'a eklensin', {'young': young}), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(t('Doğum tarihi, anne küpesi, ırk ve grup otomatik dolar.')),
            ),
            if (_addCalves)
              for (var i = 0; i < _count; i++) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(flex: 3, child: Field(label: tf('{n}. yavru küpe no', {'n': i + 1}), controller: _calfTags[i], upper: true)),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ChoiceRow<String>(
                        options: [('Dişi', t('Dişi')), ('Erkek', t('Erkek'))],
                        selected: _calfSex[i],
                        onSelect: (v) => setState(() => _calfSex[i] = v),
                      ),
                    ),
                  ],
                ),
              ],
          ],
        ],
        const SizedBox(height: 12),
        Field(label: t('Not (isteğe bağlı)'), controller: _note),
        if (_error != null) ...[
          const SizedBox(height: 10),
          InfoBanner(_error!, kind: BannerKind.warn),
        ],
        const SizedBox(height: 14),
        FilledButton(onPressed: _save, child: Text(t('Kaydet'))),
      ],
    );
  }
}

// ====================================================================== Sürü üreme özeti

class ReproHerdScreen extends StatefulWidget {
  const ReproHerdScreen({super.key});

  @override
  State<ReproHerdScreen> createState() => _ReproHerdScreenState();
}

class _ReproHerdScreenState extends State<ReproHerdScreen> {
  String? _species;

  Future<void> _pickAnimal(BuildContext context, List<Animal> females) async {
    final a = await showAppSheet<Animal>(
      context,
      title: t('Hangi hayvan?'),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final f in females)
            ListTile(
              leading: AppIcon(_spIcon(f.species), size: 26, color: C.green),
              title: Text(f.tag, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(reproStateLabel(StoreScope.read(ctx).reproInfo(f).state)),
              onTap: () => Navigator.of(ctx).pop(f),
            ),
        ],
      ),
    );
    if (a != null && context.mounted) await showAddReproSheet(context, a);
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final speciesList = {for (final a in s.breedingFemales) a.species}.toList();
    if (_species != null && !speciesList.contains(_species)) _species = null;
    final females = s.breedingFemales.where((a) => _species == null || a.species == _species).toList();
    final infos = {for (final a in females) a: s.reproInfo(a)};
    int count(ReproState st) => infos.values.where((r) => r.state == st).length;
    final now = today();
    final rate = s.pregnancyCheckRate();

    List<(Animal, DateTime, String)> rows(bool Function(ReproInfo) test, DateTime Function(ReproInfo) date, String Function(ReproInfo) note) {
      final out = [
        for (final e in infos.entries)
          if (test(e.value)) (e.key, date(e.value), note(e.value)),
      ]..sort((x, y) => x.$2.compareTo(y.$2));
      return out;
    }

    final births = rows((r) => r.state == ReproState.pregnant && r.expectedBirth != null && daysBetween(now, r.expectedBirth!) <= 30,
        (r) => r.expectedBirth!, (r) => t('Beklenen doğum'));
    final checks = rows((r) => r.state == ReproState.inseminated && r.checkDue != null && daysBetween(now, r.checkDue!) <= 7,
        (r) => r.checkDue!, (r) => tf('Tohumlama {date}', {'date': fmtDate(r.insemination!)}));
    final heats = rows((r) => r.nextHeat != null && daysBetween(now, r.nextHeat!) <= 5 && r.state != ReproState.pregnant,
        (r) => r.nextHeat!, (r) => r.state == ReproState.inseminated ? t('Tutmadıysa kızgınlık') : t('Beklenen kızgınlık'));
    final dry = rows((r) => r.dryOff != null && !r.driedOff && daysBetween(now, r.dryOff!) <= 14, (r) => r.dryOff!, (r) => t('Kuruya çıkarma'));
    final ready = rows((r) => r.state == ReproState.open, (r) => r.lastBirth ?? now,
        (r) => r.daysOpen == null ? t('Tohumlanabilir') : tf('Doğumdan beri {n} gün', {'n': r.daysOpen!}));

    return Scaffold(
      appBar: AppBar(title: Text(t('Üreme Takibi'))),
      floatingActionButton: females.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _pickAnimal(context, females),
              icon: const Icon(Icons.add),
              label: Text(t('Üreme kaydı')),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
        children: [
          if (speciesList.length > 1) ...[
            ChoiceRow<String?>(
              height: 42,
              options: [(null, t('Tümü')), for (final sp in speciesList) (sp, Species.label(sp))],
              selected: _species,
              onSelect: (v) => setState(() => _species = v),
            ),
            const SizedBox(height: 12),
          ],
          if (females.isEmpty)
            Text(t('Aktif dişi hayvan yok. Dişi hayvanlar eklendiğinde üreme durumu burada görünür.'), style: const TextStyle(color: C.muted))
          else ...[
            Row(
              children: [
                Expanded(child: _count(t('Gebe'), count(ReproState.pregnant), ReproState.pregnant)),
                const SizedBox(width: 8),
                Expanded(child: _count(t('Tohumlandı'), count(ReproState.inseminated), ReproState.inseminated)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _count(t('Doğum sonrası'), count(ReproState.postpartum), ReproState.postpartum)),
                const SizedBox(width: 8),
                Expanded(child: _count(t('Boş'), count(ReproState.open), ReproState.open)),
              ],
            ),
            if (count(ReproState.young) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(tf('{n} dişi henüz damızlık yaşında değil.', {'n': count(ReproState.young)}),
                    style: const TextStyle(fontSize: 12.5, color: C.muted)),
              ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('Gebelik oranı (son 12 ay)'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  if (rate == null)
                    Text(t('Gebelik kontrolü kaydı girildikçe hesaplanır.'), style: const TextStyle(fontSize: 12.5, color: C.muted))
                  else ...[
                    Bar(fraction: rate, color: C.green),
                    const SizedBox(height: 4),
                    Text(tf('Kontrol edilenlerin %{n}\'i gebe çıktı.', {'n': fmtNum(rate * 100)}),
                        style: const TextStyle(fontSize: 12.5, color: C.ink2, fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
            _section(context, t('Yaklaşan doğumlar (30 gün)'), births),
            _section(context, t('Gebelik kontrolü zamanı'), checks),
            _section(context, t('Kuruya çıkarılacaklar'), dry),
            _section(context, t('Beklenen kızgınlıklar (5 gün)'), heats),
            _section(context, t('Boş olanlar'), ready),
          ],
        ],
      ),
    );
  }

  Widget _count(String label, int n, ReproState st) {
    final (bg, fg) = reproStateColors(st);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$n', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: fg)),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<(Animal, DateTime, String)> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(tf('{title} · {n}', {'title': title, 'n': rows.length})),
          const SizedBox(height: 6),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Column(
              children: [
                for (final r in rows)
                  ListTile(
                    dense: true,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalReproScreen(animalId: r.$1.id!))),
                    leading: AppIcon(_spIcon(r.$1.species), size: 26, color: C.green),
                    title: Text(r.$1.tag, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    subtitle: Text(r.$3, style: const TextStyle(fontSize: 12)),
                    trailing: Text(_when(r.$2), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.ink2)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _spIcon(String sp) => switch (sp) { 'koyun' => Ic.sheep, 'keci' => Ic.goat, _ => Ic.cow };
