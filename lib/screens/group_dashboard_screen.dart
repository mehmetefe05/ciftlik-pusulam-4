// Grup panosu: bir besleme grubunun rasyonu, rasyonun desteklediği ve gerçekleşen kilo artışı,
// yaşa göre gelişim dağılımı ve son 30 günün yem maliyeti tek ekranda.
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/predictions.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/nutrition.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'terms_screen.dart';
import 'animal_detail_screen.dart';
import 'forecast_tab.dart';
import '../logic/monetization_config.dart';
import 'premium_screen.dart';

class GroupDashboardScreen extends StatelessWidget {
  final String group;
  const GroupDashboardScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final animals = s.animalsInGroup(group);
    final nut = s.rationNutritionOf(group);
    final costHead = s.rationCostPerHead(group);

    // Hayvan bazında tahminler
    final rows = <(Animal, GrowthForecast)>[for (final a in animals) (a, s.growthForecast(a))];
    final withActual = rows.where((r) => r.$2.actualAdg != null).toList();
    final withRation = rows.where((r) => r.$2.ration != null).toList();
    double? avg(Iterable<double> v) => v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
    final actualAvg = avg(withActual.map((r) => r.$2.actualAdg!));
    final rationAvg = avg(withRation.map((r) => r.$2.ration!.adg));
    final levels = <GrowthLevel, int>{};
    for (final r in rows) {
      final l = r.$2.level;
      if (l != null) levels[l] = (levels[l] ?? 0) + 1;
    }
    final leveled = levels.values.fold(0, (a, b) => a + b);

    // Son 30 gün: yem gideri ve kilo artışı
    final to = today();
    final from = to.subtract(const Duration(days: 30));
    var feed30 = 0.0, feedEst30 = 0.0, gain30 = 0.0;
    var gainCount = 0;
    for (final a in animals) {
      final fc = s.feedCostOf(a, from: from, to: to);
      feed30 += fc.total;
      feedEst30 += fc.estimated;
      final ws = s.weighingsOf(a.id!);
      if (ws.length >= 2 && ws.first.date.compareTo(toIso(from)) <= 0 && ws.last.date.compareTo(toIso(from)) > 0) {
        final w0 = s.weightAt(a, fromIso(a.entryDate).isAfter(from) ? fromIso(a.entryDate) : from);
        final w1 = s.weightAt(a, fromIso(ws.last.date));
        if (w0 != null && w1 != null) {
          gain30 += w1 - w0;
          gainCount++;
        }
      }
    }
    final costPerKg = gain30 > 0.5 ? feed30 / gain30 : null;

    // Süt (son 30 gün, bu gruptaki hayvanlar + gruba yazılan toplu kayıtlar)
    final ids = {for (final a in animals) a.id};
    final f30 = toIso(from.add(const Duration(days: 1)));
    var liters30 = 0.0;
    for (final m in s.milk) {
      if (m.date.compareTo(f30) < 0) continue;
      if ((m.animalId != null && ids.contains(m.animalId)) || (m.animalId == null && m.groupName == group)) liters30 += m.liters;
    }

    final species = <String>{for (final a in animals) a.species};
    final unknown = nut.unknownFeeds;

