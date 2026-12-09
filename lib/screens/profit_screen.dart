import 'package:flutter/material.dart';

import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'terms_screen.dart';
import '../logic/monetization_config.dart';
import 'premium_screen.dart';

/// Dönemsel kâr / zarar: haftalık, aylık, yıllık; ahır (besleme grubu) bazında.
class ProfitScreen extends StatefulWidget {
  const ProfitScreen({super.key});

  @override
  State<ProfitScreen> createState() => _ProfitScreenState();
}

enum _Period { week, month, year, all }

class _ProfitScreenState extends State<ProfitScreen> {
  _Period _period = _Period.month;
  String? _group;

  DateTime _firstDate(AppStore s) {
    var first = today();
    for (final a in s.animals) {
      final d = fromIso(a.entryDate);
      if (d.isBefore(first)) first = d;
    }
    return first;
  }

  DateTime _from(AppStore s) => switch (_period) {
        _Period.week => today().subtract(const Duration(days: 6)),
        _Period.month => today().subtract(const Duration(days: 29)),
        _Period.year => today().subtract(const Duration(days: 364)),
        _Period.all => _firstDate(s),
      };

  /// Grafik için dönemi parçalara böler: hafta → 7 gün, ay → 5 hafta, yıl/tümü → aylar.
  List<(String, DateTime, DateTime)> _buckets(AppStore s) {
    final end = today();
    switch (_period) {
      case _Period.week:
        return [
          for (var i = 6; i >= 0; i--)
            (shortDate(toIso(end.subtract(Duration(days: i)))).split(' ').first, end.subtract(Duration(days: i)), end.subtract(Duration(days: i))),
        ];
      case _Period.month:
        return [
          for (var i = 4; i >= 0; i--)
            (
              shortDate(toIso(end.subtract(Duration(days: i * 7 + 6)))),
              end.subtract(Duration(days: i * 7 + 6)),
              end.subtract(Duration(days: i * 7)),
            ),
        ];
      case _Period.year:
      case _Period.all:
        final from = _from(s);
        var months = (end.year - from.year) * 12 + end.month - from.month + 1;
        if (_period == _Period.year) months = 12;
        if (months < 1) months = 1;
        if (months > 24) months = 24;
        return [
          for (var i = months - 1; i >= 0; i--)
            () {
              final m0 = DateTime(end.year, end.month - i, 1);
              final m1 = DateTime(end.year, end.month - i + 1, 0);
              return (monthsShort[m0.month - 1], m0, m1.isAfter(end) ? end : m1);
            }(),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final groups = s.allGroups;
    if (_group != null && !groups.contains(_group)) _group = null;
    final from = _from(s);
    final p = s.profitFor(from, today(), group: _group);
    final buckets = _buckets(s);
    final bucketData = [for (final b in buckets) (b.$1, s.profitFor(b.$2, b.$3, group: _group))];
    final positive = p.net >= 0;

    return PremiumGate(
      feature: PremiumFeature.profit,
      fullScreen: true,
      title: t('Dönemsel kâr / zarar'),
      description: t('Haftalık, aylık ve yıllık kâr/zarar, ahır ahır karşılaştırma ve gelir-gider grafiği Premium\'da.'),
      child: Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Kâr / Zarar')),
            Text('${fmtDate(from)} – ${fmtDate(today())}', style: const TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          ChoiceRow<_Period>(
            height: 44,
            options: [
              (_Period.week, t('Haftalık')),
              (_Period.month, t('Aylık')),
              (_Period.year, t('Yıllık')),
              (_Period.all, t('Tümü')),
            ],
            selected: _period,
            onSelect: (v) => setState(() => _period = v),
          ),
          if (groups.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final g in <String?>[null, ...groups])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(Icons.groups_2_outlined, size: 18, color: _group == g ? C.green : C.muted),
                        label: Text(g == null ? t('Tüm ahır') : t(g)),
                        selected: _group == g,
                        onSelected: (_) => setState(() => _group = g),
                        labelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _group == g ? C.green : C.ink2),
                        selectedColor: C.leafBg,
                        backgroundColor: Colors.white,
                        showCheckmark: false,
                        side: BorderSide(color: _group == g ? C.green : C.border),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // ---- Net sonuç
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: positive ? C.green : C.redBg, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_group == null ? t('Net kâr / zarar (tüm ahır)') : tf('Net kâr / zarar ({g})', {'g': t(_group!)}),
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: positive ? C.mint : C.red)),
                const SizedBox(height: 2),
                Text(fmtSignedMoney(p.net), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: positive ? C.cream : C.red)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _headStat(t('Gelir'), fmtMoney(p.income), positive)),
                    Expanded(child: _headStat(t('Gider'), fmtMoney(p.expense), positive)),
                  ],
                ),
              ],
            ),
          ),
          if (p.gainKg > 0) ...[
            const SizedBox(height: 10),
            InfoBanner(
              tf('Elde kalan hayvanlar bu dönemde {kg} aldı. Satılmadığı için kâra eklenmedi; bugünkü karkas fiyatıyla değeri yaklaşık {x}.',
                  {'kg': fmtKg(p.gainKg), 'x': fmtMoney(p.gainValue)}),
              kind: BannerKind.ok,
              icon: Ic.trendUp,
            ),
          ],
          const SizedBox(height: 14),

          // ---- Grafik
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('Gelir ve gider'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _legend(C.green, t('Gelir')),
                    const SizedBox(width: 14),
                    _legend(C.red, t('Gider')),
                  ],
                ),
                const SizedBox(height: 10),
                _IncomeExpenseBars(data: [for (final b in bucketData) (b.$1, b.$2.income, b.$2.expense)]),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---- Kalem kalem
          SectionTitle(t('Ayrıntı')),
          const SizedBox(height: 6),
          AppCard(
            child: Column(
              children: [
                KeyValueRow(tf('Hayvan satışı / kesim ({n})', {'n': p.sold}), fmtMoney(p.sales), valueColor: C.green),
                KeyValueRow(t('Süt geliri'), fmtMoney(p.milk), valueColor: C.green),
                const Divider(height: 18),
                KeyValueRow(tf('Hayvan alımı ({n})', {'n': p.bought}), fmtMoney(p.purchases)),
                KeyValueRow(t('Yem'), fmtMoney(p.feed)),
                if (p.feed > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      p.feedEstimated <= 0.5
                          ? t('Yem gideri tamamen yemleme kayıtlarından.')
                          : p.feedEstimated >= p.feed - 0.5
                              ? t('Yem gideri tahmini: yemleme kaydı olmayan günler o günkü rasyon ve fiyattan hesaplandı.')
                              : tf('Yem giderinin {x} kadarı tahmini (yemleme kaydı olmayan günler, rasyondan).', {'x': fmtMoney(p.feedEstimated)}),
                      style: const TextStyle(fontSize: 12, color: C.muted),
                    ),
                  ),
                KeyValueRow(t('Veteriner, aşı, ilaç'), fmtMoney(p.vet)),
                KeyValueRow(t('Diğer giderler'), fmtMoney(p.other)),
                KeyValueRow(t('Kesim giderleri'), fmtMoney(p.slaughterFees)),
                const Divider(height: 18),
                KeyValueRow(t('Net'), fmtSignedMoney(p.net), bold: true, valueColor: positive ? C.green : C.red),
              ],
            ),
          ),

          // ---- Ahır ahır karşılaştırma
          if (_group == null && groups.length > 1) ...[
            const SizedBox(height: 14),
            SectionTitle(t('Ahır ahır')),
            const SizedBox(height: 6),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                children: [
                  for (final g in groups)
                    () {
                      final gp = s.profitFor(from, today(), group: g);
                      return ListTile(
                        dense: true,
                        onTap: () => setState(() => _group = g),
                        leading: const Icon(Icons.groups_2_outlined, color: C.green),
                        title: Text(t(g), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                        subtitle: Text('${t('Gelir')} ${fmtMoney(gp.income)} · ${t('Gider')} ${fmtMoney(gp.expense)}',
                            style: const TextStyle(fontSize: 12)),
                        trailing: Text(fmtSignedMoney(gp.net),
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: gp.net >= 0 ? C.green : C.red)),
                      );
                    }(),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            t('Gelir: dönem içinde satılan/kesilen hayvanlar ve süt. Gider: dönemde alınan hayvanlar, grubun rasyonuna göre yem, sağlık ve diğer giderler. Hayvan alımı alındığı döneme yazıldığı için kısa dönemlerde zarar görünebilir.'),
            style: const TextStyle(fontSize: 12, color: C.muted, height: 1.4),
          ),
          const EstimateNote(),
        ],
      ),
    ),
    );
  }

  Widget _headStat(String label, String value, bool positive) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: positive ? C.mint : C.ink2)),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: positive ? C.cream : C.ink)),
        ],
      );

  Widget _legend(Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12.5, color: C.ink2, fontWeight: FontWeight.w600)),
        ],
      );
}

