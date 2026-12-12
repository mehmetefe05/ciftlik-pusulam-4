import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animal_form_screen.dart';
import 'forecast_tab.dart';
import 'repro_screen.dart';
import 'health_screen.dart';
import 'milk_screen.dart';
import 'slaughter_screen.dart';
import 'weight_screen.dart';
import '../logic/reports.dart';
import '../logic/monetization_config.dart';
import 'premium_screen.dart';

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
      return Scaffold(appBar: AppBar(), body: Center(child: Text(t('Hayvan bulunamadı.'))));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Hayvan Detayı')),
        actions: [
          IconButton(
            tooltip: t('Hayvan karnesi (PDF)'),
            icon: const Stack(clipBehavior: Clip.none, children: [
              Icon(Icons.picture_as_pdf_outlined),
              Positioned(right: -8, top: -6, child: PremiumLock(PremiumFeature.reports, iconOnly: true)),
            ]),
            onPressed: () async {
              if (!await ensureFeature(context, PremiumFeature.reports) || !context.mounted) return;
              try {
                await Reports.animalCard(StoreScope.read(context), a);
              } catch (_) {
                if (context.mounted) showSnack(context, t('Dosya hazırlanamadı.'));
              }
            },
          ),
          IconButton(
            tooltip: t('Düzenle'),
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
            2 => PremiumGate(
                feature: PremiumFeature.forecast,
                title: t('Gelişim ve süt tahmini'),
                description: t('Bu hayvanın yaşına, ırkına ve rasyonuna göre beklenen kilo ve süt ile gerçekleşenin karşılaştırması Premium\'da.'),
                child: ForecastTab(animal: a),
              ),
            3 => _HealthTab(animal: a),
            4 => _ProfitTab(animal: a),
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
    final statusText = a.isActive ? t(a.groupName) : '${t('Arşiv')} · ${AnimalStatus.label(a.status)}';
    return AppCard(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Container(
            width: 124,
            height: 100,
            color: C.leafBg,
            child: Species.isLarge(a.species)
                ? SvgPicture.string(calfSvg, fit: BoxFit.cover, semanticsLabel: t('Büyükbaş hayvan çizimi'))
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
                      if (a.name.trim().isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Flexible(child: Text(a.name.trim(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.green))),
                      ],
                      if (cls != null) ...[const SizedBox(width: 6), Pill(cls, bg: C.rustBg, fg: C.rust)],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${a.breed.isEmpty ? Species.label(a.species) : a.breed} · ${t(a.sex)}$age',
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
    final tabs = [
      (t('Genel'), Ic.doc, C.ink2),
      (t('Kilo'), Ic.scale, C.blue),
      (t('Tahmin'), Ic.compass, C.rust),
      (t('Sağlık'), Ic.syringe, C.red),
      (t('Kârlılık'), Ic.coins, C.olive),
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
                        Stack(clipBehavior: Clip.none, children: [
                          AppIcon(tabs[i].$2, size: 20, color: selected == i ? C.cream : tabs[i].$3, stroke: 1.9),
                          if (i == 2) const Positioned(right: -12, top: -6, child: PremiumLock(PremiumFeature.forecast, iconOnly: true)),
                        ]),
                        const SizedBox(height: 3),
                        Text(tabs[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: selected == i ? C.cream : C.ink2)),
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
          StatTile(label: t('Canlı ağırlık'), value: w == null ? '—' : fmtKg(w), icon: Ic.scale, iconColor: C.blue),
          StatTile(
            label: t('Günlük artış'),
            value: g == null ? '—' : '${fmtNum(g.daily, decimals: 2)} kg',
            valueColor: C.green,
            icon: Ic.trendUp,
          ),
          StatTile(label: t('İşletmeye giriş'), value: fmtIsoDate(a.entryDate), valueSize: 16, icon: Ic.calendar, iconColor: C.red),
          StatTile(label: t('Çiftlikte'), value: tf('{n} gün', {'n': s.daysOnFarm(a)}), valueSize: 16, icon: Ic.flag, iconColor: C.amber),
          StatTile(label: t('Giriş ağırlığı'), value: a.entryWeight == null ? '—' : fmtKg(a.entryWeight!), valueSize: 16),
          StatTile(label: t('Anne küpe no'), value: a.motherTag.isEmpty ? '—' : a.motherTag, valueSize: 16),
          StatTile(
            label: t('Yaş'),
            value: ageText(a.birthDate) ?? t('Doğum tarihi yok'),
            valueSize: 16,
            icon: Ic.calendar,
            iconColor: C.olive,
          ),
          StatTile(
            label: t('Yaş sınıfı · amaç'),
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
                Text(t('Notlar'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(a.notes, style: const TextStyle(fontSize: 14, color: C.ink2, height: 1.4)),
              ],
            ),
          ),
        ],
        if (a.isActive && a.sex == 'Dişi') ...[
          const SizedBox(height: 12),
          ReproCard(animal: a),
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
                      Text(t('Süt'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                      Text(
                        s.animalDailyMilk(a) == null
                            ? t('Hayvan bazında süt kaydı yok · girmek için dokunun')
                            : tf('Son 30 gün ortalaması {n} lt/gün', {'n': fmtNum(s.animalDailyMilk(a)!, decimals: 1)}),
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
            label: Text(t('Hayvanı çıkar: kesim, satış veya ölüm')),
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
    final list = [...s.weighingsOf(animal.id!)]..sort((a, b) => a.date.compareTo(b.date));
    final g = s.growth(animal);
    final last = list.isEmpty ? null : list.last;
    final sinceLast = last == null ? 0 : daysBetween(fromIso(last.date), today());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.isEmpty)
          AppCard(
            child: Column(
              children: [
                const AppIcon(Ic.scale, size: 40, color: C.muted),
                const SizedBox(height: 8),
                Text(t('Henüz tartım yok'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  t('Hayvanı tartıp kilosunu girin. İki tartımdan sonra ne kadar kilo aldığı, günlük ve aylık ortalaması burada görünür.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: C.muted, height: 1.4),
                ),
              ],
            ),
          )
        else ...[
          // ---- Özet kutuları
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: t('Son tartım'),
                  value: fmtKg(list.last.kg),
                  icon: Ic.scale,
                  iconColor: C.blue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: t('Toplam artış'),
                  value: g == null ? '—' : fmtSignedKg(g.totalGain),
                  valueColor: g == null ? C.muted : (g.totalGain >= 0 ? C.green : C.red),
                  icon: Ic.trendUp,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: t('Günlük ort. (tüm dönem)'),
                  value: g == null ? '—' : fmtSignedKg(g.daily, decimals: 2),
                  valueColor: g == null ? C.muted : C.ink,
                  valueSize: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: t('Aylık ort. (tüm dönem)'),
                  value: g == null ? '—' : fmtSignedKg(g.monthly),
                  valueColor: g == null ? C.muted : C.ink,
                  valueSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---- Açıklama ve grafik
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('Kilo gelişimi'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  g == null
                      ? tf('{date} tarihinde {kg} tartıldı. Gelişimi görmek için bir tartım daha girin.',
                          {'date': fmtIsoDate(list.last.date), 'kg': fmtKg(list.last.kg)})
                      : tf('{days} günde {from} kilodan {to} kiloya çıktı. Günde ortalama {daily}, ayda {monthly} alıyor.', {
                          'days': g.days,
                          'from': fmtNum(g.firstKg, decimals: 1),
                          'to': fmtNum(g.lastKg, decimals: 1),
                          'daily': fmtKg(double.parse(g.daily.toStringAsFixed(2))),
                          'monthly': fmtKg(g.monthly),
                        }),
                  style: const TextStyle(fontSize: 13.5, color: C.ink2, height: 1.4),
                ),
                if (list.length >= 2) ...[
                  const SizedBox(height: 14),
                  LineChart(
                    values: list.map((w) => w.kg).toList(),
                    labels: list.map((w) => shortDate(w.date)).toList(),
                    height: 190,
                  ),
                  const SizedBox(height: 4),
                  Text(t('Noktaların üstündeki sayılar kilo, alttaki yazılar tartım tarihidir.'),
                      style: const TextStyle(fontSize: 11.5, color: C.muted)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          AgeGrowthCard(animal: animal),
          if (animal.isActive && sinceLast >= 30) ...[
            const SizedBox(height: 10),
            InfoBanner(tf('Son tartımın üzerinden {n} gün geçti. Ayda bir tartmak gelişimi takip etmeyi kolaylaştırır.', {'n': sinceLast}),
                kind: BannerKind.warn),
          ],
          const SizedBox(height: 16),

          // ---- Tartım geçmişi
          SectionTitle(tf('Tartım geçmişi ({n})', {'n': list.length})),
          const SizedBox(height: 6),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (var i = list.length - 1; i >= 0; i--) ...[
                  _WeighRow(w: list[i], prev: i > 0 ? list[i - 1] : null),
                  if (i > 0) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (animal.isActive)
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WeightScreen(initialAnimalId: animal.id))),
            icon: const AppIcon(Ic.scale, size: 22, color: C.cream, stroke: 2),
            label: Text(t('Yeni tartım gir')),
          ),
      ],
    );
  }
}

class _WeighRow extends StatelessWidget {
  final Weighing w;
  final Weighing? prev;
  const _WeighRow({required this.w, this.prev});

  @override
  Widget build(BuildContext context) {
    final p = prev;
    String? diff;
    Color diffColor = C.muted;
    if (p != null) {
      final gain = w.kg - p.kg;
      final days = daysBetween(fromIso(p.date), fromIso(w.date));
      diff = days > 0
          ? tf('{gain} · {days} günde', {'gain': fmtSignedKg(gain), 'days': days})
          : fmtSignedKg(gain);
      diffColor = gain >= 0 ? C.green : C.red;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fmtIsoDate(w.date), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(diff ?? t('İlk tartım'), style: TextStyle(fontSize: 12.5, color: diffColor, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Text(fmtKg(w.kg), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      ),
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
                      Text(t('Sıradaki aşı'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.warnInk)),
                      Text(pending.isEmpty ? t('Bekleyen yok') : '${pending.first.name} · ${relativeDay(pending.first.date)}',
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
                      Text(t('İlaç arınma'),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: withdrawal == null ? C.green : C.red)),
                      Text(
                        withdrawal == null
                            ? t('Yok · satışa uygun')
                            : tf('{type} · {date} tarihine kadar', {'type': t(withdrawal.withdrawalType), 'date': fmtIsoDate(withdrawal.withdrawalEnd)}),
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
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(t('Bu hayvan için sağlık kaydı yok.'), style: TextStyle(color: C.muted)),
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
            label: Text(t('Sağlık kaydı ekle')),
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
    _price = TextEditingController(text: s.defaultCarcassPrice > 0 ? s.defaultCarcassPrice.round().toString() : '');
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
      showSnack(context, t('Tutarı girin.'));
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
    final fc = s.feedCostOf(a);
    final feedCost = fc.total;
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
                      Text(t('Bugün kesilse tahmini net kâr'),
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: positive ? C.mint : C.red)),
                      Text(est == null ? t('Tartım gerekli') : fmtSignedMoney(profit),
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
            Expanded(child: StatTile(label: t('Toplam maliyet'), value: fmtMoney(total), valueSize: 15)),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: t('Günlük masraf'),
                value: days > 0 ? fmtMoney((total - (a.buyPrice ?? 0.0)) / days) : '—',
                valueSize: 15,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: t('1 kg artış'),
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
              KeyValueRow(t('Alış bedeli'), fmtMoney(a.buyPrice ?? 0.0)),
              KeyValueRow(
                  fc.allEstimated
                      ? tf('Yem ({n} gün, rasyondan tahmini; bugün {price}/gün)', {'n': days, 'price': fmtMoney(perDayFeed)})
                      : tf('Yem ({n} gün; {a} gün kayıtlı, {e} gün tahmini)', {'n': days, 'a': fc.actualDays, 'e': fc.estimatedDays}),
                  fmtMoney(feedCost)),
              KeyValueRow(t('Sağlık kayıtlarındaki giderler'), fmtMoney(vetCost)),
              for (final e in manual)
                InkWell(
                  onLongPress: () async {
                    final ok = await confirm(context, title: t('Gideri sil'), message: tf('{item} silinsin mi?', {'item': '${t(e.category)} · ${fmtMoney(e.amount)}'}), danger: true, ok: t('Sil'));
                    if (ok) await s.deleteExpense(e);
                  },
                  child: KeyValueRow('${t(e.category)} · ${fmtIsoDate(e.date)}', fmtMoney(e.amount)),
                ),
              const Divider(height: 14),
              KeyValueRow(t('Toplam'), fmtMoney(total), bold: true),
              if (a.isActive && est != null)
                KeyValueRow(tf('Tahmini satış ({n} kg karkas)', {'n': fmtNum(est.cold.mid)}), fmtMoney(revenue), valueColor: C.green),
            ],
          ),
        ),
        if (manual.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(t('Bir gideri silmek için üzerine basılı tutun.'), style: TextStyle(fontSize: 12, color: C.muted)),
          ),
        if (a.isActive) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t('Gider ekle'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ChoiceRow<String>(
                  wrap: true,
                  height: 42,
                  options: [
                    ('Veteriner', t('Veteriner')),
                    ('Aşı & ilaç', t('Aşı & ilaç')),
                    ('Nakliye', t('Nakliye')),
                    ('İşçilik', t('İşçilik')),
                    ('Ek yem', t('Ek yem')),
                    ('Diğer', t('Diğer')),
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
                        decoration: InputDecoration(hintText: tf('Tutar ({cur})', {'cur': cur})),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: _addExpense, style: FilledButton.styleFrom(minimumSize: const Size(80, 54)), child: Text(t('Ekle'))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(tf('Karkas satış fiyatı ({cur}/kg)', {'cur': cur}), style: const TextStyle(fontSize: 13.5, color: C.muted, fontWeight: FontWeight.w600)),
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
            label: Text(t('Ayrıntılı kesim hesabı')),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          t('Yem gideri, hayvanın grubunun rasyonuna göre tahmindir. Satış tahmini orta besi randımanıyla hesaplanır.'),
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
    if (kesim && est != null && a.carcassKg != null && live != null && !s.carcassIsEstimate(a)) {
      final pct = a.carcassKg! / live * 100;
      final inRange = a.carcassKg! >= est.cold.min && a.carcassKg! <= est.cold.max;
      note = '${tf('Gerçek randıman %{n} (soğuk karkas / son tartım).', {'n': fmtNum(pct, decimals: 1)})} '
          '${inRange ? t('Tahmin aralığının içinde.') : (a.carcassKg! > est.cold.max ? t('Tahminden iyi çıktı.') : t('Tahminden düşük çıktı.'))}';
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
                onPressed: () => showExitSheet(context, a, edit: true),
                child: Text(t('Düzenle')),
              ),
              TextButton(
                onPressed: () async {
                  final ok = await confirm(context, title: t('Çıkışı geri al'), message: t('Hayvan tekrar aktif listeye dönsün mü?'));
                  if (ok) await s.undoExit(a);
                },
                child: Text(t('Geri al')),
              ),
            ],
          ),
          if (kesim && s.carcassIsEstimate(a))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InfoBanner(
                t('Karkas kilosu tahmini olarak kaydedildi. Kesimhane fişi gelince "Düzenle" ile gerçek kiloyu girin.'),
                kind: BannerKind.warn,
              ),
            ),
          if (kesim && est != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _miniBox(t('Tahmin (soğuk karkas)'), '${fmtNum(est.cold.min)}–${fmtNum(est.cold.max)} kg', C.paper, C.ink),
                ),
                const SizedBox(width: 8),
                Expanded(
                    child: _miniBox(s.carcassIsEstimate(a) ? t('Kaydedilen (tahmini)') : t('Gerçek'), fmtKg(a.carcassKg ?? 0.0), C.leafBg, C.green)),
              ],
            ),
            if (note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note, style: const TextStyle(fontSize: 13, color: C.ink2))),
          ],
          const Divider(height: 20),
          KeyValueRow(t('Gelir'), fmtMoney(revenue)),
          KeyValueRow(t('Toplam masraf'), fmtMoney(cost)),
          KeyValueRow(t('Gerçek net sonuç'), fmtSignedMoney(result), bold: true, valueColor: result >= 0 ? C.green : C.red),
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
Future<void> showExitSheet(BuildContext context, Animal a, {bool edit = false}) {
  return showAppSheet<void>(context,
      title: edit ? tf('{tag} çıkış bilgilerini düzenle', {'tag': a.tag}) : tf('{tag} çıkış kaydı', {'tag': a.tag}),
      builder: (ctx) => _ExitForm(animal: a, edit: edit));
}

class _ExitForm extends StatefulWidget {
  final Animal animal;
  final bool edit;
  const _ExitForm({required this.animal, this.edit = false});

  @override
  State<_ExitForm> createState() => _ExitFormState();
}

class _ExitFormState extends State<_ExitForm> {
  String _type = AnimalStatus.kesildi;
  DateTime _date = today();
  final _carcass = TextEditingController();
  late final TextEditingController _price;
  final _fee = TextEditingController();
  final _sale = TextEditingController();
  final _reason = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = StoreScope.read(context);
    final a = widget.animal;
    _price = TextEditingController(text: s.defaultCarcassPrice > 0 ? s.defaultCarcassPrice.round().toString() : '');
    _fee.text = s.slaughterFee(a.species).round().toString();
    if (widget.edit) {
      _type = a.status;
      _date = a.exitDate == null ? today() : fromIso(a.exitDate!);
      if (a.carcassKg != null && !s.carcassIsEstimate(a)) _carcass.text = fmtInput(a.carcassKg!, decimals: 1);
      if (a.carcassPrice != null) _price.text = fmtInput(a.carcassPrice!, decimals: 0);
      if (a.slaughterFee != null) _fee.text = fmtInput(a.slaughterFee!, decimals: 0);
      if (a.salePrice != null) _sale.text = fmtInput(a.salePrice!, decimals: 0);
      _reason.text = a.exitReason;
    }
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
        setState(() => _error = t('Mezbahadan gelen soğuk karkas kilosunu girin.'));
        return;
      }
      if (live != null && kg > live) {
        setState(() => _error = tf('Karkas, canlı ağırlıktan ({kg}) büyük olamaz.', {'kg': fmtKg(live)}));
        return;
      }
    }
    if (_type == AnimalStatus.satildi && (parseNum(_sale.text) ?? 0.0) <= 0) {
      setState(() => _error = t('Satış bedelini girin.'));
      return;
    }
    final w = widget.edit ? null : s.withdrawalFor(a.id!);
    if (w != null && _type != AnimalStatus.oldu) {
      final ok = await confirm(
        context,
        title: t('İlaç arınma süresi bitmedi'),
        message: tf('Bu hayvan {date} tarihine kadar arınma süresinde ({type}). Bu süre bitmeden eti veya sütü satılmamalı. Yine de kaydetmek istiyor musunuz?', {'date': fmtIsoDate(w.withdrawalEnd), 'type': t(w.withdrawalType)}),
            
        ok: t('Yine de kaydet'),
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
    await s.markCarcassEstimate(a, false);
    if (_type == AnimalStatus.kesildi) await s.rememberSlaughterFee(a.species, parseNum(_fee.text) ?? 0.0);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceRow<String>(
          options: [(AnimalStatus.kesildi, t('Kesim')), (AnimalStatus.satildi, t('Canlı satış')), (AnimalStatus.oldu, t('Ölüm'))],
          selected: _type,
          onSelect: (v) => setState(() {
            _type = v;
            _error = null;
          }),
        ),
        const SizedBox(height: 12),
        DateField(
          label: t('Tarih'),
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
              Expanded(child: Field(label: t('Soğuk karkas (kg)'), controller: _carcass, number: true, hint: '268')),
              const SizedBox(width: 8),
              Expanded(child: Field(label: tf('Fiyat ({cur}/kg)', {'cur': cur}), controller: _price, number: true)),
              const SizedBox(width: 8),
              Expanded(child: Field(label: tf('Kesim gid. ({cur})', {'cur': cur}), controller: _fee, number: true)),
            ],
          ),
        if (_type == AnimalStatus.satildi) Field(label: tf('Satış bedeli ({cur})', {'cur': cur}), controller: _sale, number: true, hint: '125000'),
        if (_type == AnimalStatus.oldu) Field(label: t('Veterinerin belirttiği neden'), controller: _reason, hint: t('Örn. şişkinlik')),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: C.red, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 14),
        FilledButton(onPressed: _save, child: Text(t('Kaydet ve arşive taşı'))),
        const SizedBox(height: 6),
        Text(t('Kayıtlar silinmez; hayvan arşive taşınır. Gerekirse geri alınabilir.'),
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: C.muted)),
      ],
    );
  }
}
