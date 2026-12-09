import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'tools_screen.dart';

class WeightScreen extends StatefulWidget {
  final int? initialAnimalId;
  const WeightScreen({super.key, this.initialAnimalId});

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  late bool _herd;
  int? _selected;
  String? _species;
  final _kg = TextEditingController();
  DateTime _date = today();

  @override
  void initState() {
    super.initState();
    _selected = widget.initialAnimalId;
    _herd = widget.initialAnimalId == null;
  }

  @override
  void dispose() {
    _kg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final active = s.activeAnimals;
    final speciesPresent = Species.all.where((sp) => active.any((a) => a.species == sp)).toList();
    final species = _species != null && speciesPresent.contains(_species) ? _species! : (speciesPresent.isEmpty ? Species.sigir : speciesPresent.first);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Kilo Takibi')),
            Text(t('Kim ne kadar kilo aldı?'), style: TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BulkWeighScreen())),
            icon: const Icon(Icons.playlist_add, color: C.cream),
            label: Text(t('Toplu tartım'), style: const TextStyle(color: C.cream, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: active.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text(t('Önce "Hayvanlarım"dan hayvan ekleyin.'), textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
              children: [
                ChoiceRow<bool>(
                  options: [(true, t('Sürü Özeti')), (false, t('Hayvan Seç'))],
                  selected: _herd,
                  onSelect: (v) => setState(() => _herd = v),
                ),
                const SizedBox(height: 12),
                if (_herd) ..._herdView(s, speciesPresent, species) else ..._animalView(s, active),
              ],
            ),
    );
  }

