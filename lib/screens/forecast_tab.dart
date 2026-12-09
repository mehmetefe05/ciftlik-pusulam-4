import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/predictions.dart';
import '../data/store.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/nutrition.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'terms_screen.dart';
import 'animal_form_screen.dart';

// ====================================================================== Tahmin sekmesi

/// Hayvan detayındaki "Tahmin" sekmesi: canlı ağırlık ve süt için beklenen / gerçekleşen karşılaştırması.
class ForecastTab extends StatelessWidget {
  final Animal animal;
  const ForecastTab({super.key, required this.animal});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final g = s.growthForecast(animal);
    final m = s.milkForecast(animal);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBanner(
          t('Bu değerler bilimsel beslenme modellerine dayanan tahminlerdir, kesin sonuç değildir. Hastalık, sıcaklık stresi, genetik ve bireysel farklılıklar hesaba katılamaz.'),
          kind: BannerKind.warn,
        ),
        const SizedBox(height: 14),
        _GrowthSection(animal: animal, g: g),
        if (m.applicable) ...[
          const SizedBox(height: 18),
          _MilkSection(animal: animal, m: m),
        ],
        const SizedBox(height: 14),
        if (animal.isActive)
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnimalFormScreen(existing: animal))),
            icon: const Icon(Icons.edit_outlined),
            label: Text(t('Eksik bilgileri tamamla')),
          ),
        const SizedBox(height: 10),
        Text(
          t('Hesap yöntemi: sığır ve mandada NRC (2000) net enerji ve metabolik protein sistemi, süt hayvanında NRC (2001), koyun ve keçide NRC (2007); laktasyon eğrisi Wood (1967); yaşa göre gelişim ırkın doğum ve ergin ağırlığından büyüme eğrisi. Yem değerleri, girilmemişse NRC/Feedipedia tablo ortalamalarıdır.'),
          style: const TextStyle(fontSize: 11.5, color: C.muted, height: 1.4),
        ),
        const EstimateNote(),
      ],
    );
  }
}

// ---------------------------------------------------------------------- Canlı ağırlık

class _GrowthSection extends StatelessWidget {
  final Animal animal;
  final GrowthForecast g;
  const _GrowthSection({required this.animal, required this.g});

