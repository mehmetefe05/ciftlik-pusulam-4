import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animal_form_screen.dart';
import 'health_screen.dart';
import 'milk_screen.dart';
import 'slaughter_screen.dart';
import 'weight_screen.dart';

class AnimalDetailScreen extends StatefulWidget {
  final int animalId;
  const AnimalDetailScreen({super.key, required this.animalId});

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = s.animalById(widget.animalId);
    if (a == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Hayvan bulunamadı.')));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hayvan Detayı'),
        actions: [
          IconButton(
            tooltip: 'Düzenle',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalFormScreen(existing: a))),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
        children: [
          _IdentityCard(animal: a),
          const SizedBox(height: 12),
          if (!a.isActive) ...[_ExitResult(animal: a), const SizedBox(height: 12)],
          _Tabs(selected: _tab, onSelect: (i) => setState(() => _tab = i)),
          const SizedBox(height: 12),
          switch (_tab) {
            1 => _WeightTab(animal: a),
            2 => _HealthTab(animal: a),
            3 => _ProfitTab(animal: a),
            _ => _GeneralTab(animal: a),
          },
        ],
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  final Animal animal;
  const _IdentityCard({required this.animal});

  @override
  Widget build(BuildContext context) {
    final a = animal;
    final s = StoreScope.of(context);
    final at = ageText(a.birthDate);
    final age = at == null ? '' : ' · $at';
    final cls = ageClass(a.species, a.sex, a.birthDate, purpose: a.purpose, calved: s.hasMilk(a));
    final statusText = a.isActive ? a.groupName : 'Arşiv · ${AnimalStatus.label(a.status)}';
    return AppCard(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Container(
            width: 124,
            height: 100,
            color: C.leafBg,
            child: Species.isLarge(a.species)
                ? SvgPicture.string(calfSvg, fit: BoxFit.cover, semanticsLabel: 'Büyükbaş hayvan çizimi')
                : Center(child: AppIcon(Ic.forSpecies(a.species), size: 56, color: C.green, stroke: 1.5)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(a.tag, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                      if (cls != null) ...[const SizedBox(width: 6), Pill(cls, bg: C.rustBg, fg: C.rust)],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${a.breed.isEmpty ? Species.label(a.species) : a.breed} · ${a.sex}$age',
                      style: const TextStyle(fontSize: 13, color: C.muted)),
                  const SizedBox(height: 6),
                  Pill(statusText, bg: a.isActive ? C.leafBg : C.sand, fg: a.isActive ? C.green : C.ink2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _Tabs({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const tabs = [
      ('Genel', Ic.doc, C.ink2),
      ('Kilo', Ic.scale, C.blue),
      ('Sağlık', Ic.syringe, C.red),
      ('Kârlılık', Ic.coins, C.olive),
    ];
    return Row(
      children: [
        for (var i = 0; i < tabs.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              selected: selected == i,
              button: true,
              child: Material(
                color: selected == i ? C.green : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: selected == i ? C.green : C.border),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(i),
                  child: SizedBox(
                    height: 60,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(tabs[i].$2, size: 20, color: selected == i ? C.cream : tabs[i].$3, stroke: 1.9),
                        const SizedBox(height: 3),
                        Text(tabs[i].$1,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected == i ? C.cream : C.ink2)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ Genel
class _GeneralTab extends StatelessWidget {
  final Animal animal;
  const _GeneralTab({required this.animal});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = animal;
    final w = s.lastWeight(a);
    final g = s.growth(a);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _grid([
          StatTile(label: 'Canlı ağırlık', value: w == null ? '—' : fmtKg(w), icon: Ic.scale, iconColor: C.blue),
          StatTile(
            label: 'Günlük artış',
            value: g == null ? '—' : '${fmtNum(g.daily, decimals: 2)} kg',
            valueColor: C.green,
            icon: Ic.trendUp,
          ),
          StatTile(label: 'İşletmeye giriş', value: fmtIsoDate(a.entryDate), valueSize: 16, icon: Ic.calendar, iconColor: C.red),
          StatTile(label: 'Çiftlikte', value: '${s.daysOnFarm(a)} gün', valueSize: 16, icon: Ic.flag, iconColor: C.amber),
          StatTile(label: 'Giriş ağırlığı', value: a.entryWeight == null ? '—' : fmtKg(a.entryWeight!), valueSize: 16),
          StatTile(label: 'Anne küpe no', value: a.motherTag.isEmpty ? '—' : a.motherTag, valueSize: 16),
          StatTile(
            label: 'Yaş',
            value: ageText(a.birthDate) ?? 'Doğum tarihi yok',
            valueSize: 16,
            icon: Ic.calendar,
            iconColor: C.olive,
          ),
          StatTile(
            label: 'Yaş sınıfı · amaç',
            value: '${ageClass(a.species, a.sex, a.birthDate, purpose: a.purpose, calved: s.hasMilk(a)) ?? '—'} · ${Purpose.label(a.purpose)}',
            valueSize: 15,
          ),
        ]),
        if (a.notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Notlar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(a.notes, style: const TextStyle(fontSize: 14, color: C.ink2, height: 1.4)),
              ],
            ),
          ),
        ],
        if (a.isActive && a.sex == 'Dişi') ...[
          const SizedBox(height: 12),
          AppCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MilkScreen(initialSpecies: a.species))),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const IconTile(Ic.milk, fg: C.blue, bg: C.blueBg, box: 44, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Süt', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                      Text(
                        s.animalDailyMilk(a) == null
                            ? 'Hayvan bazında süt kaydı yok · girmek için dokunun'
                            : 'Son 30 gün ortalaması ${fmtNum(s.animalDailyMilk(a)!, decimals: 1)} lt/gün',
                        style: const TextStyle(fontSize: 12.5, color: C.muted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: C.muted),
              ],
            ),
          ),
        ],
        if (a.isActive) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => showExitSheet(context, a),
            icon: const AppIcon(Ic.exit, size: 22, color: C.rust, stroke: 2),
            label: const Text('Hayvanı çıkar: kesim, satış veya ölüm'),
            style: OutlinedButton.styleFrom(
              foregroundColor: C.rust,
              side: const BorderSide(color: C.rust, width: 1.5),
              minimumSize: const Size.fromHeight(54),
            ),
          ),
        ],
      ],
    );
  }
}

