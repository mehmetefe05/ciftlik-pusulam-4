import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/calc.dart';
import '../logic/format.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/price_note.dart';
import '../ui/widgets.dart';

/// Süt takibi: hayvan bazında ya da toplu (grup/ahır) giriş, grafik ve süt kâr/zarar.
class MilkScreen extends StatefulWidget {
  final String? initialSpecies;
  const MilkScreen({super.key, this.initialSpecies});

  @override
  State<MilkScreen> createState() => _MilkScreenState();
}

class _MilkScreenState extends State<MilkScreen> {
  String? _species;
  bool _profit = false;

  List<String> _speciesOptions(AppStore s) {
    final set = <String>{
      ...s.milkSpeciesPresent,
      ...AppStore.milkSpecies.where((sp) => s.dairyAnimals(sp).isNotEmpty),
    };
    final list = AppStore.milkSpecies.where(set.contains).toList();
    return list.isEmpty ? [Species.sigir] : list;
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final options = _speciesOptions(s);
    final species = _species != null && options.contains(_species)
        ? _species!
        : (widget.initialSpecies != null && options.contains(widget.initialSpecies) ? widget.initialSpecies! : options.first);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Süt Takibi')),
            Text(t('Sağım kaydı ve süt geliri'), style: TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          if (options.length > 1) ...[
            ChoiceRow<String>(
              options: [for (final sp in options) (sp, Species.label(sp))], icons: speciesIcons,
              selected: species,
              height: 44,
              onSelect: (v) => setState(() => _species = v),
            ),
            const SizedBox(height: 10),
          ],
          ChoiceRow<bool>(
            options: [(false, t('Süt Kaydı')), (true, t('Süt Kâr / Zarar'))],
            selected: _profit,
            onSelect: (v) => setState(() => _profit = v),
          ),
          const SizedBox(height: 12),
          if (_profit) _MilkProfit(species: species) else _MilkRecords(species: species),
        ],
      ),
    );
  }
}

// ======================================================================= Kayıt
class _MilkRecords extends StatefulWidget {
  final String species;
  const _MilkRecords({required this.species});

  @override
  State<_MilkRecords> createState() => _MilkRecordsState();
}

class _MilkRecordsState extends State<_MilkRecords> {
  bool _bulk = true;
  String _session = 'Günlük';
  DateTime _date = today();
  String? _group;
  final _bulkLiters = TextEditingController();
  final Map<int, TextEditingController> _perAnimal = {};