  @override
  Widget build(BuildContext context) {
    final r = g.ration;
    final ratio = g.ratio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: SectionTitle(t('Canlı ağırlık tahmini'))),
            ReliabilityBadge(g.reliability),
          ],
        ),
        const SizedBox(height: 6),
        // ---- 1. Yaşa göre beklenen / gerçekleşen
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(t('Yaşa göre beklenen ve gerçekleşen')),
              if (g.currentKg == null)
                _muted(t('Tartım olmadan karşılaştırma yapılamaz.'))
              else if (g.expectedAtWeighing == null)
                _muted(t('Irk referansı veya doğum tarihi olmadığı için yaşa göre beklenen kilo hesaplanamadı. Gerçek kilo artışı Kilo sekmesinde görünür.'))
              else ...[
                CompareBlock(
                  unit: 'kg',
                  expected: g.expectedAtWeighing!,
                  actual: g.currentKg!,
                  expectedLabel: tf('Beklenen ({age})', {'age': _ageLabel(animal, g.weighDate)}),
                  actualLabel: tf('Gerçekleşen (tartım {date})', {'date': fmtIsoDate(g.weighDate)}),
                ),
                const Divider(height: 18),
                KeyValueRow(t('Sonraki 30 gün tahmini'), g.in30 == null ? '—' : fmtKg(g.in30!), bold: true),
                if (g.expectedIn30 != null) KeyValueRow(t('30 gün sonra yaşa göre beklenen'), fmtKg(g.expectedIn30!)),
                if (ratio != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${tf('Referans: {breed} · {sex}. Hedef aralığı beklenenin ±%10\'u.', {'breed': g.breed!.name, 'sex': t(animal.sex)})} ${breedSourceText(g.breed!)}',
                      style: const TextStyle(fontSize: 11.5, color: C.muted),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        // ---- 2. Günlük artış: rasyon (teorik) / tartımlar (gerçek)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(t('Günlük kilo artışı: rasyon ve gerçek')),
              if (r == null)
                _muted(animal.isActive
                    ? t('Rasyona göre tahmin için grubun rasyonu ve hayvanın tartımı gerekli.')
                    : t('Arşivdeki hayvan için rasyon tahmini yapılmaz.'))
              else ...[
                KeyValueRow(t('Rasyonun destekleyebileceği'), '${fmtSignedKg(r.adg)} / ${t('gün')}', bold: true),
                Text(_limitingText(r.limiting), style: const TextStyle(fontSize: 12, color: C.muted)),
                const SizedBox(height: 4),
                KeyValueRow(t('Tartımlarda gerçekleşen (son iki tartım)'), g.actualAdg == null ? t('En az iki tartım gerekli') : '${fmtSignedKg(g.actualAdg!, decimals: 2)} / ${t('gün')}'),
                if (g.actualAdg != null && r.adg > 0.02) ...[
                  const Divider(height: 18),
                  CompareBlock(
                    unit: 'kg',
                    decimals: 2,
                    expected: r.adg,
                    actual: g.actualAdg!,
                    expectedLabel: t('Beklenen (rasyon)'),
                    actualLabel: t('Gerçekleşen (son iki tartım)'),
                    compact: true,
                  ),
                ],
                const Divider(height: 18),
                KeyValueRow(t('Beklenen aylık artış (rasyon)'), fmtSignedKg(r.adg * 30)),
                if (g.actualAdg != null) KeyValueRow(t('Gerçek gidişle aylık artış'), fmtSignedKg(g.actualAdg! * 30)),
                const SizedBox(height: 6),
                RationSummary(n: g.nutrition!, dmiUsed: r.dmiUsed, capacity: r.dmiCapacity),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        // ---- 3. Hedef kilo
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(t('Hedef kilo')),
              if (g.target == null || g.currentKg == null)
                _muted(t('Hedef kilo veya güncel tartım yok. Hayvan formuna hedef kilo yazabilirsiniz.'))
              else ...[
                KeyValueRow(_targetLabel(g.targetSource), fmtKg(g.target!), bold: true),
                KeyValueRow(t('Mevcut canlı ağırlık'), fmtKg(g.currentKg!)),
                KeyValueRow(t('Hedefe kalan'), g.remaining! <= 0 ? t('Hedefe ulaştı') : fmtKg(g.remaining!)),
                const SizedBox(height: 4),
                Bar(fraction: math.min(1.0, g.percentOfTarget! / 100), color: C.green),
                const SizedBox(height: 4),
                Text(tf('Hedefin %{n}\'i', {'n': fmtNum(g.percentOfTarget!, decimals: 0)}),
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.ink2)),
                const Divider(height: 18),
                KeyValueRow(t('Gerçek gidişle hedefe'), _daysText(g.daysToTarget(g.actualAdg))),
                KeyValueRow(t('Rasyona göre hedefe'), _daysText(g.daysToTarget(r?.adg))),
              ],
            ],
          ),
        ),
        MissingList(rel: g.reliability, warnings: g.warnings),
      ],
    );
  }
}

// ---------------------------------------------------------------------- Süt

class _MilkSection extends StatelessWidget {
  final Animal animal;
  final MilkForecast m;
  const _MilkSection({required this.animal, required this.m});