  // ------------------------------------------------------------ Sürü özeti
  List<Widget> _herdView(AppStore s, List<String> speciesPresent, String species) {
    final animals = s.activeAnimals.where((a) => a.species == species).toList();
    final stats = <(Animal, GrowthStats)>[];
    for (final a in animals) {
      final g = s.growth(a);
      if (g != null) stats.add((a, g));
    }
    final avgDaily = stats.isEmpty ? 0.0 : stats.fold(0.0, (t, e) => t + e.$2.daily) / stats.length;
    // Aylara göre ortalama (o ayda biten tartım aralıkları)
    final byMonth = <String, List<double>>{};
    for (final a in animals) {
      final w = s.weighingsOf(a.id!);
      for (var i = 1; i < w.length; i++) {
        final days = daysBetween(fromIso(w[i - 1].date), fromIso(w[i].date));
        if (days <= 0) continue;
        final key = w[i].date.substring(0, 7);
        byMonth.putIfAbsent(key, () => []).add((w[i].kg - w[i - 1].kg) / days * 30);
      }
    }
    final keys = byMonth.keys.toList()..sort();
    final lastKeys = keys.length > 6 ? keys.sublist(keys.length - 6) : keys;
    final bars = [
      for (final k in lastKeys)
        (monthsShort[int.parse(k.substring(5, 7)) - 1], byMonth[k]!.reduce((a, b) => a + b) / byMonth[k]!.length),
    ];
    stats.sort((a, b) => b.$2.monthly.compareTo(a.$2.monthly));
    final top = stats.isEmpty ? 1.0 : stats.first.$2.monthly.abs().clamp(1, double.infinity).toDouble();

    return [
      if (speciesPresent.length > 1) ...[
        ChoiceRow<String>(
          options: [for (final sp in speciesPresent) (sp, Species.label(sp))], icons: speciesIcons,
          selected: species,
          height: 44,
          onSelect: (v) => setState(() => _species = v),
        ),
        const SizedBox(height: 12),
      ],
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Expanded(
              child: _darkStat(t('Aylık ortalama artış'), '+${fmtKg(avgDaily * 30)}', t('hayvan başına / 30 gün')),
            ),
            Expanded(
              child: _darkStat(t('Günlük ortalama'), '${fmtNum(avgDaily, decimals: 2)} kg', tf('{n} hayvan', {'n': stats.length})),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('Aylara göre ortalama artış (hayvan başı)'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            SimpleBars(bars: bars, valueText: (v) => '+${fmtNum(v)}'),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Row(
                children: [
                  Expanded(child: Text(t('Hayvan (en çok alan üstte)'), style: TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w700))),
                  Text(t('Aylık artış'), style: TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (stats.isEmpty)
              Padding(
                padding: EdgeInsets.all(14),
                child: Text(t('Sıralama için hayvanların en az iki tartımı olmalı.'), style: TextStyle(color: C.muted)),
              ),
            for (var i = 0; i < stats.length; i++) _rankRow(i, stats[i].$1, stats[i].$2, avgDaily * 30, top),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Text(t('Aylık artış = (son tartım − ilk tartım) ÷ gün × 30. Sadece gerçek tartımlar kullanılır.'),
          style: TextStyle(fontSize: 12, color: C.muted)),
    ];
  }

  Widget _darkStat(String label, String value, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: C.mint, fontWeight: FontWeight.w600)),
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.cream)),
        Text(sub, style: const TextStyle(fontSize: 12, color: C.mint)),
      ],
    );
  }

  Widget _rankRow(int i, Animal a, GrowthStats g, double avgMonthly, double top) {
    final good = g.monthly >= avgMonthly * 0.9;
    final color = good ? C.green : C.redStrong;
    return InkWell(
      onTap: () => setState(() {
        _herd = false;
        _selected = a.id;
      }),
      child: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: i == 0 ? C.gold : C.sand, shape: BoxShape.circle),
              child: Text('${i + 1}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            IconTile(Ic.forSpecies(a.species), fg: C.green, bg: C.leafBg, box: 36, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  Text('${a.breed.isEmpty ? Species.label(a.species) : a.breed} · ${fmtKg(g.lastKg)}',
                      style: const TextStyle(fontSize: 12, color: C.muted)),
                ],
              ),
            ),
            SizedBox(width: 64, child: Bar(fraction: g.monthly / top, color: color, height: 8)),
            const SizedBox(width: 10),
            SizedBox(
              width: 64,
              child: Text('+${fmtNum(g.monthly, decimals: 1)}',
                  textAlign: TextAlign.right, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ Hayvan seç
  List<Widget> _animalView(AppStore s, List<Animal> active) {
    final sel = active.firstWhere((a) => a.id == _selected, orElse: () => active.first);
    final list = s.weighingsOf(sel.id!);
    final g = growthOf(list);
    final peers = active.where((a) => a.species == sel.species).map(s.growth).whereType<GrowthStats>().toList();
    final peerMonthly = peers.isEmpty ? 0.0 : peers.fold(0.0, (t, p) => t + p.monthly) / peers.length;
    final diffPct = g == null || peerMonthly <= 0 ? null : ((g.monthly - peerMonthly) / peerMonthly * 100).round();
    final bars = monthlyBars(list);
    final lastBars = bars.length > 6 ? bars.sublist(bars.length - 6) : bars;

    return [
      SizedBox(
        height: 64,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: active.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final a = active[i];
            final on = a.id == sel.id;
            final w = s.lastWeight(a);
            return Material(
              color: on ? C.leafBg : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: on ? C.green : C.border, width: 2)),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _selected = a.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      AppIcon(Ic.forSpecies(a.species), size: 24, color: C.rust),
                      const SizedBox(width: 8),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_short(a.tag), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                          Text(w == null ? '—' : fmtKg(w), style: const TextStyle(fontSize: 12, color: C.muted)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 12),
      AppCard(
        child: Row(
          children: [
            IconTile(Ic.forSpecies(sel.species), fg: C.green, bg: C.leafBg, box: 48, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sel.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('${sel.breed.isEmpty ? Species.label(sel.species) : sel.breed}${g == null ? '' : ' · ${tf('{n} günlük takip', {'n': g.days})}'}',
                      style: const TextStyle(fontSize: 13, color: C.muted)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(t('Toplam artış'), style: TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
                Text(g == null ? '—' : '+${fmtKg(g.totalGain)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.green)),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: StatTile(label: t('Son tartım'), value: list.isEmpty ? '—' : fmtKg(list.last.kg), valueSize: 17)),
          const SizedBox(width: 8),
          Expanded(child: StatTile(label: t('Aylık ort.'), value: g == null ? '—' : '+${fmtKg(g.monthly)}', valueColor: C.green, valueSize: 17)),
          const SizedBox(width: 8),
          Expanded(child: StatTile(label: t('Günlük'), value: g == null ? '—' : '${fmtNum(g.daily, decimals: 2)} kg', valueSize: 17)),
        ],
      ),
      if (diffPct != null) ...[
        const SizedBox(height: 10),
        InfoBanner(
          diffPct >= 0
              ? tf('{sp} ortalamasından %{n} daha hızlı kilo alıyor', {'sp': Species.label(sel.species), 'n': diffPct})
              : tf('{sp} ortalamasından %{n} yavaş — yemini ve sağlığını kontrol edin', {'sp': Species.label(sel.species), 'n': -diffPct}),
          kind: diffPct >= 0 ? BannerKind.ok : BannerKind.error,
          icon: diffPct >= 0 ? Ic.trendUp : Ic.trendDown,
        ),
      ],
      const SizedBox(height: 12),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('Gelişim'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (list.length >= 2) LineChart(values: list.map((w) => w.kg).toList(), labels: list.map((w) => shortDate(w.date)).toList(), height: 180),
            const SizedBox(height: 14),
            Text(t('Her ay ne kadar aldı?'), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            SimpleBars(bars: [for (final b in lastBars) (b.label, b.per30)], valueText: (v) => '+${fmtNum(v)}'),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const AppIcon(Ic.scale, size: 24, color: C.blue),
                const SizedBox(width: 8),
                Expanded(child: Text(tf('{tag} için yeni tartım', {'tag': _short(sel.tag)}), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
              ],
            ),
            const SizedBox(height: 8),
            DateField(
              value: _date,
              firstDate: DateTime(2000),
              lastDate: today(),
              onChanged: (d) {
                if (d != null) setState(() => _date = d);
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _kg,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: numberFormatters,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(hintText: t('Kilo (kg)')),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _save(s, sel, list),
                  style: FilledButton.styleFrom(minimumSize: const Size(96, 56)),
                  child: Text(t('Kaydet')),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(t('Gerçek tartım olarak kaydedilir.'), style: TextStyle(fontSize: 12, color: C.muted)),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = list.length - 1; i >= 0; i--)
              InkWell(
                onLongPress: () async {
                  final ok = await confirm(context,
                      title: t('Tartımı sil'), message: tf('{item} silinsin mi?', {'item': '${fmtIsoDate(list[i].date)} · ${fmtKg(list[i].kg)}'}), ok: t('Sil'), danger: true);
                  if (ok) await s.deleteWeighing(list[i]);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(border: i == list.length - 1 ? null : const Border(top: BorderSide(color: C.line))),
                  child: Row(
                    children: [
                      SizedBox(width: 100, child: Text(fmtIsoDate(list[i].date), style: const TextStyle(color: C.muted))),
                      Expanded(child: Text(fmtKg(list[i].kg), style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text(
                        i == 0 ? t('İlk') : '${list[i].kg - list[i - 1].kg >= 0 ? '+' : ''}${fmtNum(list[i].kg - list[i - 1].kg, decimals: 1)}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: C.green),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      if (list.isNotEmpty)
        Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(t('Yanlış girilen tartımı silmek için üzerine basılı tutun.'), style: TextStyle(fontSize: 12, color: C.muted)),
        ),
    ];
  }

  String _short(String tag) {
    final parts = tag.split(RegExp(r'[^0-9A-Za-z]+')).where((p) => p.isNotEmpty).toList();
    return parts.isEmpty ? tag : parts.last;
  }

  Future<void> _save(AppStore s, Animal a, List<Weighing> list) async {
    final v = parseNum(_kg.text);
    if (v == null || v <= 0) {
      showSnack(context, t('Kiloyu girin.'));
      return;
    }
    if (list.isNotEmpty) {
      final last = list.last.kg;
      if (v < last * 0.8 || v > last * 1.3) {
        final ok = await confirm(
          context,
          title: t('Kilo çok farklı görünüyor'),
          message: tf('Son tartım {last} idi. {kg} doğru mu?', {'last': fmtKg(last), 'kg': fmtKg(v)}),
          ok: t('Evet, doğru'),
        );
        if (!ok) return;
      }
    }
    await s.addWeighing(a.id!, toIso(_date), v);
    _kg.clear();
    if (mounted) {
      FocusScope.of(context).unfocus();
      showSnack(context, tf('{tag} kaydedildi', {'tag': '${a.tag}: ${fmtKg(v)}'}));
    }
  }
}