  @override
  void didUpdateWidget(covariant _MilkRecords oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.species != widget.species) {
      _group = null;
      _bulkLiters.clear();
      for (final c in _perAnimal.values) {
        c.clear();
      }
    }
  }

  @override
  void dispose() {
    _bulkLiters.dispose();
    for (final c in _perAnimal.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrl(int id) => _perAnimal.putIfAbsent(id, TextEditingController.new);

  Future<void> _save(AppStore s, List<Animal> dairy, String group) async {
    final date = toIso(_date);
    final records = <MilkRecord>[];
    if (_bulk) {
      final l = parseNum(_bulkLiters.text);
      if (l == null || l <= 0) {
        showSnack(context, t('Sağılan toplam litreyi girin.'));
        return;
      }
      records.add(MilkRecord(date: date, groupName: group, species: widget.species, session: _session, liters: l));
    } else {
      for (final a in dairy) {
        final l = parseNum(_perAnimal[a.id]?.text);
        if (l != null && l > 0) {
          records.add(MilkRecord(date: date, animalId: a.id, groupName: a.groupName, species: widget.species, session: _session, liters: l));
        }
      }
      if (records.isEmpty) {
        showSnack(context, t('En az bir hayvan için litre girin.'));
        return;
      }
    }
    // Arınma süresindeki hayvan uyarısı
    final withdrawalTags = <String>[];
    for (final r in records) {
      final ids = r.animalId != null ? [r.animalId!] : s.animalsInGroup(r.groupName).map((a) => a.id!).toList();
      for (final id in ids) {
        final w = s.withdrawalFor(id);
        if (w != null && w.withdrawalType.contains('Süt')) withdrawalTags.add(s.animalById(id)?.tag ?? '');
      }
    }
    if (withdrawalTags.isNotEmpty && mounted) {
      final ok = await confirm(
        context,
        title: t('Süt arınma süresi'),
        message: tf('{tags} ilaç arınma süresinde. Bu hayvanların sütü satışa verilmemeli. Kaydı yine de girmek istiyor musunuz?', {'tags': withdrawalTags.toSet().join(', ')}),
        ok: t('Kaydet'),
        danger: true,
      );
      if (!ok) return;
    }
    await s.addMilk(records);
    _bulkLiters.clear();
    for (final c in _perAnimal.values) {
      c.clear();
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    final total = records.fold(0.0, (t, r) => t + r.liters);
    showSnack(context, tf('{n} litre süt kaydedildi', {'n': fmtNum(total, decimals: 1)}));
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final sp = widget.species;
    final now = today();
    final todayL = s.litersOn(sp, toIso(now));
    final week = s.litersBetween(sp, now.subtract(const Duration(days: 6)), now);
    final year = s.litersBetween(sp, now.subtract(const Duration(days: 364)), now);
    final bars = <(String, double)>[
      for (var i = 13; i >= 0; i--)
        ('${now.subtract(Duration(days: i)).day}', s.litersOn(sp, toIso(now.subtract(Duration(days: i))))),
    ];
    final dairy = s.dairyAnimals(sp);
    final groups = s.milkGroups(sp);
    final group = _group != null && (groups.contains(_group) || _group == 'Tüm ahır') ? _group! : (groups.isEmpty ? 'Tüm ahır' : groups.first);
    final recent = s.milk.where((m) => m.species == sp).toList().reversed.take(15).toList();
    final perAnimal = dairy.where((a) => s.animalDailyMilk(a) != null).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: StatTile(label: t('Bugün'), value: '${fmtNum(todayL, decimals: 1)} lt', valueColor: C.blue, valueSize: 17)),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: t('7 gün ort./gün'), value: '${fmtNum(week / 7, decimals: 1)} lt', valueSize: 17)),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: t('Son 1 yıl'), value: '${fmtNum(year)} lt', valueSize: 17)),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tf('Son 14 gün ({sp} sütü, litre)', {'sp': Species.label(sp).toLowerCase()}), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              bars.every((b) => b.$2 == 0)
                  ? Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(t('Henüz süt kaydı yok. Aşağıdan ilk kaydı girin.'), style: TextStyle(color: C.muted)),
                    )
                  : SimpleBars(bars: bars, valueText: (v) => v == 0 ? '' : fmtNum(v), height: 140),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ---------------------------------------------------- Giriş
        AppCard(
          borderColor: C.green,
          borderWidth: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const IconTile(Ic.milk, fg: C.blue, bg: C.blueBg, box: 40, size: 24),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t('Süt kaydı gir'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                ],
              ),
              const SizedBox(height: 10),
              DateField(
                value: _date,
                firstDate: DateTime(2000),
                lastDate: today(),
                onChanged: (d) {
                  if (d != null) setState(() => _date = d);
                },
              ),
              const SizedBox(height: 10),
              ChoiceRow<bool>(
                options: [(true, t('Toplu (grup / ahır)')), (false, t('Hayvan bazında'))],
                selected: _bulk,
                height: 46,
                onSelect: (v) => setState(() => _bulk = v),
              ),
              const SizedBox(height: 8),
              ChoiceRow<String>(
                options: [('Sabah', t('Sabah')), ('Akşam', t('Akşam')), ('Günlük', t('Günün toplamı'))],
                selected: _session,
                height: 42,
                onSelect: (v) => setState(() => _session = v),
              ),
              const SizedBox(height: 12),
              if (_bulk) ...[
                Text(t('Hangi grup / ahır?'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final g in [...groups, 'Tüm ahır'])
                      ChoiceChip(
                        label: Text(t(g)),
                        selected: g == group,
                        showCheckmark: false,
                        selectedColor: C.green,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: C.border),
                        labelStyle: TextStyle(fontWeight: FontWeight.w700, color: g == group ? C.cream : C.ink2),
                        onSelected: (_) => setState(() => _group = g),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bulkLiters,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: numberFormatters,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        decoration: InputDecoration(hintText: t('Toplam litre'), suffixText: 'lt'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => _save(s, dairy, group),
                      style: FilledButton.styleFrom(minimumSize: const Size(96, 56)),
                      child: Text(t('Kaydet')),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(t('Ahırdaki toplam sütü tek seferde girmek için. Hayvan başına takip için "Hayvan bazında"yı seçin.'),
                    style: TextStyle(fontSize: 12, color: C.muted)),
              ] else ...[
                if (dairy.isEmpty)
                  Text(tf('Kayıtlı dişi {sp} yok. Hayvanlarım\'dan ekleyin ya da toplu girişi kullanın.', {'sp': Species.label(sp).toLowerCase()}),
                      style: const TextStyle(color: C.muted)),
                for (final a in dairy)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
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
                                  ageClass(a.species, a.sex, a.birthDate, purpose: a.purpose, calved: s.hasMilk(a)) ?? a.breed,
                                  if (s.animalDailyMilk(a) != null) tf('ort. {n} lt/gün', {'n': fmtNum(s.animalDailyMilk(a)!, decimals: 1)}),
                                ].where((x) => x.isNotEmpty).join(' · '),
                                style: const TextStyle(fontSize: 12, color: C.muted),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: _ctrl(a.id!),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: numberFormatters,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            decoration: const InputDecoration(hintText: '0', suffixText: 'lt', isDense: true),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (dairy.isNotEmpty)
                  FilledButton(onPressed: () => _save(s, dairy, group), child: Text(t('Hepsini Kaydet'))),
              ],
              const SizedBox(height: 6),
              Text(t('Aynı gün için hem toplu hem hayvan bazında girerseniz ikisi de toplama eklenir.'),
                  style: TextStyle(fontSize: 11.5, color: C.muted)),
            ],
          ),
        ),

        // ---------------------------------------------------- Hayvan bazında özet
        if (perAnimal.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionTitle(t('Hayvan başına süt (son 30 gün)')),
          const SizedBox(height: 6),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < perAnimal.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: C.line))),
                    child: Row(
                      children: [
                        IconTile(Ic.forSpecies(perAnimal[i].species), fg: C.green, bg: C.leafBg, box: 36, size: 24),
                        const SizedBox(width: 10),
                        Expanded(child: Text(perAnimal[i].label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800))),
                        Text(tf('{n} lt/gün', {'n': fmtNum(s.animalDailyMilk(perAnimal[i])!, decimals: 1)}),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.blue)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],

        // ---------------------------------------------------- Son kayıtlar
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionTitle(t('Son kayıtlar')),
          const SizedBox(height: 6),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < recent.length; i++)
                  InkWell(
                    onLongPress: () async {
                      final ok = await confirm(context,
                          title: t('Kaydı sil'), message: tf('{item} silinsin mi?', {'item': '${fmtIsoDate(recent[i].date)} · ${fmtNum(recent[i].liters, decimals: 1)} lt'}), ok: t('Sil'), danger: true);
                      if (ok) await s.deleteMilk(recent[i]);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: C.line))),
                      child: Row(
                        children: [
                          SizedBox(width: 96, child: Text(fmtIsoDate(recent[i].date), style: const TextStyle(color: C.muted, fontSize: 13))),
                          Expanded(
                            child: Text(
                              '${recent[i].animalId == null ? t(recent[i].groupName) : (s.animalById(recent[i].animalId)?.tag ?? '—')} · ${t(recent[i].session)}',
                              style: const TextStyle(fontSize: 13.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text('${fmtNum(recent[i].liters, decimals: 1)} lt', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(t('Yanlış kaydı silmek için üzerine basılı tutun.'), style: TextStyle(fontSize: 12, color: C.muted)),
          ),
        ],
      ],
    );
  }
}