  @override
  Widget build(BuildContext context) {
    final sup = m.support;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: SectionTitle(t('Süt verimi tahmini'))),
            ReliabilityBadge(m.reliability),
          ],
        ),
        const SizedBox(height: 6),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(m.dim == null
                  ? t('Laktasyon')
                  : tf('Laktasyonun {n}. günü · {p}. laktasyon', {'n': m.dim!, 'p': m.parity})),
              if (m.gestDay != null)
                Text(tf('Gebeliğin {n}. günü', {'n': m.gestDay!}), style: const TextStyle(fontSize: 12.5, color: C.muted)),
              if (m.dryPeriod) ...[
                const SizedBox(height: 6),
                InfoBanner(t('Laktasyon süresi doldu veya kuruya çıkma dönemi: beklenen süt sıfır kabul edildi.'), kind: BannerKind.info),
              ],
              const SizedBox(height: 6),
              if (m.curve == null)
                _muted(t('Beklenen eğri için ırk (süt ırkı) ve son doğum tarihi gerekli.'))
              else ...[
                if (m.actual != null && m.expectedToday != null && m.expectedToday! > 0)
                  CompareBlock(
                    unit: 'lt',
                    decimals: 1,
                    expected: m.expectedToday!,
                    actual: m.actual!,
                    expectedLabel: t('Beklenen günlük süt'),
                    actualLabel: t('Gerçekleşen (son 7 gün ort.)'),
                  )
                else ...[
                  KeyValueRow(t('Beklenen günlük süt'), '${fmtNum(m.expectedToday ?? 0, decimals: 1)} lt', bold: true),
                  KeyValueRow(t('Gerçekleşen günlük süt'), m.actual == null ? t('Süt kaydı yok') : '${fmtNum(m.actual!, decimals: 1)} lt'),
                ],
                const Divider(height: 18),
                KeyValueRow(t('Tahmini aylık süt (önümüzdeki 30 gün)'), '${fmtNum(m.next30 ?? 0)} lt', bold: true),
                KeyValueRow(tf('Tahmini laktasyon toplamı ({n} gün)', {'n': m.curve!.days}), '${fmtNum(m.lactationTotal ?? 0)} lt'),
                KeyValueRow(t('Zirve günü (beklenen)'), tf('{n}. gün', {'n': m.curve!.peakDay})),
                if (m.breed != null) Text(breedSourceText(m.breed!), style: const TextStyle(fontSize: 11.5, color: C.muted)),
                if (m.individualFactor != null)
                  Text(
                    tf('Sonraki dönem tahmini, bu hayvanın beklenenin %{n}\'i oranında süt verdiği varsayılarak yapıldı.',
                        {'n': fmtNum(m.individualFactor! * 100, decimals: 0)}),
                    style: const TextStyle(fontSize: 11.5, color: C.muted),
                  ),
                const SizedBox(height: 12),
                Text(t('Laktasyon eğrisi'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                LactationChart(m: m),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 14,
                  children: [
                    _legend(C.blue, t('Beklenen')),
                    _legend(C.green, t('Gerçek (haftalık ort.)')),
                    _legend(C.rust, t('Bugün')),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(t('Rasyonun destekleyebileceği süt')),
              if (sup == null)
                _muted(t('Grubun rasyonu girilmemiş; rasyona göre süt hesaplanamadı.'))
              else ...[
                KeyValueRow(t('Rasyona göre'), '${fmtNum(sup.milk, decimals: 1)} lt / ${t('gün')}', bold: true),
                Text(_limitingText(sup.limiting), style: const TextStyle(fontSize: 12, color: C.muted)),
                KeyValueRow(t('Enerjiye göre'), '${fmtNum(sup.milkEnergy, decimals: 1)} lt'),
                KeyValueRow(t('Proteine göre'), '${fmtNum(sup.milkProtein, decimals: 1)} lt'),
                if (m.actual != null && sup.milk > 0) ...[
                  const Divider(height: 18),
                  CompareBlock(
                    unit: 'lt',
                    decimals: 1,
                    expected: sup.milk,
                    actual: m.actual!,
                    expectedLabel: t('Rasyona göre'),
                    actualLabel: t('Gerçekleşen'),
                    compact: true,
                  ),
                ],
                const SizedBox(height: 6),
                RationSummary(n: m.nutrition!, dmiUsed: null, capacity: sup.dmiCapacity),
                const SizedBox(height: 4),
                Text(tf('Süt yağı %{f}, protein %{p} ile hesaplandı.', {'f': fmtNum(m.fat, decimals: 2), 'p': fmtNum(m.protein, decimals: 2)}),
                    style: const TextStyle(fontSize: 11.5, color: C.muted)),
              ],
            ],
          ),
        ),
        MissingList(rel: m.reliability, warnings: m.warnings),
      ],
    );
  }
}

// ====================================================================== Kilo sekmesi: yaşa göre gelişim

