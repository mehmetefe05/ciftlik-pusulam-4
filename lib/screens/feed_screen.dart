import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'feed_plan_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String? _group;
  final Map<int, TextEditingController> _edits = {};

  @override
  void dispose() {
    for (final c in _edits.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _resetEdits() {
    // Kutular yeniden çizildikten sonra eski denetleyicileri kapat.
    final old = _edits.values.toList();
    _edits.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in old) {
        c.dispose();
      }
    });
  }

  TextEditingController _ctrl(int feedId, double planKg) =>
      _edits.putIfAbsent(feedId, () => TextEditingController(text: fmtInput(planKg, decimals: 1)));

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final groups = s.groups;
    final group = _group != null && groups.contains(_group) ? _group! : (groups.isEmpty ? null : groups.first);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Yem & Yemleme'),
            Text('Stok, rasyon, günlük yemleme', style: TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          if (groups.isEmpty)
            const InfoBanner('Besleme grubu yok. Hayvan eklerken "Besleme grubu" yazın (örn. Besi Grubu A).', kind: BannerKind.info)
          else ...[
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final g in groups)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(g),
                        selected: g == group,
                        showCheckmark: false,
                        selectedColor: C.green,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: C.border),
                        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: g == group ? C.cream : C.ink2),
                        onSelected: (_) => setState(() {
                          _group = g;
                          _resetEdits();
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _groupCard(s, group!),
            const SizedBox(height: 12),
            _todayFeeding(s, group),
          ],
          const SizedBox(height: 12),
          AppCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FeedPlanScreen())),
            padding: const EdgeInsets.all(12),
            child: const Row(
              children: [
                IconTile(Ic.calendar, fg: C.blue, bg: C.blueBg, box: 44, size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('12 aylık yem planı', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      Text('Ne kadar, ne zaman almalıyım? Yıllık bütçe', style: TextStyle(fontSize: 12.5, color: C.muted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: C.muted),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionTitle('Stoğum ne kadar yeter?', trailing: Text(fmtMoney(s.dailyFeedCost) + ' / gün', style: const TextStyle(color: C.muted, fontSize: 13))),
          const SizedBox(height: 8),
          if (s.feeds.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('Henüz yem eklenmedi. Aşağıdaki butonla stok ekleyin.', style: TextStyle(color: C.muted)),
            ),
          for (final f in s.feeds) Padding(padding: const EdgeInsets.only(bottom: 10), child: _stockRow(s, f)),
          const Text(
            'Günlük miktarlar sizin girdiğiniz rasyondur. Bilimsel rasyon hesabı için hayvan besleme uzmanına danışın.',
            style: TextStyle(fontSize: 12, color: C.muted),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => showAddStock(context),
            icon: const Icon(Icons.add),
            label: const Text('Yem Stoğu Ekle'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), elevation: 3),
          ),
        ),
      ),
    );
  }

  Widget _groupCard(AppStore s, String group) {
    final count = s.animalsInGroup(group).length;
    final perHead = s.rationCostPerHead(group);
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const IconTile(Ic.cow, fg: C.rust, bg: C.rustBg, box: 48, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$count baş', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Text('${fmtKg(s.rationKgPerHead(group))} · ${fmtMoney(perHead)} hayvan başı/gün',
                    style: const TextStyle(fontSize: 12.5, color: C.muted)),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => _editRation(context, group),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), padding: const EdgeInsets.symmetric(horizontal: 12)),
            child: const Text('Rasyon'),
          ),
        ],
      ),
    );
  }

  Widget _todayFeeding(AppStore s, String group) {
    final count = s.animalsInGroup(group).length;
    final ration = s.rationOf(group);
    if (s.fedToday(group)) {
      final logs = s.groupLogsOn(group, toIso(today()));
      final total = logs.fold(0.0, (t, l) => t + l.kg);
      final edited = logs.any((l) => !l.planned);
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.leafBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.leafBorder)),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: C.cream),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Bugün yemlendi', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: C.green)),
                  Text('${fmtKg(total)} yem verildi${edited ? ' (rasyondan farklı)' : ''}, stoktan düşüldü',
                      style: const TextStyle(fontSize: 13, color: C.ink2)),
                ],
              ),
            ),
            TextButton(
              onPressed: () async {
                await s.undoGroupFeeding(group);
                if (mounted) setState(_resetEdits);
              },
              child: const Text('Geri al'),
            ),
          ],
        ),
      );
    }
    if (ration.isEmpty || count == 0) {
      return InfoBanner(
        count == 0 ? 'Bu grupta aktif hayvan yok.' : 'Bu grubun rasyonu girilmemiş. "Rasyon" butonuyla hayvan başı günlük yemleri girin.',
        kind: BannerKind.info,
      );
    }

    final rows = <Widget>[];
    var anyEdited = false;
    final planned = <int, double>{};
    for (final r in ration) {
      final f = s.feedById(r.feedId)!;
      final plan = (r.kgPerHead * count * 10).round() / 10;
      planned[f.id!] = plan;
      final c = _ctrl(f.id!, plan);
      final want = parseNum(c.text) ?? 0.0;
      final diff = want - plan;
      final changed = diff.abs() >= 0.05;
      final short = want > f.stockKg;
      if (changed) anyEdited = true;
      final step = plan >= 100 ? 10.0 : 5.0;
      final note = short
          ? 'Stokta sadece ${fmtKg(f.stockKg)} var'
          : changed
              ? 'Rasyon ${fmtKg(plan)} · ${diff > 0 ? '+' : '−'}${fmtKg(diff.abs())}'
              : 'Rasyon miktarı';
      rows.add(Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        decoration: BoxDecoration(color: short ? C.redBg : (changed ? C.warnBg : C.cream), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            AppIcon(Ic.forFeed(f.icon), size: 24, color: short ? C.red : C.brown),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: short ? C.red : C.ink)),
                  Text(note, style: TextStyle(fontSize: 12, color: short ? C.red : (changed ? C.warnInk : C.muted))),
                ],
              ),
            ),
            _stepBtn(Icons.remove, '${f.name} $step kg azalt', () {
              final v = ((parseNum(c.text) ?? 0.0) - step).clamp(0, 100000).toDouble();
              setState(() => c.text = fmtInput(v, decimals: 1));
            }),
            SizedBox(
              width: 76,
              child: TextField(
                controller: c,
                onChanged: (_) => setState(() {}),
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: numberFormatters,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 12), isDense: true),
              ),
            ),
            _stepBtn(Icons.add, '${f.name} $step kg artır', () {
              final v = (parseNum(c.text) ?? 0.0) + step;
              setState(() => c.text = fmtInput(v, decimals: 1));
            }),
            const Text('kg', style: TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w700)),
          ],
        ),
      ));
    }
    final total = ration.fold(0.0, (t, r) => t + (parseNum(_edits[r.feedId]?.text) ?? 0.0));

    return AppCard(
      borderColor: C.green,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Bugünkü yemleme', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              Text('$count baş · ${fmtKg(total)}', style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Rasyona göre dolduruldu. Farklı verdiyseniz miktarı değiştirin.', style: TextStyle(fontSize: 12.5, color: C.muted)),
          const SizedBox(height: 10),
          ...rows,
          if (anyEdited)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: () => setState(_resetEdits), child: const Text('Rasyon miktarlarına dön')),
            ),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: () async {
              final kg = <int, double>{for (final r in ration) r.feedId: parseNum(_edits[r.feedId]?.text) ?? 0.0};
              await s.feedGroup(group, kg, planned: planned);
              if (!mounted) return;
              setState(_resetEdits);
              showSnack(context, '$group yemlemesi kaydedildi');
            },
            icon: const Icon(Icons.check),
            label: const Text('Yemleme yapıldı, stoktan düş'),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, String label, VoidCallback onTap) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(backgroundColor: Colors.white, minimumSize: const Size(40, 44)),
    );
  }

  Widget _stockRow(AppStore s, Feed f) {
    final days = s.daysLeft(f);
    final use = s.dailyUseKg(f.id!);
    final color = days == null ? C.muted : (days < 15 ? C.redStrong : (days < 45 ? C.amber : C.green));
    final tint = switch (f.icon) {
      'arpa' => C.brownBg,
      'silaj' => C.oliveBg,
      'yonca' => C.leafBg,
      'saman' => C.straw,
      _ => C.rustBg,
    };
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _editFeed(context, f),
      child: Row(
        children: [
          IconTile(Ic.forFeed(f.icon), fg: C.brown, bg: tint, box: 46, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(f.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                    Text(days == null ? 'Kullanılmıyor' : '$days gün', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: color)),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(child: Text('Stok: ${fmtTon(f.stockKg)}', style: const TextStyle(fontSize: 12.5, color: C.muted))),
                    Text('${fmtKg(use)}/gün · ${fmtNum(f.pricePerKg, decimals: 2)} $cur/kg', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                  ],
                ),
                const SizedBox(height: 8),
                Bar(fraction: days == null ? 0.0 : days / 120, color: color, height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editRation(BuildContext context, String group) {
    return showAppSheet<void>(context, title: '$group rasyonu', builder: (_) => _RationForm(group: group));
  }

  Future<void> _editFeed(BuildContext context, Feed f) {
    return showAppSheet<void>(context, title: f.name, builder: (_) => _FeedEditForm(feed: f));
  }
}

class _RationForm extends StatefulWidget {
  final String group;
  const _RationForm({required this.group});

  @override
  State<_RationForm> createState() => _RationFormState();
}

class _RationFormState extends State<_RationForm> {
  final Map<int, TextEditingController> _c = {};

  @override
  void initState() {
    super.initState();
    final s = StoreScope.read(context);
    for (final f in s.feeds) {
      final r = s.rationOf(widget.group).where((x) => x.feedId == f.id);
      _c[f.id!] = TextEditingController(text: r.isEmpty ? '' : fmtInput(r.first.kgPerHead, decimals: 2));
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.read(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Hayvan başına günlük kaç kg veriyorsunuz? Vermediğiniz yemi boş bırakın.',
            style: TextStyle(fontSize: 13.5, color: C.muted)),
        const SizedBox(height: 12),
        if (s.feeds.isEmpty) const Text('Önce yem stoğu ekleyin.', style: TextStyle(color: C.muted)),
        for (final f in s.feeds)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                AppIcon(Ic.forFeed(f.icon), size: 26, color: C.brown),
                const SizedBox(width: 10),
                Expanded(child: Text(f.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: _c[f.id],
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: numberFormatters,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    decoration: const InputDecoration(suffixText: 'kg', hintText: '0'),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        const InfoBanner(
          'Bu miktarlar sizin rasyonunuzdur; uygulama bilimsel öneri vermez. Ani rasyon değişikliklerinde veteriner veya besleme uzmanına danışın.',
          kind: BannerKind.info,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () async {
            for (final e in _c.entries) {
              await s.setRation(widget.group, e.key, parseNum(e.value.text) ?? 0.0);
            }
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Rasyonu Kaydet'),
        ),
      ],
    );
  }
}

class _FeedEditForm extends StatefulWidget {
  final Feed feed;
  const _FeedEditForm({required this.feed});

  @override
  State<_FeedEditForm> createState() => _FeedEditFormState();
}

class _FeedEditFormState extends State<_FeedEditForm> {
  late final TextEditingController _stock;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    _stock = TextEditingController(text: fmtInput(widget.feed.stockKg / 1000, decimals: 2));
    _price = TextEditingController(text: fmtInput(widget.feed.pricePerKg, decimals: 2));
  }

  @override
  void dispose() {
    _stock.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Sayım yaptıysanız eldeki gerçek stoğu yazın.', style: TextStyle(fontSize: 13.5, color: C.muted)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Field(label: 'Eldeki stok (ton)', controller: _stock, number: true)),
            const SizedBox(width: 10),
            Expanded(child: Field(label: 'Fiyat ($cur/kg)', controller: _price, number: true)),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () async {
            final f = widget.feed
              ..stockKg = (parseNum(_stock.text) ?? 0.0) * 1000
              ..pricePerKg = parseNum(_price.text) ?? widget.feed.pricePerKg;
            await StoreScope.read(context).updateFeed(f);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

/// Yem stoğu ekleme penceresi.
Future<void> showAddStock(BuildContext context) =>
    showAppSheet<void>(context, title: 'Yem Stoğu Ekle', builder: (_) => const _AddStockForm());

class _AddStockForm extends StatefulWidget {
  const _AddStockForm();

  @override
  State<_AddStockForm> createState() => _AddStockFormState();
}

class _AddStockFormState extends State<_AddStockForm> {
  static const catalog = [
    ('Arpa', 'arpa', 11.0),
    ('Mısır silajı', 'silaj', 3.0),
    ('Yonca', 'yonca', 9.0),
    ('Saman', 'saman', 4.0),
    ('Soya küspesi', 'cuval', 22.0),
    ('Besi yemi', 'cuval', 14.0),
  ];
  String _name = 'Arpa';
  String _icon = 'arpa';
  final _custom = TextEditingController();
  final _ton = TextEditingController();
  final _price = TextEditingController();
  bool _own = false;
  String? _error;

  @override
  void dispose() {
    _custom.dispose();
    _ton.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.read(context);
    final names = <(String, String, double)>[
      ...catalog,
      for (final f in s.feeds)
        if (!catalog.any((c) => c.$1 == f.name)) (f.name, f.icon, f.pricePerKg),
      ('Diğer', 'cuval', 0.0),
    ];
    final selected = names.firstWhere((n) => n.$1 == _name, orElse: () => names.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Yem türü', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in names)
              ChoiceChip(
                avatar: AppIcon(Ic.forFeed(n.$2), size: 18, color: _name == n.$1 ? C.cream : C.brown),
                label: Text(n.$1),
                selected: _name == n.$1,
                showCheckmark: false,
                selectedColor: C.green,
                backgroundColor: Colors.white,
                side: const BorderSide(color: C.border),
                labelStyle: TextStyle(fontWeight: FontWeight.w700, color: _name == n.$1 ? C.cream : C.ink),
                onSelected: (_) => setState(() {
                  _name = n.$1;
                  _icon = n.$2;
                  _error = null;
                }),
              ),
          ],
        ),
        if (_name == 'Diğer') ...[
          const SizedBox(height: 10),
          Field(label: 'Yemin adı', controller: _custom, hint: 'Örn. Şeker pancarı posası'),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Field(label: 'Miktar (ton)', controller: _ton, number: true, hint: '2')),
            const SizedBox(width: 10),
            Expanded(
              child: Field(
                label: 'Fiyat ($cur/kg)',
                controller: _price,
                number: true,
                hint: selected.$3 > 0 ? fmtNum(selected.$3, decimals: 2) : '',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ChoiceRow<bool>(
          options: const [(false, 'Satın alındı'), (true, 'Kendi üretimim')],
          selected: _own,
          onSelect: (v) => setState(() => _own = v),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: C.red, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () async {
            final ton = parseNum(_ton.text);
            final name = _name == 'Diğer' ? _custom.text.trim() : _name;
            if (name.isEmpty) {
              setState(() => _error = 'Yemin adını yazın.');
              return;
            }
            if (ton == null || ton <= 0) {
              setState(() => _error = 'Miktarı ton olarak girin (örn. 2 veya 0,5).');
              return;
            }
            final price = parseNum(_price.text) ?? selected.$3;
            await s.addStock(name: name, kg: ton * 1000, price: price, icon: _icon);
            if (context.mounted) {
              Navigator.of(context).pop();
              showSnack(context, '${fmtNum(ton, decimals: 2)} ton ${name.toLowerCase()} stoğa eklendi${_own ? ' (kendi üretim)' : ''}');
            }
          },
          child: const Text('Stoğa Ekle'),
        ),
        const SizedBox(height: 6),
        const Text('İleride fatura fotoğrafından da okunabilir; kayıt yine sizin onayınızla yapılır.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: C.muted)),
      ],
    );
  }
}