Widget _grid(List<Widget> items) {
  final rows = <Widget>[];
  for (var i = 0; i < items.length; i += 2) {
    rows.add(Padding(
      padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: items[i]),
            const SizedBox(width: 10),
            Expanded(child: i + 1 < items.length ? items[i + 1] : const SizedBox()),
          ],
        ),
      ),
    ));
  }
  return Column(children: rows);
}

// ------------------------------------------------------------------ Kilo
class _WeightTab extends StatelessWidget {
  final Animal animal;
  const _WeightTab({required this.animal});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final list = s.weighingsOf(animal.id!);
    final g = s.growth(animal);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            children: [
              if (list.length >= 2) LineChart(values: list.map((w) => w.kg).toList(), height: 130),
              if (list.length < 2)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Gelişimi görmek için en az iki tartım girin.', style: TextStyle(color: C.muted)),
                ),
              if (g != null) ...[
                const Divider(height: 20),
                KeyValueRow('İlk tartım · ${fmtIsoDate(g.firstDate)}', fmtKg(g.firstKg)),
                KeyValueRow('Son tartım · ${fmtIsoDate(g.lastDate)}', fmtKg(g.lastKg)),
                KeyValueRow('Toplam artış · ${g.days} gün', '+${fmtKg(g.totalGain)}', valueColor: C.green),
                KeyValueRow('Aylık ortalama', '+${fmtKg(g.monthly)}', valueColor: C.green),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (animal.isActive)
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WeightScreen(initialAnimalId: animal.id))),
            icon: const AppIcon(Ic.scale, size: 22, color: C.cream, stroke: 2),
            label: const Text('Grafik ve yeni tartım'),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Sağlık