// ======================================================================= Kâr / zarar
class _MilkProfit extends StatefulWidget {
  final String species;
  const _MilkProfit({required this.species});

  @override
  State<_MilkProfit> createState() => _MilkProfitState();
}

class _MilkProfitState extends State<_MilkProfit> {
  int _period = 30; // 7, 30 ya da 365 gün
  final _price = TextEditingController();
  final _other = TextEditingController(text: '0');
  String? _priceFor;

  @override
  void dispose() {
    _price.dispose();
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final sp = widget.species;
    if (_priceFor != sp) {
      _priceFor = sp;
      final p = s.milkPrice(sp);
      _price.text = p > 0 ? fmtInput(p, decimals: 2) : '';
    }
    final now = today();
    final days = _period;
    final from = now.subtract(Duration(days: days - 1));
    final liters = s.litersBetween(sp, from, now);
    final revenue = s.milkRevenueBetween(sp, from, now);
    final history = s.priceEntries('milk', sp).where((e) => e.date != '0000-01-01').toList();
    final feed = s.milkFeedCost(sp, days);
    final other = parseNum(_other.text) ?? 0.0;
    final iofc = revenue - feed;
    final net = iofc - other;
    final perLiterFeed = liters > 0 ? feed / liters : 0.0;
    final breakeven = liters > 0 ? (feed + other) / liters : 0.0;
    final positive = net >= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceRow<int>(
          options: [(7, t('Son 7 gün')), (30, t('Son 30 gün')), (365, t('Son 1 yıl'))],
          selected: _period,
          height: 44,
          onSelect: (v) => setState(() => _period = v),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Field(
                      label: tf('Süt satış fiyatı ({cur}/litre)', {'cur': cur}),
                      controller: _price,
                      number: true,
                      hint: t('Bölgenizdeki fiyat'),
                      onChanged: (v) {
                        setState(() {});
                        final n = parseNum(v);
                        if (n != null && n > 0) s.setMilkPrice(sp, n);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Field(
                      label: tf('Diğer giderler ({cur})', {'cur': cur}),
                      controller: _other,
                      number: true,
                      hint: t('İşçilik, elektrik…'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Builder(builder: (_) {
                final st = StoreScope.of(context);
                final hist = st.priceEntries('milk', sp).where((e) => !e.date.startsWith('0000')).toList();
                final userSet = hist.isNotEmpty || st.settingNum('milkPrice_$sp') != null;
                if (sp != Species.sigir && !userSet) {
                  return Text(tf('{sp} sütü için resmî tavsiye fiyatı yok; bölgenizdeki alım fiyatını yazın.', {'sp': Species.label(sp)}),
                      style: const TextStyle(fontSize: 12, color: C.muted));
                }
                return PriceFreshnessNote(
                  kind: 'milk',
                  userSet: userSet,
                  date: userSet ? (hist.isEmpty ? null : hist.last.date) : Region.priceDate('milk'),
                );
              }),
              const SizedBox(height: 4),
              Text(t('Fiyat değişince yeni fiyat bugünden geçerli olur; geçmiş günlerin geliri o günkü fiyatla kalır.'),
                  style: const TextStyle(fontSize: 12, color: C.muted)),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _priceHistory(context, sp),
                  icon: const Icon(Icons.history, size: 20),
                  label: Text(history.isEmpty ? t('Fiyat geçmişi') : tf('Fiyat geçmişi ({n})', {'n': history.length})),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: StatTile(label: tf('Süt ({n} gün)', {'n': days}), value: '${fmtNum(liters)} lt', valueColor: C.blue, valueSize: 17)),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: t('Litre başı yem'), value: liters > 0 ? '${fmtNum(perLiterFeed, decimals: 2)} $cur' : '—', valueSize: 17)),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: Column(
            children: [
              KeyValueRow(t('Süt geliri'), fmtMoney(revenue), valueColor: C.green),
              KeyValueRow(t('Yem gideri (sağılan grupların rasyonu)'), fmtMoney(feed)),
              KeyValueRow(t('Yem sonrası süt geliri'), fmtSignedMoney(iofc), valueColor: iofc >= 0 ? C.green : C.red),
              KeyValueRow(t('Diğer giderler'), fmtMoney(other)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: liters == 0 ? C.sand : (positive ? C.green : C.redBg), borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tf('Net kâr / zarar ({n} gün)', {'n': days}),
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: liters == 0 ? C.ink2 : (positive ? C.mint : C.red))),
              Text(liters == 0 ? t('Bu dönemde süt kaydı yok') : fmtSignedMoney(net),
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: liters == 0 ? C.ink2 : (positive ? C.cream : C.red))),
              if (liters > 0)
                Text(tf('Başabaş süt fiyatı: {x}', {'x': '${fmtNum(breakeven, decimals: 2)} $cur/lt'}),
                    style: TextStyle(fontSize: 13, color: positive ? C.mint : C.red)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          t('Yem gideri, süt kaydı olan gruplardaki dişilerin yemleme kayıtlarından (kayıt yoksa o günkü rasyondan tahmini) hesaplanır. Kuru dönemdeki hayvanlar aynı gruptaysa gider olduğundan yüksek çıkabilir; onları ayrı gruba alın.'),
          
          style: TextStyle(fontSize: 12, color: C.muted),
        ),
      ],
    );
  }
}