    return PremiumGate(
      feature: PremiumFeature.groupBoard,
      fullScreen: true,
      title: t('Grup panosu'),
      description: t('Rasyonun beklenen ve gerçek kilo artışı, yaşa göre gelişim dağılımı ve kg başı yem maliyeti Premium\'da.'),
      child: Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(group),
            Text(t('Grup panosu'), style: const TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          Row(
            children: [
              Expanded(child: StatTile(label: t('Hayvan'), value: tf('{n} baş', {'n': animals.length}), valueSize: 18)),
              const SizedBox(width: 8),
              Expanded(child: StatTile(label: t('Yem / baş / gün'), value: fmtMoneyExact(costHead), valueSize: 18)),
              const SizedBox(width: 8),
              Expanded(child: StatTile(label: t('Grup / gün'), value: fmtMoney(costHead * animals.length), valueSize: 18)),
            ],
          ),
          if (species.length > 1) ...[
            const SizedBox(height: 10),
            InfoBanner(t('Bu grupta farklı türler var. Rasyon değerlendirmesi her hayvan için kendi türüne göre yapılır, ama tek rasyon hepsine uymayabilir.')),
          ],
          const SizedBox(height: 14),
          SectionTitle(t('Rasyon')),
          const SizedBox(height: 6),
          if (s.rationOf(group).isEmpty)
            InfoBanner(t('Bu grubun rasyonu girilmemiş. Yem ekranında "Rasyon" butonuyla girin.'), kind: BannerKind.info)
          else ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final r in s.rationOf(group))
                    KeyValueRow(s.feedById(r.feedId)!.name,
                        '${fmtKg(r.kgPerHead)} · ${fmtMoneyExact(r.kgPerHead * s.feedById(r.feedId)!.pricePerKg)}'),
                  if (!nut.isEmpty) ...[
                    const Divider(height: 18),
                    RationSummary(n: nut, dmiUsed: null, capacity: null),
                  ],
                  if (unknown.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(tf('Besin değeri bilinmeyen yemler hesaba katılmadı: {list}. Yem ekranından değerlerini girin.', {'list': unknown.join(', ')}),
                        style: const TextStyle(fontSize: 12, color: C.warnInk)),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SectionTitle(t('Rasyon işe yarıyor mu?')),
          const SizedBox(height: 6),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyValueRow(t('Rasyonun desteklediği günlük artış (ort.)'),
                    rationAvg == null ? '—' : fmtSignedKg(rationAvg, decimals: 2), valueColor: C.blue),
                KeyValueRow(t('Tartımlarda gerçekleşen (son iki tartım, ort.)'),
                    actualAvg == null ? '—' : fmtSignedKg(actualAvg, decimals: 2),
                    valueColor: actualAvg == null || rationAvg == null
                        ? C.ink
                        : (actualAvg < rationAvg * 0.9 ? C.red : (actualAvg > rationAvg * 1.1 ? C.blue : C.green))),
                const SizedBox(height: 4),
                Text(
                  rationAvg == null || actualAvg == null
                      ? t('Karşılaştırma için rasyon besin değerleri ve en az iki tartım gerekli.')
                      : actualAvg < rationAvg * 0.9
                          ? t('Gerçek artış rasyonun beklenen artışından %10\'dan fazla düşük. Yemin gerçekten tüketilen miktarını, yem kalitesini ve hayvan sağlığını kontrol edin.')
                          : actualAvg > rationAvg * 1.1
                              ? t('Gerçek artış beklenenden yüksek. Yemlerin besin değerleri tablodakinden iyi olabilir veya hayvanlar telafi büyümesinde olabilir.')
                              : t('Gerçek artış rasyonun beklenen artışıyla uyumlu (±%10).'),
                  style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.35),
                ),
                const SizedBox(height: 4),
                Text(tf('Rasyon hesabı {a} hayvan, gerçek artış {b} hayvan üzerinden. Bilimsel model: NRC.', {'a': withRation.length, 'b': withActual.length}),
                    style: const TextStyle(fontSize: 11.5, color: C.muted)),
              ],
            ),
          ),
          if (leveled > 0) ...[
            const SizedBox(height: 14),
            SectionTitle(t('Yaşa göre gelişim')),
            const SizedBox(height: 6),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentBar(segments: [
                    ((levels[GrowthLevel.low] ?? 0) / leveled, C.red),
                    ((levels[GrowthLevel.normal] ?? 0) / leveled, C.green),
                    ((levels[GrowthLevel.high] ?? 0) / leveled, C.blue),
                  ]),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Pill(tf('Düşük: {n}', {'n': levels[GrowthLevel.low] ?? 0}), bg: C.redBg, fg: C.red),
                      Pill(tf('Normal: {n}', {'n': levels[GrowthLevel.normal] ?? 0})),
                      Pill(tf('Yüksek: {n}', {'n': levels[GrowthLevel.high] ?? 0}), bg: C.blueBg, fg: C.blue),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(tf('{n} hayvanda ırk referansı ve doğum tarihi olduğu için yaşa göre değerlendirildi (±%15 normal).', {'n': leveled}),
                      style: const TextStyle(fontSize: 11.5, color: C.muted)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SectionTitle(t('Son 30 gün')),
          const SizedBox(height: 6),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyValueRow(t('Yem gideri'), fmtMoney(feed30)),
                if (feedEst30 > 0.5)
                  Text(
                      feedEst30 >= feed30 - 0.5
                          ? t('Tamamı tahmini (yemleme kaydı yok; rasyondan).')
                          : tf('{x} kadarı tahmini (yemleme kaydı olmayan günler).', {'x': fmtMoney(feedEst30)}),
                      style: const TextStyle(fontSize: 12, color: C.muted)),
                KeyValueRow(t('Kilo artışı (tartılanlar)'), gainCount == 0 ? '—' : tf('{kg} · {n} hayvan', {'kg': fmtKg(gain30), 'n': gainCount})),
                KeyValueRow(t('Kg artış başına yem'), costPerKg == null ? '—' : fmtMoneyExact(costPerKg),
                    bold: costPerKg != null),
                if (gainCount > 0 && gainCount < animals.length)
                  Text(t('Kg başı maliyet sadece dönem başında ve sonrasında tartımı olan hayvanların artışıyla, ama bütün grubun yemiyle hesaplanır; tartılmayan hayvan çoksa yüksek çıkar.'),
                      style: const TextStyle(fontSize: 11.5, color: C.muted)),
                if (liters30 > 0) ...[
                  const Divider(height: 18),
                  KeyValueRow(t('Süt'), '${fmtNum(liters30)} lt'),
                  KeyValueRow(t('Litre başı yem'), fmtMoneyExact(feed30 / liters30)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionTitle(t('Hayvanlar')),
          const SizedBox(height: 6),
          for (final (a, g) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.all(12),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalDetailScreen(animalId: a.id!))),
                child: Row(
                  children: [
                    IconTile(Ic.forSpecies(a.species), fg: C.green, bg: C.leafBg, box: 40, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                          Text(
                            [
                              if (g.currentKg != null) fmtKg(g.currentKg!),
                              if (g.actualAdg != null) tf('gerçek {x}/gün', {'x': fmtSignedKg(g.actualAdg!, decimals: 2)}),
                              if (g.ration != null) tf('rasyon {x}/gün', {'x': fmtSignedKg(g.ration!.adg, decimals: 2)}),
                            ].join(' · '),
                            style: const TextStyle(fontSize: 12.5, color: C.muted),
                          ),
                        ],
                      ),
                    ),
                    if (g.level != null) LevelPill(g.level!),
                    const Icon(Icons.chevron_right, color: C.muted),
                  ],
                ),
              ),
            ),
          const EstimateNote(),
        ],
      ),
    ),
    );
  }
}
