import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/format.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'terms_screen.dart';
import '../logic/monetization_config.dart';
import 'premium_screen.dart';

/// Önümüzdeki 12 ayın yem ihtiyacı, eksikler, satın alma takvimi ve bütçe.
class FeedPlanScreen extends StatefulWidget {
  const FeedPlanScreen({super.key});

  @override
  State<FeedPlanScreen> createState() => _FeedPlanScreenState();
}

class _PlanRow {
  final Feed feed;
  final double daily;
  final double need;
  final double own;
  final double miss;
  final int? days;
  _PlanRow(this.feed, this.daily, this.need, this.own, this.miss, this.days);
}

class _FeedPlanScreenState extends State<FeedPlanScreen> {
  int _loss = 5;
  int _rise = 0;

  double _own(AppStore s, Feed f) => s.settingNum('own_${f.id}') ?? 0.0;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final lossF = 1 + _loss / 100;
    final riseF = 1 + _rise / 100;
    final rows = <_PlanRow>[];
    for (final f in s.feeds) {
      final daily = s.dailyUseKg(f.id!) * lossF;
      if (daily <= 0) continue;
      final need = daily * 365;
      final own = _own(s, f);
      final miss = math.max(0.0, need - f.stockKg - own);
      rows.add(_PlanRow(f, daily, need, own, miss, (f.stockKg / daily).floor()));
    }
    final needT = rows.fold(0.0, (t, r) => t + r.need);
    final buyT = rows.fold(0.0, (t, r) => t + r.miss);
    final budgetBase = rows.fold(0.0, (t, r) => t + r.miss * r.feed.pricePerKg);
    final budget = budgetBase * riseF;
    final saving = rows.fold(0.0, (t, r) => t + math.min(r.own, r.need) * r.feed.pricePerKg * riseF);
    final calendar = rows.where((r) => r.miss > 50).toList()..sort((a, b) => (a.days ?? 0).compareTo(b.days ?? 0));
    final start = today();
    final end = DateTime(start.year + 1, start.month, start.day).subtract(const Duration(days: 1));
    final heads = s.activeAnimals.length;