/// Kilo sekmesindeki "Yaşa göre gelişim" kartı.
class AgeGrowthCard extends StatelessWidget {
  final Animal animal;
  const AgeGrowthCard({super.key, required this.animal});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final g = s.growthForecast(animal);
    final age = ageText(animal.birthDate);
    final level = g.level;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(t('Yaşa göre gelişim'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              if (level != null) LevelPill(level),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            age == null ? t('Doğum tarihi girilmemiş; yaş hesaplanamıyor.') : tf('Yaş: {age} (her gün kendiliğinden güncellenir)', {'age': age}),
            style: const TextStyle(fontSize: 13, color: C.ink2),
          ),
          const SizedBox(height: 6),
          if (g.expectedAtWeighing != null && g.currentKg != null) ...[
            Text(
              tf('{breed} {sex} için bu yaşta beklenen ~{exp} (normal aralık {lo}–{hi}). Son tartım {kg}, beklenenin %{p}\'i.', {
                'breed': g.breed!.name,
                'sex': t(animal.sex).toLowerCase(),
                'exp': fmtKg(g.expectedAtWeighing!),
                'lo': fmtNum(g.expectedAtWeighing! * 0.85),
                'hi': fmtNum(g.expectedAtWeighing! * 1.15),
                'kg': fmtKg(g.currentKg!),
                'p': fmtNum(g.ratio! * 100),
              }),
              style: const TextStyle(fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 2),
            Text(breedSourceText(g.breed!), style: const TextStyle(fontSize: 11.5, color: C.muted)),
            const SizedBox(height: 10),
            GrowthRefChart(animal: animal, breed: g.breed!),
            const SizedBox(height: 4),
            Wrap(
              spacing: 14,
              children: [
                _legend(C.blue, t('Irk referansı')),
                _legend(C.leafBg, t('Normal aralık (±%15)')),
                _legend(C.green, t('Tartımlar')),
              ],
            ),
          ] else
            Text(
              g.breed == null
                  ? t('Bu ırk için referans veri yok (ırk boş, tanınmadı veya melez). Kesin gelişim değerlendirmesi yapılmadı; yalnızca gerçek kilo artışı gösteriliyor.')
                  : (animal.birthDate == null
                      ? t('Yaşa göre değerlendirme için hayvanın doğum tarihini girin.')
                      : t('Yaşa göre değerlendirme için en az bir tartım gerekli.')),
              style: const TextStyle(fontSize: 13, color: C.muted, height: 1.4),
            ),
        ],
      ),
    );
  }
}

// ====================================================================== Ortak parçalar

String _ageLabel(Animal a, String? weighDate) {
  if (a.birthDate == null || weighDate == null) return '—';
  final m = daysBetween(fromIso(a.birthDate!), fromIso(weighDate)) / 30.4375;
  if (m < 1) return tf('{n} günlük', {'n': daysBetween(fromIso(a.birthDate!), fromIso(weighDate))});
  if (m < 24) return tf('{n} aylık', {'n': m.floor()});
  final y = m ~/ 12, mm = (m % 12).floor();
  return mm == 0 ? tf('{n} yaş', {'n': y}) : tf('{y} yaş {m} aylık', {'y': y, 'm': mm});
}

/// Irk referansının kaynağı (yoksa doğrulanmadı uyarısı).
String breedSourceText(BreedRef b) =>
    b.verified ? tf('Kaynak: {src}.', {'src': b.src}) : t('Bu ırkın değerleri kaynakla doğrulanmadı (tipik değer).');

String _limitingText(String l) => switch (l) {
      'protein' => t('Sınırlayan besin: protein (rasyonun proteini enerjisine göre yetersiz).'),
      'maintenance' => t('Rasyon bakım ihtiyacını karşılamıyor.'),
      _ => t('Sınırlayan besin: enerji.'),
    };

String _targetLabel(String src) => switch (src) {
      'user' => t('Hedef kilo (sizin girdiğiniz)'),
      'slaughter' => t('Hedef kilo (ırkın tipik besi sonu)'),
      _ => t('Hedef kilo (ırkın ergin ağırlığı)'),
    };

String _daysText(int? d) {
  if (d == null) return t('Hesaplanamadı');
  if (d == 0) return t('Hedefe ulaştı');
  final date = today().add(Duration(days: d));
  return tf('~{n} gün ({date})', {'n': d, 'date': fmtDate(date)});
}

Widget _cardTitle(String s) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(s, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
    );

Widget _muted(String s) => Text(s, style: const TextStyle(fontSize: 13, color: C.muted, height: 1.4));

Widget _legend(Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3), border: Border.all(color: C.border))),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11.5, color: C.ink2, fontWeight: FontWeight.w600)),
      ],
    );