/// Her dönem parçası için yan yana gelir (yeşil) ve gider (kırmızı) çubuğu.
class _IncomeExpenseBars extends StatelessWidget {
  final List<(String, double, double)> data;
  const _IncomeExpenseBars({required this.data});

  @override
  Widget build(BuildContext context) {
    var maxV = 0.0;
    for (final d in data) {
      if (d.$2 > maxV) maxV = d.$2;
      if (d.$3 > maxV) maxV = d.$3;
    }
    const h = 140.0;
    double bar(double v) => maxV <= 0 || v <= 0 ? 0 : (v / maxV * h).clamp(3.0, h).toDouble();
    return Column(
      children: [
        SizedBox(
          height: h,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in data)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: Container(height: bar(d.$2), decoration: const BoxDecoration(color: C.green, borderRadius: BorderRadius.vertical(top: Radius.circular(3))))),
                        const SizedBox(width: 1),
                        Expanded(child: Container(height: bar(d.$3), decoration: const BoxDecoration(color: C.red, borderRadius: BorderRadius.vertical(top: Radius.circular(3))))),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final d in data)
              Expanded(
                child: Text(d.$1, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.clip, style: const TextStyle(fontSize: 10.5, color: C.muted)),
              ),
          ],
        ),
      ],
    );
  }
}
