import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/readiness.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/price_note.dart';
import '../ui/widgets.dart';
import 'animal_filter.dart';
import 'quick_entry.dart' show pickAnimal;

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
  bool _bulk = false;
  bool _useOwn = false;
  bool _inited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final s = StoreScope.read(context);
    _price.text = s.defaultCarcassPrice > 0 ? s.defaultCarcassPrice.round().toString() : '';
    _species = s.farmSpecies.first;
    final ready = s.readyForSlaughter();
    final id = widget.initialAnimalId ?? (ready.isNotEmpty ? ready.first.$1.id : (s.activeAnimals.isEmpty ? null : s.activeAnimals.first.id));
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
    _fee.text = s.slaughterFee(a.species).round().toString();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final animals = s.activeAnimals;
    final own = s.ownDressing(_species);
    final est = (_useOwn && own != null) ? estimateCarcassOwn(_species, _kg, own.pct) : estimateCarcass(_species, _cond, _kg);
    final price = parseNum(_price.text) ?? 0.0;
    final fee = parseNum(_fee.text) ?? 0.0;
    final days = (parseNum(_days.text) ?? 0.0).round();
    final feedKg = parseNum(_feedKg.text) ?? 0.0;
    final feedPrice = parseNum(_feedPrice.text) ?? 0.0;
    final animal = s.animalById(_animalId);
    final fc = animal == null ? null : s.feedCostOf(animal);
    final feedCost = fc?.total ?? days * feedKg * feedPrice;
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
    final ration = animal == null ? <RationItem>[] : s.rationOf(animal.groupName);
    double share(double v) => spent > 0 ? v / spent : 0;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Kesim Hesabı')),
            Text(t('Kesime gönderirsem ne kazanırım?'), style: TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
        children: [
          ChoiceRow<bool>(
            options: [(false, t('Tek hayvan')), (true, t('Toplu kesim'))],
            selected: _bulk,
            height: 44,
            onSelect: (v) => setState(() => _bulk = v),
          ),
          const SizedBox(height: 12),
          if (_bulk)
            _BulkSlaughter(price: _price, cond: _cond, onCond: (v) => setState(() => _cond = v))
          else ...[
          _readyStrip(s),
          if (animals.isNotEmpty) ...[
            Text(t('Hesaplanan hayvan'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            _selectedCard(s, animal),
            const SizedBox(height: 12),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (animal == null) ...[
                  ChoiceRow<String>(
                    options: [for (final sp in StoreScope.of(context).speciesChoices(_species)) (sp, Species.label(sp))], icons: speciesIcons,
                    selected: _species,
                    height: 44,
                    onSelect: (v) => setState(() => _species = v),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(t('Canlı ağırlık'), style: TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.remove,
                      tooltip: t('Azalt'),
                      onTap: () => setState(() {
                        _kg = (_kg - (Species.isLarge(_species) ? 10 : 2)).clamp(5, 1500).toDouble();
                      }),
                    ),
                    Expanded(
                      child: Text(fmtKg(_kg), textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                    ),
                    RoundIconButton(
                      icon: Icons.add,
                      tooltip: t('Artır'),
                      primary: true,
                      onTap: () => setState(() {
                        _kg = (_kg + (Species.isLarge(_species) ? 10 : 2)).clamp(5, 1500).toDouble();
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(t('Besi durumu'), style: TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ChoiceRow<String>(
                  options: [for (final c in CarcassAssumptions.conditions) (c, CarcassAssumptions.conditionLabel(c))],
                  selected: _cond,
                  height: 44,
                  onSelect: (v) => setState(() => _cond = v),
                ),
                if (own != null) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _useOwn,
                    onChanged: (v) => setState(() => _useOwn = v),
                    title: Text(t('Kendi kesim ortalamamı kullan'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(tf('Sizin {n} kesiminizin ortalaması: soğuk karkas canlı ağırlığın %{p}\'i', {'n': own.n, 'p': fmtNum(own.pct * 100, decimals: 1)})),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Field(label: tf('Karkas fiyatı ({cur}/kg)', {'cur': cur}), controller: _price, number: true, onChanged: (_) => setState(() {}))),
                    const SizedBox(width: 10),
                    Expanded(child: Field(label: tf('Kesim + nakliye ({cur})', {'cur': cur}), controller: _fee, number: true, onChanged: (_) => setState(() {}))),
                  ],
                ),
                PriceFreshnessNote(kind: 'carcass', userSet: s.userCarcassPrice, date: s.carcassPriceDate),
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
                          Text(t('Hayvana harcanan para'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                          Text(tf('Çiftliğe giriş: {date} · {n} gün', {'date': fmtDate(entry), 'n': days}), style: const TextStyle(fontSize: 12.5, color: C.muted)),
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
                      if (fc == null) ...[
                        Row(
                          children: [
                            Expanded(child: Field(label: t('Gün'), controller: _days, number: true, onChanged: (_) => setState(() {}))),
                            const SizedBox(width: 8),
                            Expanded(child: Field(label: t('Yem kg/gün'), controller: _feedKg, number: true, onChanged: (_) => setState(() {}))),
                            const SizedBox(width: 8),
                            Expanded(child: Field(label: '$cur/kg', controller: _feedPrice, number: true, onChanged: (_) => setState(() {}))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text('${tf('{n} gün', {'n': days})} × ${fmtNum(feedKg, decimals: 1)} kg × ${fmtNum(feedPrice, decimals: 2)} $cur',
                                  style: const TextStyle(fontSize: 12.5, color: C.muted)),
                            ),
                            Text(fmtMoney(feedCost), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: C.brown)),
                          ],
                        ),
                      ] else ...[
                        if (fc.actualDays > 0)
                          KeyValueRow(tf('Kayıtlı yemleme ({n} gün)', {'n': fc.actualDays}), fmtMoney(fc.actual)),
                        if (fc.estimatedDays > 0)
                          KeyValueRow(tf('Rasyondan tahmini ({n} gün)', {'n': fc.estimatedDays}), fmtMoney(fc.estimated)),
                        Row(
                          children: [
                            Expanded(child: Text(t('Yem masrafı'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                            Text(fmtMoney(feedCost), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: C.brown)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(t('Kâr/Zarar ekranıyla aynı hesap: yemleme kayıtları ve o günkü yem fiyatları; kayıt olmayan günler rasyondan tahmin edilir.'),
                            style: const TextStyle(fontSize: 12, color: C.muted)),
                      ],
                      if (ration.isNotEmpty) ...[
                        TextButton.icon(
                          onPressed: () => setState(() => _showRation = !_showRation),
                          icon: Icon(_showRation ? Icons.expand_less : Icons.expand_more),
                          label: Text(t('Ortalama yem nereden geliyor?')),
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
                                  Text('${fmtNum(r.kgPerHead * s.feedById(r.feedId)!.pricePerKg, decimals: 1)} ${tf('{x} / gün', {'x': cur})}',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          Text(tf('{g} rasyonundan (Yem & Yemleme ekranı)', {'g': animal!.groupName}), style: const TextStyle(fontSize: 12, color: C.muted)),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Field(label: tf('Alış bedeli ({cur})', {'cur': cur}), controller: _buy, number: true, onChanged: (_) => setState(() {}))),
                    const SizedBox(width: 10),
                    Expanded(child: Field(label: tf('Vet., aşı, işçilik ({cur})', {'cur': cur}), controller: _other, number: true, onChanged: (_) => setState(() {}))),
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
                    _legend(const Color(0xFFB9B09C), '${t('Alış')} %${(share(buy) * 100).round()}'),
                    _legend(const Color(0xFFC98A3A), '${t('Yem')} %${(share(feedCost) * 100).round()}'),
                    _legend(C.red, '${t('Diğer')} %${(share(other) * 100).round()}'),
                  ],
                ),
                const Divider(height: 22),
                KeyValueRow(t('Toplam harcanan'), fmtMoney(spent), bold: true),
                KeyValueRow(t('Günlük masraf (alış hariç)'), days > 0 ? fmtMoney((feedCost + other) / days) : '—'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Verim
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t('Tahmini verim'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                _step(t('Canlı ağırlık'), fmtKg(_kg), 1, const Color(0xFFB9B09C), t('Tartıyla ölçülen')),
                _step(t('Sıcak karkas'), '${fmtNum(est.hot.min)}–${fmtNum(est.hot.max)} kg', est.hot.mid / _kg, const Color(0xFFA44A3A),
                    '${t('Randıman')} %${(est.dressing.min * 100).round()}–${(est.dressing.max * 100).round()}'),
                _step(t('Soğuk karkas'), '${fmtNum(est.cold.min)}–${fmtNum(est.cold.max)} kg', est.cold.mid / _kg, C.rust, t('Soğutma firesi ~%2,5')),
                _step(t('Kemiksiz et'), '${fmtNum(est.boneless.min)}–${fmtNum(est.boneless.max)} kg', est.boneless.mid / _kg, C.green,
                    tf('Soğuk karkasın %{a}–{b}\'i', {'a': (est.bonelessRatio.min * 100).round(), 'b': (est.bonelessRatio.max * 100).round()})),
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
                  _resultRow(t('Tahmini satış geliri'), '${fmtMoney(rev.min)} – ${fmtMoney(rev.max)}', sub, fg),
                  _resultRow(t('Toplam masraf + kesim'), fmtMoney(total), sub, fg),
                  const SizedBox(height: 8),
                  Text(t('Tahmini net kâr'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
                  Text('${fmtSignedMoney(profitMin)} … ${fmtSignedMoney(profitMax)}',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
                ],
              );
            }),
          ),
          const SizedBox(height: 12),
          _breakevenCard(breakeven, price),
          if (animal != null && animal.isActive) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 56,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: C.brown, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                onPressed: () => _send(s, animal, est.cold.mid, price, fee),
                icon: const Icon(Icons.local_shipping_outlined),
                label: Text(t('Kesime gönderildi olarak kaydet'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 6),
            Text(t('Hayvan sürüden çıkar, satış geliri kâr/zarar ekranına işlenir.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: C.muted)),
          ],
          const SizedBox(height: 10),
          ],
          Text(
            t('Randıman aralıkları Türkiye\'de yapılmış kesim çalışmalarıyla uyumludur (sığır: Koçak ve ark. 2025; manda: mandalarda besi çalışması; koyun: Esen ve Yıldız 2000; keçi: Akbaş ve Saatcı 2016). Irk, yaş ve besi durumuna göre değişir. Tahmindir; kararlarınızı kendi değerlendirmenizle verin.'),
            
            style: TextStyle(fontSize: 12, color: C.muted),
          ),
        ],
      ),
    );
  }

  Widget _readyStrip(AppStore s) {
    final ready = s.readyForSlaughter();
    if (ready.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(t('Kesime hazır'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
              Text(t('hedef kiloya göre'), style: const TextStyle(fontSize: 12.5, color: C.muted)),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final (a, r) in ready)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: a.id == _animalId ? C.green : C.border, width: a.id == _animalId ? 2 : 1),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _loadAnimal(s, a)),
                        child: Container(
                          width: 156,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(children: [
                                AppIcon(Ic.forSpecies(a.species), size: 20, color: C.green),
                                const SizedBox(width: 6),
                                Expanded(child: Text(a.tag, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
                              ]),
                              Text('${a.name.isEmpty ? '' : '${a.name} · '}${fmtNum(r.current)} / ${fmtNum(r.target)} kg',
                                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: C.ink2)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(color: r.reached ? C.green : C.warnBg, borderRadius: BorderRadius.circular(8)),
                                child: Text(r.text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: r.reached ? C.cream : C.warnInk)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(t('Sadece hedef kilosu girilmiş hayvanlar. Kalan gün, hayvanın kendi tartı kayıtlarındaki günlük artışla hesaplanır.'),
              style: const TextStyle(fontSize: 12, color: C.muted)),
        ],
      ),
    );
  }

  Widget _selectedCard(AppStore s, Animal? a) {
    Future<void> pick() async {
      final picked = await pickAnimal(context, title: t('Hangi hayvan?'), readySort: true);
      if (picked != null && mounted) setState(() => _loadAnimal(s, picked));
    }

    final w = a == null ? null : s.lastWeight(a);
    final ws = a == null ? const <Weighing>[] : s.weighingsOf(a.id!);
    final ago = ws.isEmpty ? null : daysBetween(fromIso(ws.last.date), today());
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: pick,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconTile(Ic.forSpecies(a?.species ?? _species), fg: C.green, bg: C.leafBg, box: 52, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: a == null
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t('Elle hesap'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        Text(t('Bir hayvan seçmek için dokunun'), style: const TextStyle(fontSize: 13, color: C.muted)),
                      ])
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        Text([a.breed.isEmpty ? Species.label(a.species) : a.breed, a.groupName].where((x) => x.isNotEmpty).join(' · '),
                            style: const TextStyle(fontSize: 13, color: C.ink2)),
                        Text(
                            w == null
                                ? t('Tartı kaydı yok')
                                : '${t('Son tartı')} ${fmtKg(w)}${ago == null ? '' : ' · ${ago == 0 ? t('bugün') : tf('{n} gün önce', {'n': ago})}'}',
                            style: const TextStyle(fontSize: 13, color: C.muted)),
                      ]),
              ),
              Column(children: [
                const Icon(Icons.expand_more, color: C.green),
                Text(t('Değiştir'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.green)),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _breakevenCard(double breakeven, double price) {
    if (breakeven <= 0) return const SizedBox.shrink();
    final scale = math.max(price, breakeven) * 1.3;
    final bePos = (breakeven / scale).clamp(0.0, 1.0);
    final pPos = (price / scale).clamp(0.0, 1.0);
    final diff = price > 0 ? ((price - breakeven) / breakeven * 100).round() : 0;
    final above = price >= breakeven;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: C.brownBg, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.balance, color: C.brown),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('Başa baş fiyatı'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                Text(t('Zarar etmemek için karkasın en düşük fiyatı'), style: const TextStyle(fontSize: 12.5, color: C.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Text('${fmtNum(breakeven)} $cur/kg', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: C.brown)),
          const SizedBox(height: 6),
          LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            return SizedBox(
              height: 34,
              child: Stack(children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 12,
                  child: Row(children: [
                    Expanded(flex: (bePos * 1000).round().clamp(1, 1000), child: Container(height: 10, decoration: const BoxDecoration(color: C.redBg, borderRadius: BorderRadius.horizontal(left: Radius.circular(5))))),
                    Expanded(flex: ((1 - bePos) * 1000).round().clamp(1, 1000), child: Container(height: 10, decoration: const BoxDecoration(color: C.leafBg, borderRadius: BorderRadius.horizontal(right: Radius.circular(5))))),
                  ]),
                ),
                Positioned(left: (w * bePos - 1.5).clamp(0, w - 3), top: 4, child: Container(width: 3, height: 26, color: C.brown)),
                Positioned(
                  left: (w * pPos - 11).clamp(0, w - 22),
                  top: 6,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(color: above ? C.green : C.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                  ),
                ),
              ]),
            );
          }),
          Row(children: [
            Expanded(child: Text(t('Zarar bölgesi'), style: const TextStyle(fontSize: 12, color: C.muted))),
            Text(t('Kâr bölgesi'), style: const TextStyle(fontSize: 12, color: C.muted)),
          ]),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: above ? C.leafBg : C.redBg, borderRadius: BorderRadius.circular(12)),
            child: Text(
              price <= 0
                  ? t('Karkas fiyatını girin.')
                  : above
                      ? tf('Girdiğiniz fiyat ({p}) başa baş fiyatın %{d} üstünde. Fiyat {b} altına düşerse bu hayvandan zarar edersiniz.',
                          {'p': '${fmtNum(price)} $cur/kg', 'd': diff, 'b': '${fmtNum(breakeven)} $cur/kg'})
                      : tf('Girdiğiniz fiyat ({p}) başa baş fiyatın %{d} altında: bu fiyatla zarar edersiniz.',
                          {'p': '${fmtNum(price)} $cur/kg', 'd': -diff}),
              style: TextStyle(fontSize: 13.5, color: above ? C.greenDark : const Color(0xFF7A2626)),
            ),
          ),
          const SizedBox(height: 4),
          Text(t('Ortalama soğuk karkas tahminiyle hesaplanır.'), style: const TextStyle(fontSize: 12, color: C.muted)),
        ],
      ),
    );
  }

  Future<void> _send(AppStore s, Animal a, double estCold, double price, double fee) async {
    final ok = await showAppSheet<bool>(
      context,
      title: t('Kesime gönderildi'),
      builder: (_) => _SendForm(animal: a, estCold: estCold, price: price, fee: fee),
    );
    if (ok != true || !mounted) return;
    showSnack(context, tf('{tag} kesime gönderildi olarak kaydedildi.', {'tag': a.label}));
    setState(() {
      _animalId = null;
      final ready = s.readyForSlaughter();
      final next = ready.isNotEmpty ? ready.first.$1 : (s.activeAnimals.isEmpty ? null : s.activeAnimals.first);
      if (next != null) _loadAnimal(s, next);
    });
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

/// Tek hayvanı "kesime gönderildi" olarak kaydeder (çıkış + satış).
class _SendForm extends StatefulWidget {
  final Animal animal;
  final double estCold, price, fee;
  const _SendForm({required this.animal, required this.estCold, required this.price, required this.fee});

  @override
  State<_SendForm> createState() => _SendFormState();
}

class _SendFormState extends State<_SendForm> {
  DateTime _date = today();
  final _carcass = TextEditingController();
  late final _price = TextEditingController(text: fmtInput(widget.price, decimals: 0));
  late final _fee = TextEditingController(text: fmtInput(widget.fee, decimals: 0));
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_carcass, _price, _fee]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final s = StoreScope.read(context);
    final a = widget.animal;
    final live = s.lastWeight(a);
    final real = parseNum(_carcass.text);
    final kg = (real != null && real > 0) ? real : widget.estCold;
    if (live != null && kg > live) {
      setState(() => _error = tf('Karkas, canlı ağırlıktan ({kg}) büyük olamaz.', {'kg': fmtKg(live)}));
      return;
    }
    final price = parseNum(_price.text) ?? 0.0;
    if (price <= 0) {
      setState(() => _error = t('Karkas fiyatını girin.'));
      return;
    }
    final w = s.withdrawalFor(a.id!);
    if (w != null) {
      final ok = await confirm(
        context,
        title: t('İlaç arınma süresi bitmedi'),
        message: tf('Bu hayvan {date} tarihine kadar arınma süresinde ({type}). Bu süre bitmeden eti veya sütü satılmamalı. Yine de kaydetmek istiyor musunuz?',
            {'date': fmtIsoDate(w.withdrawalEnd), 'type': t(w.withdrawalType)}),
        ok: t('Yine de kaydet'),
        danger: true,
      );
      if (!ok) return;
    }
    setState(() => _busy = true);
    await s.exitAnimal(a, status: AnimalStatus.kesildi, date: toIso(_date), carcassKg: kg, carcassPrice: price, slaughterFee: parseNum(_fee.text) ?? 0.0);
    await s.rememberSlaughterFee(a.species, parseNum(_fee.text) ?? 0.0);
    await s.markCarcassEstimate(a, real == null || real <= 0);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final real = parseNum(_carcass.text);
    final kg = (real != null && real > 0) ? real : widget.estCold;
    final price = parseNum(_price.text) ?? 0.0;
    final fee = parseNum(_fee.text) ?? 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          IconTile(Ic.forSpecies(widget.animal.species), fg: C.brown, bg: C.brownBg, box: 44, size: 26),
          const SizedBox(width: 10),
          Expanded(child: Text(widget.animal.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 12),
        DateField(label: t('Kesim tarihi'), value: _date, firstDate: DateTime(2000), lastDate: today(), onChanged: (d) {
          if (d != null) setState(() => _date = d);
        }),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Field(label: t('Gerçek karkas (kg)'), hint: t('Biliniyorsa'), controller: _carcass, number: true, onChanged: (_) => setState(() => _error = null))),
          const SizedBox(width: 10),
          Expanded(child: Field(label: tf('Karkas fiyatı ({cur}/kg)', {'cur': cur}), controller: _price, number: true, onChanged: (_) => setState(() => _error = null))),
        ]),
        const SizedBox(height: 10),
        Field(label: tf('Kesim + nakliye ({cur})', {'cur': cur}), controller: _fee, number: true, onChanged: (_) => setState(() {})),
        const SizedBox(height: 6),
        Text(
            real == null || real <= 0
                ? tf('Gerçek karkas girilmezse tahmini ortalama ({kg}) kaydedilir.', {'kg': fmtKg(widget.estCold)})
                : t('Kesimhaneden gelen kilo kaydedilecek.'),
            style: const TextStyle(fontSize: 12, color: C.muted)),
        const SizedBox(height: 10),
        AppCard(
          child: Column(children: [
            KeyValueRow(t('Satış geliri'), fmtMoney(kg * price)),
            KeyValueRow(t('Kesim + nakliye'), fmtMoney(-fee)),
          ]),
        ),
        const SizedBox(height: 10),
        InfoBanner(
          kind: BannerKind.ok,
          t('Kaydedince hayvan "Çıkan hayvanlar" listesine taşınır, satış geliri Kâr / Zarar ekranına işlenir. Yanlışlıkla kaydederseniz Hayvan Detayı\'ndan geri alabilirsiniz.'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: C.red, fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.brown),
            onPressed: _busy ? null : _save,
            child: Text(t('Kaydet'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }
}

/// Bir ahırın tamamı, kesime hazırlar veya elle seçilen hayvanlar için toplu hesap.
class _BulkSlaughter extends StatefulWidget {
  final TextEditingController price;
  final String cond;
  final ValueChanged<String> onCond;
  const _BulkSlaughter({required this.price, required this.cond, required this.onCond});

  @override
  State<_BulkSlaughter> createState() => _BulkSlaughterState();
}

class _BulkRow {
  final Animal a;
  final double? kg;
  final Range cold;
  final double cost;
  _BulkRow(this.a, this.kg, this.cold, this.cost);
}

class _BulkSlaughterState extends State<_BulkSlaughter> {
  final _f = AnimalFilter(sort: 'ready');
  Set<int>? _picked; // null = başlangıç: hedefe ulaşmış hayvanlar
  late final _fee = TextEditingController(text: StoreScope.read(context).slaughterFee(Species.sigir).round().toString());
  final _transport = TextEditingController(text: '0');
  bool _busy = false;

  @override
  void dispose() {
    _fee.dispose();
    _transport.dispose();
    super.dispose();
  }

  _BulkRow _row(AppStore s, Animal a) {
    final kg = s.lastWeight(a);
    final cold = kg == null ? const Range(0, 0) : estimateCarcass(a.species, widget.cond, kg).cold;
    return _BulkRow(a, kg, cold, (a.buyPrice ?? 0.0) + s.feedCostOf(a).total + s.otherCostsOf(a));
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final base = s.activeAnimals;
    final active = {for (final a in base) a.id!};
    final picked = (_picked ?? {for (final (a, r) in s.readyForSlaughter()) if (r.reached && s.lastWeight(a) != null) a.id!})
        .where(active.contains)
        .toSet();
    final shown = _f.apply(s, base);
    final price = parseNum(widget.price.text) ?? 0.0;
    final fee = parseNum(_fee.text) ?? 0.0;
    final transport = parseNum(_transport.text) ?? 0.0;
    final sel = [for (final a in base) if (picked.contains(a.id)) _row(s, a)].where((r) => r.kg != null).toList();
    final n = sel.length;
    final perHead = fee + (n > 0 ? transport / n : 0);
    double mid(_BulkRow r) => r.cold.mid * price - r.cost - perHead;
    final live = sel.fold(0.0, (x, r) => x + r.kg!);
    final coldMin = sel.fold(0.0, (x, r) => x + r.cold.min), coldMax = sel.fold(0.0, (x, r) => x + r.cold.max);
    final cost = sel.fold(0.0, (x, r) => x + r.cost) + fee * n + transport;
    final losers = sel.where((r) => mid(r) < 0).toList();
    final loss = losers.fold(0.0, (x, r) => x + mid(r));
    final be = (coldMin + coldMax) / 2 > 0 ? cost / ((coldMin + coldMax) / 2) : 0.0;
    final positive = coldMin * price - cost >= 0;
    final selectable = [for (final a in shown) if (s.lastWeight(a) != null) a.id!];
    final allShownPicked = selectable.isNotEmpty && selectable.every(picked.contains);

    void toggle(Animal a) => setState(() {
          final p = {...picked};
          p.contains(a.id) ? p.remove(a.id) : p.add(a.id!);
          _picked = p;
        });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimalFilterBar(
          filter: _f,
          base: base,
          shown: shown.length,
          countText: tf('{n} hayvan · {m} seçili', {'n': shown.length, 'm': picked.length}),
          onChanged: () => setState(() {}),
          onScan: (r) {
            final a = r.animal;
            if (a == null || s.lastWeight(a) == null) {
              showSnack(context, a == null ? tf('{tag} numaralı kayıtlı hayvan bulunamadı.', {'tag': r.tag}) : t('Tartı kaydı yok'));
              return;
            }
            setState(() => _picked = {...picked, a.id!});
            showSnack(context, tf('{x} seçildi', {'x': a.label}));
          },
          action: selectable.isEmpty
              ? null
              : TextButton(
                  onPressed: () => setState(() {
                    final p = {...picked};
                    allShownPicked ? p.removeAll(selectable) : p.addAll(selectable);
                    _picked = p;
                  }),
                  child: Text(allShownPicked ? t('Seçimi kaldır') : t('Görünenleri seç')),
                ),
        ),
        const SizedBox(height: 4),
        if (shown.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(t('Hayvan bulunamadı.'), textAlign: TextAlign.center, style: const TextStyle(color: C.muted)))
        else
          for (final a in shown.take(300))
            Builder(builder: (_) {
              final r = _row(s, a);
              final rd = _f.readiness(s, a);
              return AnimalRowTile(
                animal: a,
                kg: r.kg,
                checked: picked.contains(a.id),
                subRight: r.kg == null
                    ? t('Tartı kaydı yok')
                    : price > 0
                        ? fmtSignedMoney(mid(r))
                        : rd?.text,
                subRightColor: r.kg == null || price <= 0 ? C.muted : (mid(r) >= 0 ? C.green : C.red),
                onTap: r.kg == null ? null : () => toggle(a),
              );
            }),
        if (shown.isNotEmpty)
          Text(t('Satırdaki tutar, hayvanın şimdi kesilirse tahmini net kârıdır (orta karkas tahmini).'),
              style: const TextStyle(fontSize: 12, color: C.muted)),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t('Besi durumu'), style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              ChoiceRow<String>(
                options: [for (final c in CarcassAssumptions.conditions) (c, CarcassAssumptions.conditionLabel(c))],
                selected: widget.cond,
                height: 44,
                onSelect: widget.onCond,
              ),
              const SizedBox(height: 12),
              Field(label: tf('Karkas fiyatı ({cur}/kg)', {'cur': cur}), controller: widget.price, number: true, onChanged: (_) => setState(() {})),
              PriceFreshnessNote(kind: 'carcass', userSet: s.userCarcassPrice, date: s.carcassPriceDate),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: Field(label: tf('Kesim ücreti / baş ({cur})', {'cur': cur}), controller: _fee, number: true, onChanged: (_) => setState(() {}))),
                const SizedBox(width: 10),
                Expanded(child: Field(label: tf('Nakliye, toplam ({cur})', {'cur': cur}), controller: _transport, number: true, onChanged: (_) => setState(() {}))),
              ]),
              const SizedBox(height: 4),
              Text(t('Toplu sevkte nakliye bir kez yazılır, hayvan başına bölünür.'), style: const TextStyle(fontSize: 12, color: C.muted)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (n > 0) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: positive ? C.green : C.redBg, borderRadius: BorderRadius.circular(16)),
            child: Builder(builder: (context) {
              final fg = positive ? C.cream : const Color(0xFF7A2626);
              final sub = positive ? C.mint : const Color(0xFF7A4A4A);
              Widget row(String l, String v) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(children: [
                      Expanded(child: Text(l, style: TextStyle(fontSize: 13.5, color: sub))),
                      Text(v, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: fg)),
                    ]),
                  );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tf('{n} hayvan seçildi', {'n': n}).toUpperCase(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sub)),
                  const SizedBox(height: 6),
                  row(t('Toplam canlı ağırlık'), fmtKg(live)),
                  row(t('Toplam soğuk karkas'), '${fmtNum(coldMin)} – ${fmtNum(coldMax)} kg'),
                  row(t('Tahmini satış geliri'), '${fmtMoney(coldMin * price)} – ${fmtMoney(coldMax * price)}'),
                  row(t('Toplam masraf + kesim'), fmtMoney(cost)),
                  const SizedBox(height: 8),
                  Text(t('Toplam net kâr'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
                  Text('${fmtSignedMoney(coldMin * price - cost)} … ${fmtSignedMoney(coldMax * price - cost)}',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
                  const SizedBox(height: 4),
                  Text(tf('Başa baş: ortalama {x}', {'x': '${fmtNum(be)} $cur/kg'}), style: TextStyle(fontSize: 13, color: sub)),
                ],
              );
            }),
          ),
          if (losers.isNotEmpty && price > 0) ...[
            const SizedBox(height: 10),
            InfoBanner(
              tf('Seçilenlerden {n} hayvan bu fiyatla zarar ettiriyor ({x}). Bunları çıkarırsanız toplam kâr artar.',
                  {'n': losers.length, 'x': fmtMoney(loss)}),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: C.brown, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: _busy || price <= 0 ? null : () => _sendAll(s, sel, price, perHead),
              icon: const Icon(Icons.local_shipping_outlined),
              label: Text(tf('{n} hayvanı kesime gönderildi kaydet', {'n': n}), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
        const SizedBox(height: 10),
      ],
    );
  }

  Future<void> _sendAll(AppStore s, List<_BulkRow> sel, double price, double perHead) async {
    final held = [for (final r in sel) if (s.withdrawalFor(r.a.id!) != null) r.a.tag];
    final ok = await confirm(
      context,
      title: tf('{n} hayvan kesime gönderilsin mi?', {'n': sel.length}),
      message: [
        t('Hayvanlar bugünün tarihiyle "Kesildi" olarak kaydedilir, karkas kilosu tahmini ortalama olarak yazılır ve "tahmini" diye işaretlenir. Kesimhane fişi gelince her hayvanın detayında "Düzenle" ile gerçek kiloyu girin.'),
        if (held.isNotEmpty) tf('Dikkat: {tags} ilaç arınma süresinde; eti satılmamalı.', {'tags': held.join(', ')}),
      ].join('\n\n'),
      ok: t('Kaydet'),
      danger: held.isNotEmpty,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    for (final r in sel) {
      await s.exitAnimal(r.a, status: AnimalStatus.kesildi, date: toIso(today()), carcassKg: r.cold.mid, carcassPrice: price, slaughterFee: perHead);
      await s.markCarcassEstimate(r.a, true);
    }
    if (sel.isNotEmpty) await s.rememberSlaughterFee(sel.first.a.species, parseNum(_fee.text) ?? 0.0);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _picked = null;
    });
    showSnack(context, tf('{n} hayvan kesime gönderildi olarak kaydedildi.', {'n': sel.length}));
  }
}