/// Beklenen / gerçekleşen / fark / yüzde / ulaşma oranı / durum.
class CompareBlock extends StatelessWidget {
  final String unit;
  final double expected, actual;
  final String expectedLabel, actualLabel;
  final int decimals;
  final bool compact;
  const CompareBlock({
    super.key,
    required this.unit,
    required this.expected,
    required this.actual,
    required this.expectedLabel,
    required this.actualLabel,
    this.decimals = 1,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final diff = actual - expected;
    final ratio = expected == 0 ? null : actual / expected;
    final st = ratio == null ? null : targetStatus(ratio);
    String v(double x) => '${fmtNum(x, decimals: decimals)} $unit';
    final sign = diff >= 0 ? '+' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!compact) ...[
          KeyValueRow(expectedLabel, v(expected)),
          KeyValueRow(actualLabel, v(actual), bold: true),
        ],
        KeyValueRow(t('Fark'), '$sign${v(diff)}', valueColor: diff >= 0 ? C.green : C.red),
        if (ratio != null) ...[
          KeyValueRow(t('Yüzdesel fark'), '$sign%${fmtNum((ratio - 1) * 100, decimals: 0)}', valueColor: diff >= 0 ? C.green : C.red),
          KeyValueRow(t('Beklenene ulaşma oranı'), '%${fmtNum(ratio * 100, decimals: 0)}'),
        ],
        if (st != null) ...[
          const SizedBox(height: 4),
          StatusPill(st),
        ],
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  final TargetStatus st;
  const StatusPill(this.st, {super.key});

  @override
  Widget build(BuildContext context) => switch (st) {
        TargetStatus.below => Pill(t('Hedefin altında'), bg: C.redBg, fg: C.red),
        TargetStatus.within => Pill(t('Hedef aralığında')),
        TargetStatus.above => Pill(t('Hedefin üzerinde'), bg: C.blueBg, fg: C.blue),
      };
}

class LevelPill extends StatelessWidget {
  final GrowthLevel level;
  const LevelPill(this.level, {super.key});

  @override
  Widget build(BuildContext context) => switch (level) {
        GrowthLevel.low => Pill(t('Gelişim düşük'), bg: C.redBg, fg: C.red),
        GrowthLevel.normal => Pill(t('Gelişim normal')),
        GrowthLevel.high => Pill(t('Gelişim yüksek'), bg: C.blueBg, fg: C.blue),
      };
}

class ReliabilityBadge extends StatelessWidget {
  final Reliability rel;
  const ReliabilityBadge(this.rel, {super.key});

  @override
  Widget build(BuildContext context) => switch (rel.level) {
        'high' => Pill(tf('Güvenilirlik: yüksek ({n})', {'n': rel.score})),
        'medium' => Pill(tf('Güvenilirlik: orta ({n})', {'n': rel.score}), bg: C.warnBg, fg: C.warnInk),
        _ => Pill(tf('Güvenilirlik: düşük ({n})', {'n': rel.score}), bg: C.redBg, fg: C.red),
      };
}

/// Rasyonun hayvan başı besin değerleri.
class RationSummary extends StatelessWidget {
  final RationNutrition n;
  final double? dmiUsed;
  final double? capacity;
  const RationSummary({super.key, required this.n, required this.dmiUsed, required this.capacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('Rasyon (hayvan başı / gün)'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: C.ink2)),
          const SizedBox(height: 4),
          Text(
            tf('Yem {asfed} · kuru madde {dm} · ME {me} MJ/kg KM · ham protein %{cp} · NDF %{ndf}', {
              'asfed': fmtKg(n.asFedKg),
              'dm': fmtKg(n.dmKg),
              'me': fmtNum(n.meDensity, decimals: 1),
              'cp': fmtNum(n.cpPct, decimals: 1),
              'ndf': fmtNum(n.ndfPct, decimals: 0),
            }),
            style: const TextStyle(fontSize: 12, color: C.ink2, height: 1.4),
          ),
          if (capacity != null)
            Text(tf('Tahmini kuru madde tüketim kapasitesi: {kg}', {'kg': fmtKg(capacity!)}),
                style: const TextStyle(fontSize: 12, color: C.muted)),
          if (dmiUsed != null && (dmiUsed! - n.dmKg).abs() > 0.05)
            Text(tf('Hesapta kullanılan kuru madde: {kg}', {'kg': fmtKg(dmiUsed!)}), style: const TextStyle(fontSize: 12, color: C.muted)),
        ],
      ),
    );
  }
}

