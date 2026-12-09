import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/format.dart';
import '../logic/nutrition.dart';
import '../logic/region.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'feed_plan_screen.dart';
import 'group_dashboard_screen.dart';
import '../logic/monetization_config.dart';
import 'premium_screen.dart';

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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Yem & Yemleme')),
            Text(t('Stok, rasyon, günlük yemleme'), style: TextStyle(fontSize: 13, color: C.mint, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          if (groups.isEmpty)
            InfoBanner(t('Besleme grubu yok. Hayvan eklerken "Besleme grubu" yazın (örn. Besi Grubu A).'), kind: BannerKind.info)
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
            _missedDays(s, group),
          ],
          const SizedBox(height: 12),
          AppCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FeedPlanScreen())),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconTile(Ic.calendar, fg: C.blue, bg: C.blueBg, box: 44, size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('12 aylık yem planı'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      Text(t('Ne kadar, ne zaman almalıyım? Yıllık bütçe'), style: TextStyle(fontSize: 12.5, color: C.muted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: C.muted),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionTitle(t('Stoğum ne kadar yeter?'), trailing: Text(tf('{x} / gün', {'x': fmtMoney(s.dailyFeedCost)}), style: const TextStyle(color: C.muted, fontSize: 13))),
          const SizedBox(height: 8),
          if (s.staleFeedPrices().isNotEmpty) ...[
            InfoBanner(
              tf('Şu yemlerin fiyatı 90 günden uzun süredir güncellenmedi: {list}. Yeme dokunup güncel fiyatı girin; maliyet hesapları buna göre yapılıyor.',
                  {'list': s.staleFeedPrices().map((f) => f.name).join(', ')}),
              kind: BannerKind.warn,
            ),
            const SizedBox(height: 10),
          ],
          if (s.feeds.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(t('Henüz yem eklenmedi. Aşağıdaki butonla stok ekleyin.'), style: TextStyle(color: C.muted)),
            ),
          for (final f in s.feeds) Padding(padding: const EdgeInsets.only(bottom: 10), child: _stockRow(s, f)),
          Text(
            t('Günlük miktarlar sizin girdiğiniz rasyondur. Bilimsel rasyon hesabı için hayvan besleme uzmanına danışın.'),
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
            label: Text(t('Yem Stoğu Ekle')),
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
                Text(tf('{n} baş', {'n': count}), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Text(tf('{kg} · {money} hayvan başı/gün', {'kg': fmtKg(s.rationKgPerHead(group)), 'money': fmtMoney(perHead)}),
                    style: const TextStyle(fontSize: 12.5, color: C.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: t('Grup panosu'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GroupDashboardScreen(group: group))),
            icon: const Stack(clipBehavior: Clip.none, children: [
              Icon(Icons.insights_outlined, color: C.green),
              Positioned(right: -8, top: -6, child: PremiumLock(PremiumFeature.groupBoard, iconOnly: true)),
            ]),
          ),
          OutlinedButton(
            onPressed: () => _editRation(context, group),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), padding: const EdgeInsets.symmetric(horizontal: 12)),
            child: Text(t('Rasyon')),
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
                  Text(t('Bugün yemlendi'), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: C.green)),
                  Text(edited ? tf('{kg} yem verildi (rasyondan farklı), stoktan düşüldü', {'kg': fmtKg(total)}) : tf('{kg} yem verildi, stoktan düşüldü', {'kg': fmtKg(total)}),
                      style: const TextStyle(fontSize: 13, color: C.ink2)),
                ],
              ),
            ),
            TextButton(
              onPressed: () async {
                await s.undoGroupFeeding(group);
                if (mounted) setState(_resetEdits);
              },
              child: Text(t('Geri al')),
            ),
          ],
        ),
      );
    }
    if (ration.isEmpty || count == 0) {
      return InfoBanner(
        count == 0 ? t('Bu grupta aktif hayvan yok.') : t('Bu grubun rasyonu girilmemiş. "Rasyon" butonuyla hayvan başı günlük yemleri girin.'),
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
          ? tf('Stokta sadece {kg} var', {'kg': fmtKg(f.stockKg)})
          : changed
              ? '${t('Rasyon')} ${fmtKg(plan)} · ${diff > 0 ? '+' : '−'}${fmtKg(diff.abs())}'
              : t('Rasyon miktarı');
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
            _stepBtn(Icons.remove, tf('{name} {n} kg azalt', {'name': f.name, 'n': step}), () {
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
            _stepBtn(Icons.add, tf('{name} {n} kg artır', {'name': f.name, 'n': step}), () {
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
              Expanded(child: Text(t('Bugünkü yemleme'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              Text('${tf('{n} baş', {'n': count})} · ${fmtKg(total)}', style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          Text(t('Rasyona göre dolduruldu. Farklı verdiyseniz miktarı değiştirin.'), style: TextStyle(fontSize: 12.5, color: C.muted)),
          const SizedBox(height: 10),
          ...rows,
          if (anyEdited)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: () => setState(_resetEdits), child: Text(t('Rasyon miktarlarına dön'))),
            ),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: () async {
              final kg = <int, double>{for (final r in ration) r.feedId: parseNum(_edits[r.feedId]?.text) ?? 0.0};
              await s.feedGroup(group, kg, planned: planned);
              if (!mounted) return;
              setState(_resetEdits);
              showSnack(context, tf('{g} yemlemesi kaydedildi', {'g': group}));
            },
            icon: const Icon(Icons.check),
            label: Text(t('Yemleme yapıldı, stoktan düş')),
          ),
        ],
      ),
    );
  }

  /// Yemleme kaydı kullanılan grupta son 7 günde girilmeyen günler: tahmini sayıldığını söyler, geriye dönük giriş sağlar.
  Widget _missedDays(AppStore s, String group) {
    final days = s.missingFeedDays(group);
    if (days.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: AppCard(
        color: C.warnBg,
        borderColor: C.warnBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tf('Son 7 günde {n} gün yemleme girilmedi', {'n': days.length}),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.warnInk)),
            const SizedBox(height: 2),
            Text(t('Bu günlerin yem gideri rasyondan tahmin edilip "tahmini" sayılıyor. Yemleme yaptıysanız güne dokunup rasyon kadar verildi diye kaydedin.'),
                style: const TextStyle(fontSize: 12.5, color: C.warnInk)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in days)
                  ActionChip(
                    label: Text(fmtIsoDate(d)),
                    backgroundColor: Colors.white,
                    onPressed: () => _feedPastDay(s, group, d),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _feedPastDay(AppStore s, String group, String iso) async {
    final heads = s.headcountAt(group, iso);
    final ration = s.rationAt(group, iso);
    final kg = <int, double>{for (final e in ration.entries) e.key: (e.value * heads * 10).round() / 10};
    final total = kg.values.fold(0.0, (a, b) => a + b);
    final ok = await confirm(
      context,
      title: tf('{d} yemlemesi', {'d': fmtIsoDate(iso)}),
      message: tf('{g} grubuna o günkü rasyon kadar ({kg}, {n} baş) yem verildi olarak kaydedilsin mi? Miktar stoktan düşülür.',
          {'g': group, 'kg': fmtKg(total), 'n': heads}),
      ok: t('Kaydet'),
    );
    if (!ok) return;
    await s.feedGroup(group, kg, planned: kg, date: iso);
    if (mounted) showSnack(context, tf('{d} yemlemesi kaydedildi', {'d': fmtIsoDate(iso)}));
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
    final actual = s.actualDailyUseKg(f.id!);
    final planned = s.dailyUseKg(f.id!);
    final use = actual ?? planned;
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
                    Text(days == null ? t('Kullanılmıyor') : tf('{n} gün', {'n': days}), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: color)),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(child: Text(tf('Stok: {x}', {'x': fmtTon(f.stockKg)}), style: const TextStyle(fontSize: 12.5, color: C.muted))),
                    Text('${tf('{x} / gün', {'x': fmtKg(use)})} · ${fmtNum(f.pricePerKg, decimals: 2)} $cur/kg', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                  ],
                ),
                if (actual != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    planned > 0 && (actual - planned).abs() / planned > 0.15
                        ? tf('Son 14 günün yemleme kayıtlarına göre; rasyondaki plan {x}/gün', {'x': fmtKg(planned)})
                        : t('Son 14 günün yemleme kayıtlarına göre'),
                    style: TextStyle(
                        fontSize: 11.5,
                        color: planned > 0 && (actual - planned).abs() / planned > 0.15 ? C.warnInk : C.muted),
                  ),
                ],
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
    return showAppSheet<void>(context, title: tf('{g} rasyonu', {'g': group}), builder: (_) => _RationForm(group: group));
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
        Text(t('Hayvan başına günlük kaç kg veriyorsunuz? Vermediğiniz yemi boş bırakın.'),
            style: TextStyle(fontSize: 13.5, color: C.muted)),
        const SizedBox(height: 12),
        if (s.feeds.isEmpty) Text(t('Önce yem stoğu ekleyin.'), style: TextStyle(color: C.muted)),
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
        InfoBanner(
          t('Bu miktarlar sizin rasyonunuzdur; uygulama bilimsel öneri vermez. Ani rasyon değişikliklerinde veteriner veya besleme uzmanına danışın.'),
          kind: BannerKind.info,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () async {
            // Grubun ilk rasyonu: geçmiş günler için de bu rasyon geçerli sayılır (başlangıç değeri).
            final first = s.rationOf(widget.group).isEmpty && !s.rationHistory.any((h) => h.groupName == widget.group);
            for (final e in _c.entries) {
              await s.setRation(widget.group, e.key, parseNum(e.value.text) ?? 0.0, date: first ? '0000-01-01' : null);
            }
            if (context.mounted) Navigator.of(context).pop();
          },
          child: Text(t('Rasyonu Kaydet')),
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
  late final TextEditingController _dm, _cp, _me, _ndf;

  String _v(double? x) => x == null ? '' : fmtInput(x, decimals: 1);

  @override
  void initState() {
    super.initState();
    final f = widget.feed;
    _stock = TextEditingController(text: fmtInput(f.stockKg / 1000, decimals: 2));
    _price = TextEditingController(text: fmtInput(f.pricePerKg, decimals: 2));
    _dm = TextEditingController(text: _v(f.dm));
    _cp = TextEditingController(text: _v(f.cp));
    _me = TextEditingController(text: _v(f.me));
    _ndf = TextEditingController(text: _v(f.ndf));
  }

  @override
  void dispose() {
    for (final c in [_stock, _price, _dm, _cp, _me, _ndf]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _n(TextEditingController c) {
    final v = parseNum(c.text);
    return v == null || v <= 0 ? null : v;
  }

  String? _hint(double Function(FeedNutrients) pick) {
    final n = tableNutrients(widget.feed.name);
    return n == null ? null : tf('Tablo: {x}', {'x': fmtNum(pick(n), decimals: 1)});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t('Sayım yaptıysanız eldeki gerçek stoğu yazın.'), style: TextStyle(fontSize: 13.5, color: C.muted)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Field(label: t('Eldeki stok (ton)'), controller: _stock, number: true)),
            const SizedBox(width: 10),
            Expanded(child: Field(label: tf('Fiyat ({cur}/kg)', {'cur': cur}), controller: _price, number: true)),
          ],
        ),
        const SizedBox(height: 4),
        Text(t('Fiyatı değiştirirseniz eski günlerin yem gideri eski fiyatla kalır; yeni fiyat bugünden itibaren geçerli olur.'),
            style: const TextStyle(fontSize: 11.5, color: C.muted)),
        const SizedBox(height: 18),
        Text(t('Besin değerleri'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(
          tableNutrients(widget.feed.name) == null
              ? t('Bu yem tabloda yok. Etiket veya yem analizindeki değerleri girin; girilmezse tahminlerde hesaba katılmaz.')
              : t('Boş bırakılırsa tablo ortalaması kullanılır. Ticari yemlerde etiketteki, kendi yeminizde analiz değerlerini girin.'),
          style: const TextStyle(fontSize: 12, color: C.muted),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Field(label: t('Kuru madde (%)'), controller: _dm, number: true, hint: _hint((n) => n.dm))),
            const SizedBox(width: 10),
            Expanded(child: Field(label: t('Ham protein (KM %)'), controller: _cp, number: true, hint: _hint((n) => n.cp))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Field(label: t('ME (MJ/kg KM)'), controller: _me, number: true, hint: _hint((n) => n.me))),
            const SizedBox(width: 10),
            Expanded(child: Field(label: t('NDF (KM %)'), controller: _ndf, number: true, hint: _hint((n) => n.ndf))),
          ],
        ),
        const SizedBox(height: 4),
        Text(t('KM: kuru madde. ME: metabolik enerji; etiketteki kcal/kg değerini 4,184 ile çarpıp 1000\'e bölün, sonra KM oranına bölün.'),
            style: const TextStyle(fontSize: 11.5, color: C.muted)),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () async {
            final f = widget.feed
              ..stockKg = (parseNum(_stock.text) ?? 0.0) * 1000
              ..pricePerKg = parseNum(_price.text) ?? widget.feed.pricePerKg
              ..dm = _n(_dm)
              ..cp = _n(_cp)
              ..me = _n(_me)
              ..ndf = _n(_ndf);
            await StoreScope.read(context).updateFeed(f);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: Text(t('Kaydet')),
        ),
      ],
    );
  }
}