class _HealthTab extends StatelessWidget {
  final Animal animal;
  const _HealthTab({required this.animal});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final records = s.healthOf(animal.id!)..sort((a, b) => b.date.compareTo(a.date));
    final pending = records.where((h) => h.type == HealthType.asi && !h.done).toList()..sort((a, b) => a.date.compareTo(b.date));
    final withdrawal = s.withdrawalFor(animal.id!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AppCard(
                  color: C.warnBg,
                  borderColor: C.warnBorder,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Sıradaki aşı', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.warnInk)),
                      Text(pending.isEmpty ? 'Bekleyen yok' : '${pending.first.name} · ${relativeDay(pending.first.date)}',
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppCard(
                  color: withdrawal == null ? C.leafBg : C.redBg,
                  borderColor: withdrawal == null ? C.leafBorder : const Color(0xFFE5BDBD),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('İlaç arınma',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: withdrawal == null ? C.green : C.red)),
                      Text(
                        withdrawal == null
                            ? 'Yok · satışa uygun'
                            : '${withdrawal.withdrawalType} · ${fmtIsoDate(withdrawal.withdrawalEnd)}\'e kadar',
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (records.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Bu hayvan için sağlık kaydı yok.', style: TextStyle(color: C.muted)),
          ),
        for (final h in records)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: HealthRow(record: h, showTag: false),
          ),
        const SizedBox(height: 6),
        if (animal.isActive)
          OutlinedButton.icon(
            onPressed: () => showHealthForm(context, presetAnimal: animal),
            icon: const Icon(Icons.add),
            label: const Text('Sağlık kaydı ekle'),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Kârlılık
class _ProfitTab extends StatefulWidget {
  final Animal animal;
  const _ProfitTab({required this.animal});

  @override
  State<_ProfitTab> createState() => _ProfitTabState();
}

class _ProfitTabState extends State<_ProfitTab> {
  final _amount = TextEditingController();
  late final TextEditingController _price;
  String _cat = 'Veteriner';

  @override
  void initState() {
    super.initState();
    final s = StoreScope.read(context);
    _price = TextEditingController(text: s.defaultCarcassPrice.round().toString());
  }

  @override
  void dispose() {
    _amount.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _addExpense() async {
    final v = parseNum(_amount.text);
    if (v == null || v <= 0) {
      showSnack(context, 'Tutarı girin.');
      return;
    }
    await StoreScope.read(context).addExpense(Expense(animalId: widget.animal.id!, category: _cat, amount: v, date: toIso(today())));
    _amount.clear();
    if (mounted) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = widget.animal;
    final days = s.daysOnFarm(a);
    final perDayFeed = s.rationCostPerHead(a.groupName);
    final feedCost = s.estimatedFeedCost(a);
    final vetCost = s.healthOf(a.id!).fold(0.0, (t, h) => t + h.cost);
    final manual = s.expensesOf(a.id!);
    final total = s.totalCostOf(a);
    final g = s.growth(a);
    final w = s.lastWeight(a);
    final price = parseNum(_price.text) ?? 0.0;
    final est = w == null ? null : estimateCarcass(a.species, 'orta', w);
    final revenue = est == null ? 0.0 : est.cold.mid * price;
    final profit = revenue - total;
    final positive = profit >= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a.isActive)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: positive ? C.green : C.redBg, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bugün kesilse tahmini net kâr',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: positive ? C.mint : C.red)),
                      Text(est == null ? 'Tartım gerekli' : fmtSignedMoney(profit),
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: positive ? C.cream : C.red)),
                    ],
                  ),
                ),
                AppIcon(positive ? Ic.trendUp : Ic.trendDown, size: 32, color: positive ? C.mint : C.red),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: StatTile(label: 'Toplam maliyet', value: fmtMoney(total), valueSize: 15)),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: 'Günlük masraf',
                value: days > 0 ? fmtMoney((total - (a.buyPrice ?? 0.0)) / days) : '—',
                valueSize: 15,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: '1 kg artış',
                value: g != null && g.totalGain > 0 ? fmtMoney((total - (a.buyPrice ?? 0.0)) / g.totalGain) : '—',
                valueSize: 15,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: Column(
            children: [
              KeyValueRow('Alış bedeli', fmtMoney(a.buyPrice ?? 0.0)),
              KeyValueRow('Yem ($days gün × ${fmtMoney(perDayFeed)})', fmtMoney(feedCost)),
              KeyValueRow('Sağlık kayıtlarındaki giderler', fmtMoney(vetCost)),
              for (final e in manual)
                InkWell(
                  onLongPress: () async {
                    final ok = await confirm(context, title: 'Gideri sil', message: '${e.category} · ${fmtMoney(e.amount)} silinsin mi?', danger: true, ok: 'Sil');
                    if (ok) await s.deleteExpense(e);
                  },
                  child: KeyValueRow('${e.category} · ${fmtIsoDate(e.date)}', fmtMoney(e.amount)),
                ),
              const Divider(height: 14),
              KeyValueRow('Toplam', fmtMoney(total), bold: true),
              if (a.isActive && est != null)
                KeyValueRow('Tahmini satış (${fmtNum(est.cold.mid)} kg karkas)', fmtMoney(revenue), valueColor: C.green),
            ],
          ),
        ),
        if (manual.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Bir gideri silmek için üzerine basılı tutun.', style: TextStyle(fontSize: 12, color: C.muted)),
          ),
        if (a.isActive) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Gider ekle', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ChoiceRow<String>(
                  wrap: true,
                  height: 42,
                  options: const [
                    ('Veteriner', 'Veteriner'),
                    ('Aşı & ilaç', 'Aşı & ilaç'),
                    ('Nakliye', 'Nakliye'),
                    ('İşçilik', 'İşçilik'),
                    ('Ek yem', 'Ek yem'),
                    ('Diğer', 'Diğer'),
                  ],
                  selected: _cat,
                  onSelect: (v) => setState(() => _cat = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amount,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: numberFormatters,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(hintText: 'Tutar ($cur)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: _addExpense, style: FilledButton.styleFrom(minimumSize: const Size(80, 54)), child: const Text('Ekle')),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text('Karkas satış fiyatı ($cur/kg)', style: const TextStyle(fontSize: 13.5, color: C.muted, fontWeight: FontWeight.w600)),
                    ),
                    SizedBox(
                      width: 120,
                      child: TextField(
                        controller: _price,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: numberFormatters,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SlaughterScreen(initialAnimalId: a.id))),
            icon: const AppIcon(Ic.slaughter, size: 22, color: C.cream, stroke: 2),
            label: const Text('Ayrıntılı kesim hesabı'),
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'Yem gideri, hayvanın grubunun rasyonuna göre tahmindir. Satış tahmini orta besi randımanıyla hesaplanır.',
          style: TextStyle(fontSize: 12, color: C.muted),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Çıkış sonucu
class _ExitResult extends StatelessWidget {
  final Animal animal;
  const _ExitResult({required this.animal});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = animal;
    final kesim = a.status == AnimalStatus.kesildi;
    final cost = s.totalCostOf(a) + (kesim ? (a.slaughterFee ?? 0.0) : 0.0);
    final revenue = kesim ? (a.carcassKg ?? 0.0) * (a.carcassPrice ?? 0.0) : (a.status == AnimalStatus.satildi ? (a.salePrice ?? 0.0) : 0.0);
    final result = revenue - cost;
    final live = s.lastWeight(a);
    final est = live == null ? null : estimateCarcass(a.species, 'orta', live);
    String? note;
    if (kesim && est != null && a.carcassKg != null && live != null) {
      final pct = a.carcassKg! / live * 100;
      final inRange = a.carcassKg! >= est.cold.min && a.carcassKg! <= est.cold.max;
      note = 'Gerçek randıman %${fmtNum(pct, decimals: 1)} (soğuk karkas / son tartım). '
          '${inRange ? 'Tahmin aralığının içinde.' : (a.carcassKg! > est.cold.max ? 'Tahminden iyi çıktı.' : 'Tahminden düşük çıktı.')}';
    }
    return AppCard(
      borderColor: a.status == AnimalStatus.oldu ? C.red : C.green,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${AnimalStatus.label(a.status)} · ${fmtIsoDate(a.exitDate)}${a.exitReason.isEmpty ? '' : ' · ${a.exitReason}'}',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final ok = await confirm(context, title: 'Çıkışı geri al', message: 'Hayvan tekrar aktif listeye dönsün mü?');
                  if (ok) await s.undoExit(a);
                },
                child: const Text('Geri al'),
              ),
            ],
          ),
          if (kesim && est != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _miniBox('Tahmin (soğuk karkas)', '${fmtNum(est.cold.min)}–${fmtNum(est.cold.max)} kg', C.paper, C.ink),
                ),
                const SizedBox(width: 8),
                Expanded(child: _miniBox('Gerçek', fmtKg(a.carcassKg ?? 0.0), C.leafBg, C.green)),
              ],
            ),
            if (note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note, style: const TextStyle(fontSize: 13, color: C.ink2))),
          ],
          const Divider(height: 20),
          KeyValueRow('Gelir', fmtMoney(revenue)),
          KeyValueRow('Toplam masraf', fmtMoney(cost)),
          KeyValueRow('Gerçek net sonuç', fmtSignedMoney(result), bold: true, valueColor: result >= 0 ? C.green : C.red),
        ],
      ),
    );
  }

  Widget _miniBox(String label, String value, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: fg, fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: fg)),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Çıkış penceresi