/// Süt fiyatı geçmişi: tarihli fiyat ekleme ve silme.
Future<void> _priceHistory(BuildContext context, String species) =>
    showAppSheet<void>(context, title: tf('{sp} süt fiyatı geçmişi', {'sp': Species.label(species)}), builder: (_) => _PriceHistory(species: species));

class _PriceHistory extends StatefulWidget {
  final String species;
  const _PriceHistory({required this.species});

  @override
  State<_PriceHistory> createState() => _PriceHistoryState();
}

class _PriceHistoryState extends State<_PriceHistory> {
  DateTime _date = today();
  final _price = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final list = s.priceEntries('milk', widget.species).reversed.toList();
    final cur = Region.current.currency;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t('Her fiyat, girildiği tarihten bir sonraki fiyata kadar geçerlidir. Süt geliri her gün o günkü fiyatla hesaplanır.'),
            style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: 10),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(t('Henüz tarihli fiyat yok; bütün günler şu anki fiyatla hesaplanıyor.'), style: const TextStyle(color: C.muted)),
          ),
        for (final e in list)
          Row(
            children: [
              Expanded(
                child: Text(e.date == '0000-01-01' ? t('Başlangıçtan beri') : fmtIsoDate(e.date),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              Text('${fmtNum(e.value, decimals: 2)} $cur/lt', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              IconButton(
                tooltip: t('Sil'),
                onPressed: () => s.deletePriceEntry(e),
                icon: const Icon(Icons.delete_outline, color: C.red),
              ),
            ],
          ),
        const Divider(height: 24),
        Text(t('Tarihli fiyat ekle'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: DateField(label: t('Geçerli olduğu tarih'), value: _date, lastDate: today(), onChanged: (d) => setState(() => _date = d ?? _date))),
            const SizedBox(width: 10),
            Expanded(child: Field(label: tf('Fiyat ({cur}/litre)', {'cur': cur}), controller: _price, number: true)),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () async {
            final p = parseNum(_price.text);
            if (p == null || p <= 0) return;
            await s.setMilkPrice(widget.species, p, date: toIso(_date));
            _price.clear();
            if (mounted) setState(() {});
          },
          child: Text(t('Ekle')),
        ),
      ],
    );
  }
}