    return PremiumGate(
      feature: PremiumFeature.feedPlan,
      fullScreen: true,
      title: t('Yıllık yem planı'),
      description: t('12 aylık yem ihtiyacı, satın alma takvimi ve bütçe Premium\'da.'),
      child: Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('12 Aylık Yem Planı')),
            Text('${monthsShort[start.month - 1]} ${start.year} – ${monthsShort[end.month - 1]} ${end.year} · ${tf('{n} hayvan', {'n': heads})}',
                style: const TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: rows.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text(t('Plan için önce yem stoğu ve grupların rasyonunu girin (Yem & Yemleme ekranı).'),
                    textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 15)),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(t('Depolama ve bozulma kaybı'), style: TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      ChoiceRow<int>(
                        options: const [(0, '%0'), (5, '%5'), (10, '%10'), (15, '%15')],
                        selected: _loss,
                        height: 42,
                        onSelect: (v) => setState(() => _loss = v),
                      ),
                      const SizedBox(height: 12),
                      Text(t('Yem fiyatları artarsa?'), style: TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      ChoiceRow<int>(
                        options: [(0, t('Aynı')), (10, '+%10'), (20, '+%20'), (30, '+%30')],
                        selected: _rise,
                        height: 42,
                        onSelect: (v) => setState(() => _rise = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: _dark(t('Yıllık ihtiyaç'), fmtTon(needT))),
                          Expanded(child: _dark(t('Satın alınacak'), fmtTon(buyT))),
                        ],
                      ),
                      const Divider(color: Color(0xFF4C7A52), height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Text('${t('Satın alma bütçesi')}${_rise > 0 ? ' (+%$_rise)' : ''}',
                                style: const TextStyle(fontSize: 13.5, color: C.mint)),
                          ),
                          Text(fmtMoney(budget), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.cream)),
                        ],
                      ),
                      if (_rise > 0)
                        Text(tf('Bugünkü fiyatlara göre {x} fazla', {'x': fmtMoney(budget - budgetBase)}),
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFFF2C9A0), fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(tf('Kendi ürettiğiniz yemle tasarruf: {x}', {'x': fmtMoney(saving)}), style: const TextStyle(fontSize: 12.5, color: C.mint)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SectionTitle(t('Yem bazında ihtiyaç')),
                const SizedBox(height: 8),
                for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: 10), child: _feedCard(s, r)),
                const SizedBox(height: 4),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          AppIcon(Ic.cart, size: 22, color: C.amber, stroke: 2),
                          SizedBox(width: 8),
                          Text(t('Satın alma takvimi'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (calendar.isEmpty)
                        Text(t('Elinizdeki stok ve kendi üretiminiz bir yıla yetiyor.'),
                            style: TextStyle(color: C.green, fontWeight: FontWeight.w700)),
                      for (final r in calendar) _calendarRow(r, riseF),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  t('Hesap: grupların günlük rasyonu × hayvan sayısı × 365 gün + depolama kaybı. Mevsimsel değişim (yazın mera, kışın daha çok kaba yem) bu sürümde hesaba katılmaz.'),
                  
                  style: TextStyle(fontSize: 12, color: C.muted),
                ),
          const EstimateNote(),
        ],
            ),
    ),
    );
  }

  Widget _dark(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: C.mint, fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.cream)),
        ],
      );

  Widget _feedCard(AppStore s, _PlanRow r) {
    final f = r.feed;
    final stockPart = math.min(f.stockKg, r.need) / r.need;
    final ownPart = math.min(r.own, math.max(0.0, r.need - f.stockKg)) / r.need;
    final step = r.need > 20000 ? 5000.0 : 1000.0;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIcon(Ic.forFeed(f.icon), size: 24, color: C.brown),
              const SizedBox(width: 8),
              Expanded(child: Text(f.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800))),
              Text(r.miss > 50 ? tf('{x} eksik', {'x': fmtTon(r.miss)}) : t('Yetiyor'),
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: r.miss > 50 ? C.red : C.green)),
            ],
          ),
          const SizedBox(height: 8),
          SegmentBar(
            height: 14,
            background: C.redBg,
            segments: [(stockPart, C.green), (ownPart, C.leaf)],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(tf('İhtiyaç {x}', {'x': fmtTon(r.need)}), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              _legend(C.green, tf('Stok: {x}', {'x': fmtTon(f.stockKg)})),
              _legend(C.leaf, tf('Kendi {x}', {'x': fmtTon(r.own)})),
              _legend(C.redBg, t('Eksik')),
            ],
          ),
          const Divider(height: 18),
          Row(
            children: [
              Expanded(child: Text(t('Bu yıl kendi üretimim'), style: TextStyle(fontSize: 13, color: C.muted))),
              _round(Icons.remove, t('Kendi üretimi azalt'), () => s.setSetting('own_${f.id}', math.max(0.0, r.own - step).toString())),
              SizedBox(
                width: 78,
                child: Text(fmtTon(r.own), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              _round(Icons.add, t('Kendi üretimi artır'), () => s.setSetting('own_${f.id}', (r.own + step).toString())),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color c, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3), border: Border.all(color: C.border))),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 12, color: C.ink2)),
        ],
      );

  Widget _round(IconData icon, String label, VoidCallback onTap) => IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon),
        style: IconButton.styleFrom(backgroundColor: C.sand, minimumSize: const Size(44, 44)),
      );

  Widget _calendarRow(_PlanRow r, double riseF) {
    final days = r.days ?? 0;
    final buyBy = today().add(Duration(days: math.max(0, days - 7)));
    final urgent = days < 21;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(color: urgent ? C.redBg : C.cream, borderRadius: BorderRadius.circular(10)),
            child: Column(
              children: [
                Text('${buyBy.day}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: urgent ? C.red : C.ink2, height: 1.1)),
                Text(monthsShort[buyBy.month - 1], style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: urgent ? C.red : C.ink2)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tf('{name}: {x} al', {'name': r.feed.name, 'x': fmtTon(r.miss)}), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                Text(tf('Stok {n} günde bitiyor · ~{x}', {'n': days, 'x': fmtMoney(r.miss * r.feed.pricePerKg * riseF)}),
                    style: const TextStyle(fontSize: 12.5, color: C.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