Future<void> showExitSheet(BuildContext context, Animal a) {
  return showAppSheet<void>(context, title: '${a.tag} çıkış kaydı', builder: (ctx) => _ExitForm(animal: a));
}

class _ExitForm extends StatefulWidget {
  final Animal animal;
  const _ExitForm({required this.animal});

  @override
  State<_ExitForm> createState() => _ExitFormState();
}

class _ExitFormState extends State<_ExitForm> {
  String _type = AnimalStatus.kesildi;
  DateTime _date = today();
  final _carcass = TextEditingController();
  late final TextEditingController _price;
  final _fee = TextEditingController(text: '2500');
  final _sale = TextEditingController();
  final _reason = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _price = TextEditingController(text: StoreScope.read(context).defaultCarcassPrice.round().toString());
    if (!Species.isLarge(widget.animal.species)) _fee.text = '400';
  }

  @override
  void dispose() {
    for (final c in [_carcass, _price, _fee, _sale, _reason]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final s = StoreScope.read(context);
    final a = widget.animal;
    final live = s.lastWeight(a);
    if (_type == AnimalStatus.kesildi) {
      final kg = parseNum(_carcass.text);
      if (kg == null || kg <= 0) {
        setState(() => _error = 'Mezbahadan gelen soğuk karkas kilosunu girin.');
        return;
      }
      if (live != null && kg > live) {
        setState(() => _error = 'Karkas, canlı ağırlıktan (${fmtKg(live)}) büyük olamaz.');
        return;
      }
    }
    if (_type == AnimalStatus.satildi && (parseNum(_sale.text) ?? 0.0) <= 0) {
      setState(() => _error = 'Satış bedelini girin.');
      return;
    }
    final w = s.withdrawalFor(a.id!);
    if (w != null && _type != AnimalStatus.oldu) {
      final ok = await confirm(
        context,
        title: 'İlaç arınma süresi bitmedi',
        message: 'Bu hayvan ${fmtIsoDate(w.withdrawalEnd)} tarihine kadar arınma süresinde (${w.withdrawalType}). '
            'Bu süre bitmeden eti veya sütü satılmamalı. Yine de kaydetmek istiyor musunuz?',
        ok: 'Yine de kaydet',
        danger: true,
      );
      if (!ok) return;
    }
    await s.exitAnimal(
      a,
      status: _type,
      date: toIso(_date),
      carcassKg: _type == AnimalStatus.kesildi ? parseNum(_carcass.text) : null,
      carcassPrice: _type == AnimalStatus.kesildi ? parseNum(_price.text) : null,
      slaughterFee: _type == AnimalStatus.kesildi ? parseNum(_fee.text) : null,
      salePrice: _type == AnimalStatus.satildi ? parseNum(_sale.text) : null,
      reason: _type == AnimalStatus.oldu ? _reason.text.trim() : '',
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceRow<String>(
          options: const [(AnimalStatus.kesildi, 'Kesim'), (AnimalStatus.satildi, 'Canlı satış'), (AnimalStatus.oldu, 'Ölüm')],
          selected: _type,
          onSelect: (v) => setState(() {
            _type = v;
            _error = null;
          }),
        ),
        const SizedBox(height: 12),
        DateField(
          label: 'Tarih',
          value: _date,
          firstDate: DateTime(2000),
          lastDate: today(),
          onChanged: (d) {
            if (d != null) setState(() => _date = d);
          },
        ),
        const SizedBox(height: 12),
        if (_type == AnimalStatus.kesildi)
          Row(
            children: [
              Expanded(child: Field(label: 'Soğuk karkas (kg)', controller: _carcass, number: true, hint: '268')),
              const SizedBox(width: 8),
              Expanded(child: Field(label: 'Fiyat ($cur/kg)', controller: _price, number: true)),
              const SizedBox(width: 8),
              Expanded(child: Field(label: 'Kesim gid. ($cur)', controller: _fee, number: true)),
            ],
          ),
        if (_type == AnimalStatus.satildi) Field(label: 'Satış bedeli ($cur)', controller: _sale, number: true, hint: '125000'),
        if (_type == AnimalStatus.oldu) Field(label: 'Veterinerin belirttiği neden', controller: _reason, hint: 'Örn. şişkinlik'),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: C.red, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 14),
        FilledButton(onPressed: _save, child: const Text('Kaydet ve arşive taşı')),
        const SizedBox(height: 6),
        const Text('Kayıtlar silinmez; hayvan arşive taşınır. Gerekirse geri alınabilir.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: C.muted)),
      ],
    );
  }
}