/// Eksik bilgiler ve uyarılar.
class MissingList extends StatelessWidget {
  final Reliability rel;
  final List<String> warnings;
  const MissingList({super.key, required this.rel, required this.warnings});

  @override
  Widget build(BuildContext context) {
    if (rel.missing.isEmpty && warnings.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (rel.missing.isNotEmpty) ...[
              Row(
                children: [
                  const AppIcon(Ic.info, size: 18, color: C.warnInk),
                  const SizedBox(width: 6),
                  Text(t('Eksik veya varsayılan bilgiler'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 4),
              for (var i = 0; i < rel.missing.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('• ${tf(rel.missing[i], rel.missingArgs[i])}', style: const TextStyle(fontSize: 12.5, color: C.ink2, height: 1.35)),
                ),
            ],
            if (warnings.isNotEmpty) ...[
              if (rel.missing.isNotEmpty) const SizedBox(height: 10),
              Row(
                children: [
                  const AppIcon(Ic.warn, size: 18, color: C.red),
                  const SizedBox(width: 6),
                  Text(t('Uyarılar'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                ],
              ),
              for (final w in warnings)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('• ${t(w)}', style: const TextStyle(fontSize: 12.5, color: C.ink2, height: 1.35)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

// ====================================================================== Grafikler

TextPainter _tp(String s, {double size = 10, Color color = C.muted, FontWeight w = FontWeight.w600}) =>
    TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: w)), textDirection: TextDirection.ltr)
      ..layout();

/// Yaşa göre referans eğrisi (±%15 bant) ve tartımlar.
class GrowthRefChart extends StatelessWidget {
  final Animal animal;
  final BreedRef breed;
  const GrowthRefChart({super.key, required this.animal, required this.breed});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final birth = fromIso(animal.birthDate!);
    final pts = [
      for (final w in s.weighingsOf(animal.id!)) (daysBetween(birth, fromIso(w.date)) / 30.4375, w.kg),
    ];
    final ageNow = daysBetween(birth, today()) / 30.4375;
    return SizedBox(
      height: 190,
      width: double.infinity,
      child: CustomPaint(painter: _GrowthRefPainter(breed, animal.sex, pts, ageNow)),
    );
  }
}

class _GrowthRefPainter extends CustomPainter {
  final BreedRef breed;
  final String sex;
  final List<(double, double)> pts;
  final double ageNow;
  _GrowthRefPainter(this.breed, this.sex, this.pts, this.ageNow);

  @override
  void paint(Canvas canvas, Size size) {
    var maxAge = math.max(ageNow + 2, 6.0);
    for (final p in pts) {
      maxAge = math.max(maxAge, p.$1 + 1);
    }
    var maxW = refWeightAt(breed, sex, maxAge) * 1.2;
    for (final p in pts) {
      maxW = math.max(maxW, p.$2 * 1.1);
    }
    const left = 38.0, bottom = 20.0, top = 8.0, right = 8.0;
    final w = size.width - left - right, h = size.height - top - bottom;
    double x(double a) => left + a / maxAge * w;
    double y(double kg) => top + h - kg / maxW * h;

    final grid = Paint()
      ..color = C.border
      ..strokeWidth = 1;
    for (var k = 0; k <= 4; k++) {
      final v = maxW * k / 4;
      canvas.drawLine(Offset(left, y(v)), Offset(size.width - right, y(v)), grid);
      final tp = _tp(fmtNum(v));
      tp.paint(canvas, Offset(left - 4 - tp.width, y(v) - tp.height / 2));
    }
    // x ekseni: ay
    final step = maxAge <= 12 ? 2 : (maxAge <= 36 ? 6 : 12);
    for (var a = 0; a <= maxAge; a += step) {
      final tp = _tp(tf('{n} ay', {'n': a}));
      tp.paint(canvas, Offset(math.min(x(a.toDouble()) - tp.width / 2, size.width - tp.width), size.height - tp.height));
    }
    // ±%15 bant ve referans çizgisi
    final band = Path();
    final line = Path();
    const n = 60;
    for (var i = 0; i <= n; i++) {
      final a = maxAge * i / n;
      final r = refWeightAt(breed, sex, a);
      if (i == 0) {
        band.moveTo(x(a), y(r * 1.15));
        line.moveTo(x(a), y(r));
      } else {
        band.lineTo(x(a), y(r * 1.15));
        line.lineTo(x(a), y(r));
      }
    }
    for (var i = n; i >= 0; i--) {
      final a = maxAge * i / n;
      band.lineTo(x(a), y(refWeightAt(breed, sex, a) * 0.85));
    }
    band.close();
    canvas.drawPath(band, Paint()..color = C.leafBg);
    canvas.drawPath(
        line,
        Paint()
          ..color = C.blue
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);
    // bugün
    final nowX = x(ageNow);
    for (double dy = top; dy < top + h; dy += 8) {
      canvas.drawLine(Offset(nowX, dy), Offset(nowX, dy + 4), Paint()
        ..color = C.rust
        ..strokeWidth = 1.5);
    }
    // tartımlar
    final dots = Paint()..color = C.green;
    final ring = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (pts.length > 1) {
      final p = Path()..moveTo(x(pts.first.$1), y(pts.first.$2));
      for (final q in pts.skip(1)) {
        p.lineTo(x(q.$1), y(q.$2));
      }
      canvas.drawPath(
          p,
          Paint()
            ..color = C.green
            ..strokeWidth = 2.5
            ..style = PaintingStyle.stroke);
    }
    for (final q in pts) {
      canvas.drawCircle(Offset(x(q.$1), y(q.$2)), 5, dots);
      canvas.drawCircle(Offset(x(q.$1), y(q.$2)), 5, ring);
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthRefPainter old) => old.pts != pts || old.ageNow != ageNow;
}

/// Beklenen laktasyon eğrisi, gerçek haftalık ortalamalar ve bugünkü laktasyon günü.
class LactationChart extends StatelessWidget {
  final MilkForecast m;
  const LactationChart({super.key, required this.m});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 180, width: double.infinity, child: CustomPaint(painter: _LactPainter(m)));
}

class _LactPainter extends CustomPainter {
  final MilkForecast m;
  _LactPainter(this.m);

  @override
  void paint(Canvas canvas, Size size) {
    final c = m.curve!;
    final days = c.days;
    final pf = pregnancyMilkFactor;
    double exp(int d) {
      final g = m.gestDay == null || m.dim == null ? null : m.gestDay! + (d - m.dim!);
      return c.at(d) * pf(m.breed!.species, g);
    }

    var maxY = 0.0;
    for (var d = 1; d <= days; d++) {
      maxY = math.max(maxY, exp(d));
    }
    for (final v in m.actualByDim.values) {
      maxY = math.max(maxY, v);
    }
    maxY = maxY <= 0 ? 1 : maxY * 1.15;
    const left = 34.0, bottom = 20.0, top = 8.0, right = 8.0;
    final w = size.width - left - right, h = size.height - top - bottom;
    double x(num d) => left + d / days * w;
    double y(double v) => top + h - v / maxY * h;
    final grid = Paint()
      ..color = C.border
      ..strokeWidth = 1;
    for (var k = 0; k <= 4; k++) {
      final v = maxY * k / 4;
      canvas.drawLine(Offset(left, y(v)), Offset(size.width - right, y(v)), grid);
      final tp = _tp(fmtNum(v, decimals: v < 10 ? 1 : 0));
      tp.paint(canvas, Offset(left - 4 - tp.width, y(v) - tp.height / 2));
    }
    final stepD = days > 200 ? 60 : 30;
    for (var d = 0; d <= days; d += stepD) {
      final tp = _tp(tf('{n}. gün', {'n': d}));
      tp.paint(canvas, Offset(math.min(x(d) - tp.width / 2, size.width - tp.width).clamp(0.0, size.width).toDouble(), size.height - tp.height));
    }
    final path = Path()..moveTo(x(1), y(exp(1)));
    for (var d = 2; d <= days; d++) {
      path.lineTo(x(d), y(exp(d)));
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = C.blue
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke);
    if (m.dim != null && m.dim! <= days) {
      final nx = x(m.dim!);
      for (double dy = top; dy < top + h; dy += 8) {
        canvas.drawLine(Offset(nx, dy), Offset(nx, dy + 4), Paint()
          ..color = C.rust
          ..strokeWidth = 1.5);
      }
    }
    final dot = Paint()..color = C.green;
    m.actualByDim.forEach((d, v) => canvas.drawCircle(Offset(x(d), y(v)), 4.5, dot));
  }

  @override
  bool shouldRepaint(covariant _LactPainter old) => old.m != m;
}
