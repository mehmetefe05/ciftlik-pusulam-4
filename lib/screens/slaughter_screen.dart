import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// "Kesime gönderirsem ne kazanırım?" hesabı.
class SlaughterScreen extends StatefulWidget {
  final int? initialAnimalId;
  const SlaughterScreen({super.key, this.initialAnimalId});

  @override
  State<SlaughterScreen> createState() => _SlaughterScreenState();
}

class _SlaughterScreenState extends State<SlaughterScreen> {
  int? _animalId;
  String _species = Species.sigir;
  String _cond = 'orta';
  double _kg = 500;
  final _price = TextEditingController();
  final _fee = TextEditingController(text: '2500');
  final _days = TextEditingController(text: '0');
  final _feedKg = TextEditingController(text: '0');
  final _feedPrice = TextEditingController(text: '0');
  final _buy = TextEditingController(text: '0');
  final _other = TextEditingController(text: '0');
  bool _showRation = false;
  bool _inited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final s = StoreScope.read(context);
    _price.text = s.defaultCarcassPrice.round().toString();
    final id = widget.initialAnimalId ?? (s.activeAnimals.isEmpty ? null : s.activeAnimals.first.id);
    final a = s.animalById(id);
    if (a != null) _loadAnimal(s, a);
  }

  @override
  void dispose() {
    for (final c in [_price, _fee, _days, _feedKg, _feedPrice, _buy, _other]) {
      c.dispose();
    }
    super.dispose();
  }

  void _loadAnimal(AppStore s, Animal a) {
    _animalId = a.id;
    _species = a.species;
    _kg = s.lastWeight(a) ?? _kg;
    final kgDay = s.rationKgPerHead(a.groupName);
    final tlDay = s.rationCostPerHead(a.groupName);
    _days.text = s.daysOnFarm(a).toString();
    _feedKg.text = fmtInput(kgDay, decimals: 1);
    _feedPrice.text = fmtInput(kgDay > 0 ? tlDay / kgDay : 0, decimals: 2);
    _buy.text = (a.buyPrice ?? 0.0).round().toString();
    _other.text = s.otherCostsOf(a).round().toString();
    _fee.text = Species.isLarge(a.species) ? '2500' : '400';
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final animals = s.activeAnimals;
    final est = estimateCarcass(_species, _cond, _kg);
    final price = parseNum(_price.text) ?? 0.0;
    final fee = parseNum(_fee.text) ?? 0.0;
    final days = (parseNum(_days.text) ?? 0.0).round();
    final feedKg = parseNum(_feedKg.text) ?? 0.0;
    final feedPrice = parseNum(_feedPrice.text) ?? 0.0;
    final feedCost = days * feedKg * feedPrice;
    final buy = parseNum(_buy.text) ?? 0.0;
    final other = parseNum(_other.text) ?? 0.0;
    final spent = buy + feedCost + other;
    final total = spent + fee;
    final rev = Range(est.cold.min * price, est.cold.max * price);
    final profitMin = rev.min - total;
    final profitMax = rev.max - total;
    final breakeven = est.cold.mid > 0 ? total / est.cold.mid : 0.0;
    final positive = profitMin >= 0;
    final mixed = profitMin < 0 && profitMax >= 0;
    final entry = today().subtract(Duration(days: days));
    final animal = s.animalById(_animalId);
    final ration = animal == null ? <RationItem>[] : s.rationOf(animal.groupName);
    double share(double v) => spent > 0 ? v / spent : 0;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kesim Hesabı'),
            Text('Kesime gönderirsem ne kazanırım?', style: TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
        children: [
          if (animals.isNotEmpty) ...[
            const Text('Hayvan seç', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final a in animals)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(a.tag),
                        selected: a.id == _animalId,
                        showCheckmark: false,
                        selectedColor: C.leafBg,
                        backgroundColor: Colors.white,
                        side: BorderSide(color: a.id == _animalId ? C.green : C.border, width: 2),
                        labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: C.ink),
                        onSelected: (_) => setState(() => _loadAnimal(s, a)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChoiceRow<String>(
                  options: [for (final sp in Species.all) (sp, Species.label(sp))],
                  selected: _species,
                  height: 44,
                  onSelect: (v) => setState(() {
                    _species = v;
                    _animalId = null;
                  }),
                ),
                const SizedBox(height: 12),
                const Text('Canlı ağırlık', style: TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.remove,
                      tooltip: 'Azalt',
                      onTap: () => setState(() {
                        _kg = (_kg - (Species.isLarge(_species) ? 10 : 2)).clamp(5, 1500).toDouble();
                        _animalId = null;
                      }),
                    ),
                    Expanded(
                      child: Text(fmtKg(_kg), textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                    ),
                    RoundIconButton(
                      icon: Icons.add,
                      tooltip: 'Artır',
                      primary: true,
                      onTap: () => setState(() {
                        _kg = (_kg + (Species.isLarge(_species) ? 10 : 2)).clamp(5, 1500).toDouble();
                        _animalId = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Besi durumu', style: TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ChoiceRow<String>(
                  options: [for (final c in CarcassAssumptions.conditions) (c, CarcassAssumptions.conditionLabel(c))],
                  selected: _cond,
                  height: 44,
                  onSelect: (v) => setState(() => _cond = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Field(label: 'Karkas fiyatı ($cur/kg)', controller: _price, number: true, onChanged: (_) => setState(() {}))),
                    const SizedBox(width: 10),
                    Expanded(child: Field(label: 'Kesim + nakliye ($cur)', controller: _fee, number: true, onChanged: (_) => setState(() {}))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Harcanan para
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const IconTile(Ic.plainSack, fg: C.brown, bg: C.brownBg, box: 40, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Hayvana harcanan para', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                          Text('Çiftliğe giriş: ${fmtDate(entry)} · $days gün', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFEFE6D2))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Field(label: 'Gün', controller: _days, number: true, onChanged: (_) => setState(() {}))),
                          const SizedBox(width: 8),
                          Expanded(child: Field(label: 'Yem kg/gün', controller: _feedKg, number: true, onChanged: (_) => setState(() {}))),
                          const SizedBox(width: 8),
                          Expanded(child: Field(label: '$cur/kg', controller: _feedPrice, number: true, onChanged: (_) => setState(() {}))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text('$days gün × ${fmtNum(feedKg, decimals: 1)} kg × ${fmtNum(feedPrice, decimals: 2)} $cur',
                                style: const TextStyle(fontSize: 12.5, color: C.muted)),
                          ),
                          Text(fmtMoney(feedCost), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: C.brown)),
                        ],
                      ),
                      if (ration.isNotEmpty) ...[
                        TextButton.icon(
                          onPressed: () => setState(() => _showRation = !_showRation),
                          icon: Icon(_showRation ? Icons.expand_less : Icons.expand_more),
                          label: const Text('Ortalama yem nereden geliyor?'),
                          style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
                        ),
                        if (_showRation) ...[
                          for (final r in ration)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Expanded(child: Text(s.feedById(r.feedId)!.name, style: const TextStyle(fontSize: 13))),
                                  Text('${fmtNum(r.kgPerHead, decimals: 1)} kg × ${fmtNum(s.feedById(r.feedId)!.pricePerKg, decimals: 2)} $cur',
                                      style: const TextStyle(fontSize: 12.5, color: C.muted)),
                                  const SizedBox(width: 10),
                                  Text('${fmtNum(r.kgPerHead * s.feedById(r.feedId)!.pricePerKg, decimals: 1)} $cur/gün',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          Text('${animal!.groupName} rasyonundan (Yem & Yemleme ekranı)', style: const TextStyle(fontSize: 12, color: C.muted)),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Field(label: 'Alış bedeli ($cur)', controller: _buy, number: true, onChanged: (_) => setState(() {}))),
                    const SizedBox(width: 10),
                    Expanded(child: Field(label: 'Vet., aşı, işçilik ($cur)', controller: _other, number: true, onChanged: (_) => setState(() {}))),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentBar(
                  height: 16,
                  segments: [
                    (share(buy), const Color(0xFFB9B09C)),
                    (share(feedCost), const Color(0xFFC98A3A)),
                    (share(other), C.red),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  children: [
                    _legend(const Color(0xFFB9B09C), 'Alış %${(share(buy) * 100).round()}'),
                    _legend(const Color(0xFFC98A3A), 'Yem %${(share(feedCost) * 100).round()}'),
                    _legend(C.red, 'Diğer %${(share(other) * 100).round()}'),
                  ],
                ),
                const Divider(height: 22),
                KeyValueRow('Toplam harcanan', fmtMoney(spent), bold: true),
                KeyValueRow('Günlük masraf (alış hariç)', days > 0 ? fmtMoney((feedCost + other) / days) : '—'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Verim
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Tahmini verim', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                _step('Canlı ağırlık', fmtKg(_kg), 1, const Color(0xFFB9B09C), 'Tartıyla ölçülen'),
                _step('Sıcak karkas', '${fmtNum(est.hot.min)}–${fmtNum(est.hot.max)} kg', est.hot.mid / _kg, const Color(0xFFA44A3A),
                    'Randıman %${(est.dressing.min * 100).round()}–${(est.dressing.max * 100).round()}'),
                _step('Soğuk karkas', '${fmtNum(est.cold.min)}–${fmtNum(est.cold.max)} kg', est.cold.mid / _kg, C.rust, 'Soğutma firesi ~%2,5'),
                _step('Kemiksiz et', '${fmtNum(est.boneless.min)}–${fmtNum(est.boneless.max)} kg', est.boneless.mid / _kg, C.green,
                    'Soğuk karkasın %${(est.bonelessRatio.min * 100).round()}–${(est.bonelessRatio.max * 100).round()}\'i'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Sonuç
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: positive ? C.green : (mixed ? C.warnBg : C.redBg),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Builder(builder: (context) {
              final fg = positive ? C.cream : (mixed ? const Color(0xFF5A3E10) : const Color(0xFF7A2626));
              final sub = positive ? C.mint : (mixed ? C.warnInk : const Color(0xFF7A4A4A));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _resultRow('Tahmini satış geliri', '${fmtMoney(rev.min)} – ${fmtMoney(rev.max)}', sub, fg),
                  _resultRow('Toplam masraf + kesim', fmtMoney(total), sub, fg),
                  const SizedBox(height: 8),
                  Text('Tahmini net kâr', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
                  Text('${fmtSignedMoney(profitMin)} … ${fmtSignedMoney(profitMax)}',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
                  const SizedBox(height: 4),
                  Text('Başabaş karkas fiyatı: ${fmtNum(breakeven)} $cur/kg', style: TextStyle(fontSize: 13, color: sub)),
                ],
              );
            }),
          ),
          const SizedBox(height: 10),
          const Text(
            'Randıman, soğutma firesi ve kemiksiz et oranları örnek aralıklardır; bilimsel kaynaklarla doğrulanıp ırka göre ayarlanmalıdır. '
            'Gerçek kesim sonuçlarınızı (Hayvan Detayı › Hayvanı çıkar) girdikçe karşılaştırma yapabilirsiniz.',
            style: TextStyle(fontSize: 12, color: C.muted),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color c, String t) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: 12, color: C.ink2)),
        ],
      );

  Widget _step(String label, String value, double fraction, Color color, String note) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          Bar(fraction: fraction, color: color, height: 12),
          const SizedBox(height: 2),
          Text(note, style: const TextStyle(fontSize: 12, color: C.muted)),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value, Color sub, Color fg) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: TextStyle(fontSize: 13.5, color: sub))),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: fg)),
          ],
        ),
      );
}