/// Yem stoğu ekleme penceresi.
Future<void> showAddStock(BuildContext context) =>
    showAppSheet<void>(context, title: t('Yem Stoğu Ekle'), builder: (_) => const _AddStockForm());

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
  String _name = t('Arpa');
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
      // Katalogdaki yemler için hazır fiyat verilmez: fiyat bölgeye ve zamana göre çok değişir,
      // kullanıcı kendi fiyatını girer. Kayıtlı yemlerde son fiyat öneri olarak kalır.
      for (final c in catalog) (t(c.$1), c.$2, s.feeds.where((f) => f.name == t(c.$1)).firstOrNull?.pricePerKg ?? 0.0),
      for (final f in s.feeds)
        if (!catalog.any((c) => t(c.$1) == f.name)) (f.name, f.icon, f.pricePerKg),
      (t('Diğer'), 'cuval', 0.0),
    ];
    final selected = names.firstWhere((n) => n.$1 == _name, orElse: () => names.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t('Yem türü'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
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
        if (_name == t('Diğer')) ...[
          const SizedBox(height: 10),
          Field(label: t('Yemin adı'), controller: _custom, hint: t('Örn. Şeker pancarı posası')),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Field(label: t('Miktar (ton)'), controller: _ton, number: true, hint: '2')),
            const SizedBox(width: 10),
            Expanded(
              child: Field(
                label: tf('Fiyat ({cur}/kg)', {'cur': cur}),
                controller: _price,
                number: true,
                hint: selected.$3 > 0 ? fmtNum(selected.$3, decimals: 2) : '',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ChoiceRow<bool>(
          options: [(false, t('Satın alındı')), (true, t('Kendi üretimim'))],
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
            final name = _name == t('Diğer') ? _custom.text.trim() : _name;
            if (name.isEmpty) {
              setState(() => _error = t('Yemin adını yazın.'));
              return;
            }
            if (ton == null || ton <= 0) {
              setState(() => _error = t('Miktarı ton olarak girin (örn. 2 veya 0,5).'));
              return;
            }
            final typed = parseNum(_price.text);
            if (typed == null && selected.$3 <= 0) {
              setState(() => _error = t('Kilo fiyatını girin. Kendi üretiminizse tahmini maliyetini yazın.'));
              return;
            }
            final price = typed ?? selected.$3;
            await s.addStock(name: name, kg: ton * 1000, price: price, icon: _icon);
            if (context.mounted) {
              Navigator.of(context).pop();
              showSnack(context, tf('{x} stoğa eklendi', {'x': '${fmtTon(ton * 1000)} ${name.toLowerCase()}${_own ? ' (${t('kendi üretim')})' : ''}'}));
            }
          },
          child: Text(t('Stoğa Ekle')),
        ),
        const SizedBox(height: 6),
        Text(t('İleride fatura fotoğrafından da okunabilir; kayıt yine sizin onayınızla yapılır.'),
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: C.muted)),
      ],
    );
  }
}
