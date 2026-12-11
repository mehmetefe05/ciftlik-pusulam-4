// Toplu işlemler: toplu tartım, hızlı hayvan ekleme, toplu grup değiştirme, Excel'den içe aktarma,
// raporlar (PDF/Excel) ve QR küpe etiketleri.
import 'package:flutter/material.dart';

import '../data/importer.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../platform/tag_scanner.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/reports.dart';
import '../logic/monetization_config.dart';
import 'premium_screen.dart';
import '../ui/icons.dart';
import 'animal_filter.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Hayvanlar ekranındaki "Toplu işlemler" menüsü.
Future<void> showToolsSheet(BuildContext context) => showAppSheet<void>(
      context,
      title: t('Toplu işlemler ve raporlar'),
      builder: (ctx) {
        void go(Widget w) {
          Navigator.of(ctx).pop();
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ToolTile(Ic.scale, t('Toplu tartım'), t('Bir grubun hepsini tek ekranda tartın'), () => go(const BulkWeighScreen())),
            _ToolTile(Ic.cow, t('Hızlı hayvan ekleme'), t('Aynı özellikte çok sayıda hayvanı küpe listesiyle ekleyin'), () => go(const QuickAddScreen())),
            _ToolTile(Ic.flag, t('Toplu grup değiştir'), t('Seçtiğiniz hayvanları başka besleme grubuna taşıyın'), () => go(const MoveGroupScreen())),
            _ToolTile(Ic.doc, t('Excel\'den içe aktar'), t('TÜRKVET veya kendi listenizden (.xlsx, .csv)'), () => go(const ImportScreen())),
            const Divider(height: 22),
            _ToolTile(Ic.doc, t('Çiftlik raporu (PDF)'), t('Hayvan listesi, aşılar, arınma, üreme, 12 ay kâr/zarar'),
                () => _run(ctx, () => Reports.farmReport(StoreScope.read(context))), premium: PremiumFeature.reports),
            _ToolTile(Ic.doc, t('Bütün kayıtlar (Excel)'), t('Hayvanlar, tartım, sağlık, üreme, süt, yemleme, gider'),
                () => _run(ctx, () => Reports.excelExport(StoreScope.read(context))), premium: PremiumFeature.reports),
            _ToolTile(Ic.qr, t('QR küpe etiketleri (PDF)'), t('Yazdırıp ahıra/küpeye yapıştırın; telefon kamerası küpe numarasını okur'),
                () => _run(ctx, () => Reports.qrLabels(StoreScope.read(context), StoreScope.read(context).activeAnimals)), premium: PremiumFeature.reports),
          ],
        );
      },
    );

Future<void> _run(BuildContext context, Future<void> Function() job) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!await ensureFeature(context, PremiumFeature.reports)) return;
  messenger.showSnackBar(SnackBar(content: Text(t('Hazırlanıyor…')), duration: const Duration(seconds: 2)));
  try {
    await job();
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t('Dosya hazırlanamadı.'))));
  }
}

class _ToolTile extends StatelessWidget {
  final String icon;
  final String title, sub;
  final VoidCallback onTap;
  final String? premium;
  const _ToolTile(this.icon, this.title, this.sub, this.onTap, {this.premium});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          padding: const EdgeInsets.all(12),
          onTap: onTap,
          child: Row(
            children: [
              IconTile(icon, fg: C.green, bg: C.leafBg, box: 42, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
                      if (premium != null) ...[const SizedBox(width: 6), PremiumLock(premium!)],
                    ]),
                    Text(sub, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: C.muted),
            ],
          ),
        ),
      );
}

/// Grup seçici: null = bütün aktif hayvanlar.
class _GroupChips extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelect;
  const _GroupChips({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final g in <String?>[null, ...s.groups])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(g ?? t('Tümü')),
                selected: selected == g,
                showCheckmark: false,
                selectedColor: C.green,
                backgroundColor: Colors.white,
                side: const BorderSide(color: C.border),
                labelStyle: TextStyle(fontWeight: FontWeight.w700, color: selected == g ? C.cream : C.ink2),
                onSelected: (_) => onSelect(g),
              ),
            ),
        ],
      ),
    );
  }
}

// ======================================================================= Toplu tartım
class BulkWeighScreen extends StatefulWidget {
  final String? group;
  const BulkWeighScreen({super.key, this.group});

  @override
  State<BulkWeighScreen> createState() => _BulkWeighScreenState();
}

class _BulkWeighScreenState extends State<BulkWeighScreen> {
  String? _group;
  DateTime _date = today();
  final Map<int, TextEditingController> _c = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _group = widget.group;
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrl(int id) => _c.putIfAbsent(id, TextEditingController.new);

  /// Kamerayla okunan hayvanın kilosunu sorar ve listedeki kutuya yazar.
  Future<void> _weighScanned(BuildContext context, ScanResult r) async {
    final a = r.animal;
    if (a == null) {
      showSnack(context, tf('{tag} numaralı kayıtlı hayvan bulunamadı.', {'tag': r.tag}));
      return;
    }
    if (_group != null && a.groupName != _group) setState(() => _group = null);
    final kgCtrl = TextEditingController(text: _ctrl(a.id!).text);
    final ok = await showAppSheet<bool>(
      context,
      title: tf('{tag} kilosu', {'tag': a.label}),
      builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Field(label: t('Kilo (kg)'), controller: kgCtrl, number: true),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(t('Tamam'))),
      ]),
    );
    if (ok == true) setState(() => _ctrl(a.id!).text = kgCtrl.text);
    kgCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final list = (_group == null ? s.activeAnimals : s.animalsInGroup(_group!))..sort((a, b) => a.tag.compareTo(b.tag));
    final entered = list.where((a) => (parseNum(_c[a.id]?.text) ?? 0) > 0).length;
    return Scaffold(
      appBar: AppBar(title: Text(t('Toplu tartım')), actions: [
        ScanTagButton(onResult: (r) => _weighScanned(context, r)),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          _GroupChips(selected: _group, onSelect: (g) => setState(() => _group = g)),
          const SizedBox(height: 10),
          DateField(label: t('Tartım tarihi'), value: _date, lastDate: today(), onChanged: (d) => setState(() => _date = d ?? _date)),
          const SizedBox(height: 8),
          Text(t('Sadece tarttığınız hayvanların kilosunu yazın; boş bırakılanlar kaydedilmez.'), style: const TextStyle(fontSize: 12.5, color: C.muted)),
          const SizedBox(height: 10),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(t('Bu grupta aktif hayvan yok.'), textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
            ),
          for (final a in list) _row(s, a),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: entered == 0 || _saving ? null : () => _save(s, list),
            icon: const Icon(Icons.check),
            label: Text(tf('{n} tartımı kaydet', {'n': entered})),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), elevation: 3),
          ),
        ),
      ),
    );
  }

  /// Son tartıma göre %30'dan fazla fark: büyük ihtimalle yazım hatası.
  bool _odd(AppStore s, Animal a) {
    final kg = parseNum(_c[a.id]?.text);
    final last = s.lastWeight(a);
    return kg != null && kg > 0 && last != null && last > 0 && ((kg - last) / last).abs() > 0.3;
  }

  Widget _row(AppStore s, Animal a) {
    final last = s.lastWeight(a);
    final ws = s.weighingsOf(a.id!);
    final odd = _odd(s, a);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: odd ? C.warnBg : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: odd ? C.warnBorder : C.border),
      ),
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
                  last == null
                      ? t('Önceki tartım yok')
                      : tf('Son: {kg} · {d}', {'kg': fmtKg(last), 'd': ws.isEmpty ? fmtIsoDate(a.entryDate) : fmtIsoDate(ws.last.date)}),
                  style: TextStyle(fontSize: 12, color: odd ? C.warnInk : C.muted),
                ),
                if (odd) Text(t('Son tartımdan çok farklı, kontrol edin'), style: const TextStyle(fontSize: 11.5, color: C.warnInk, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          SizedBox(
            width: 100,
            child: TextField(
              controller: _ctrl(a.id!),
              onChanged: (_) => setState(() {}),
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: numberFormatters,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(suffixText: 'kg', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(AppStore s, List<Animal> list) async {
    final odd = list.where((a) => _odd(s, a)).length;
    if (odd > 0) {
      final ok = await confirm(context,
          title: t('Kilo çok farklı görünüyor'),
          message: tf('{n} hayvanın kilosu son tartımdan %30\'dan fazla farklı. Yine de kaydedilsin mi?', {'n': odd}),
          ok: t('Kaydet'));
      if (!ok) return;
    }
    setState(() => _saving = true);
    final kg = <int, double>{
      for (final a in list)
        if ((parseNum(_c[a.id]?.text) ?? 0) > 0) a.id!: parseNum(_c[a.id]?.text)!,
    };
    await s.addWeighings(kg, toIso(_date));
    if (!mounted) return;
    showSnack(context, tf('{n} tartım kaydedildi', {'n': kg.length}));
    Navigator.of(context).pop();
  }
}

// ======================================================================= Hızlı ekleme
class QuickAddScreen extends StatefulWidget {
  const QuickAddScreen({super.key});

  @override
  State<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends State<QuickAddScreen> {
  String _species = Species.sigir;
  bool _speciesSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_speciesSet) return;
    _speciesSet = true;
    _species = StoreScope.read(context).farmSpecies.first;
  }
  String _sex = 'Erkek';
  String _purpose = '';
  final _breed = TextEditingController();
  final _group = TextEditingController();
  final _tags = TextEditingController();
  final _price = TextEditingController();
  DateTime _entry = today();
  DateTime? _birth;
  bool _saving = false;

  @override
  void dispose() {
    _breed.dispose();
    _group.dispose();
    _tags.dispose();
    _price.dispose();
    super.dispose();
  }

  /// Her satır: "KÜPE" ya da "KÜPE KİLO". "TR34-100..120" aralık yazımı da desteklenir.
  List<(String, double?)> _parse() {
    final out = <(String, double?)>[];
    for (final raw in _tags.text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final range = RegExp(r'^(.*?)(\d+)\s*\.\.\s*(\d+)$').firstMatch(line);
      if (range != null) {
        final prefix = range[1]!, a = range[2]!, b = range[3]!;
        final from = int.parse(a), to = int.parse(b);
        if (to >= from && to - from < 500) {
          for (var i = from; i <= to; i++) {
            out.add(('$prefix${i.toString().padLeft(a.length, '0')}', null));
          }
          continue;
        }
      }
      final parts = line.split(RegExp(r'[\s;,]+'));
      final kg = parts.length > 1 ? parseNum(parts.last) : null;
      final tag = kg != null ? parts.sublist(0, parts.length - 1).join(' ') : line;
      out.add((tag.toUpperCase(), kg));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final items = _parse();
    final dup = items.where((e) => s.tagExists(e.$1)).length;
    return Scaffold(
      appBar: AppBar(title: Text(t('Hızlı hayvan ekleme'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          Text(t('Tür'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(options: [for (final sp in StoreScope.of(context).speciesChoices(_species)) (sp, Species.label(sp))], icons: speciesIcons, selected: _species, height: 44, onSelect: (v) => setState(() => _species = v)),
          const SizedBox(height: 12),
          Text(t('Cinsiyet'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(options: [('Erkek', t('Erkek')), ('Dişi', t('Dişi'))], selected: _sex, height: 44, onSelect: (v) => setState(() => _sex = v)),
          const SizedBox(height: 12),
          Text(t('Amaç'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ChoiceRow<String>(
              options: [(Purpose.besi, t('Besi')), (Purpose.sut, t('Süt')), (Purpose.damizlik, t('Damızlık')), ('', t('Belirtilmedi'))],
              selected: _purpose,
              height: 44,
              wrap: true,
              onSelect: (v) => setState(() => _purpose = v)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Field(label: t('Irk'), controller: _breed)),
              const SizedBox(width: 10),
              Expanded(child: Field(label: t('Besleme grubu'), controller: _group, hint: t('Grupsuz'))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: DateField(label: t('Giriş tarihi'), value: _entry, lastDate: today(), onChanged: (d) => setState(() => _entry = d ?? _entry))),
              const SizedBox(width: 10),
              Expanded(child: DateField(label: t('Doğum tarihi (isteğe bağlı)'), value: _birth, allowEmpty: true, lastDate: today(), onChanged: (d) => setState(() => _birth = d))),
            ],
          ),
          const SizedBox(height: 12),
          Field(label: t('Hayvan başı alış fiyatı (isteğe bağlı)'), controller: _price, number: true),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text(t('Küpe numaraları'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
            TextButton.icon(
              onPressed: () async {
                final r = await scanEarTag(context, activeOnly: false);
                if (r == null) return;
                setState(() {
                  final cur = _tags.text.trimRight();
                  _tags.text = cur.isEmpty ? r.tag : '$cur\n${r.tag}';
                });
              },
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(t('Kamerayla ekle')),
            ),
          ]),
          const SizedBox(height: 6),
          TextField(
            controller: _tags,
            onChanged: (_) => setState(() {}),
            minLines: 5,
            maxLines: 12,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            decoration: InputDecoration(hintText: t('Her satıra bir küpe. Kilo yazmak için: TR340012 320\nAralık için: TR3400..20')),
          ),
          const SizedBox(height: 8),
          Text(
            dup > 0
                ? tf('{n} hayvan eklenecek ({d} küpe zaten kayıtlı, atlanacak)', {'n': items.length - dup, 'd': dup})
                : tf('{n} hayvan eklenecek', {'n': items.length}),
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: dup > 0 ? C.warnInk : C.green),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: items.length - dup <= 0 || _saving
                ? null
                : () async {
                    if (!await ensureCanAddAnimal(context, items.length - dup) || !context.mounted) return;
                    setState(() => _saving = true);
                    final group = _group.text.trim().isEmpty ? 'Grupsuz' : _group.text.trim();
                    final price = parseNum(_price.text);
                    final n = await s.addAnimals([
                      for (final e in items)
                        Animal(
                          tag: e.$1,
                          species: _species,
                          sex: _sex,
                          breed: _breed.text.trim(),
                          purpose: _purpose,
                          groupName: group,
                          entryDate: toIso(_entry),
                          birthDate: _birth == null ? null : toIso(_birth!),
                          entryWeight: e.$2,
                          buyPrice: price,
                        ),
                    ]);
                    if (!context.mounted) return;
                    showSnack(context, tf('{n} hayvan eklendi', {'n': n}));
                    Navigator.of(context).pop();
                  },
            icon: const Icon(Icons.check),
            label: Text(t('Hepsini ekle')),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), elevation: 3),
          ),
        ),
      ),
    );
  }
}

// ======================================================================= Toplu grup değiştirme
class MoveGroupScreen extends StatefulWidget {
  const MoveGroupScreen({super.key});

  @override
  State<MoveGroupScreen> createState() => _MoveGroupScreenState();
}

class _MoveGroupScreenState extends State<MoveGroupScreen> {
  String? _from;
  final Set<int> _sel = {};
  final _to = TextEditingController();
  DateTime _date = today();

  @override
  void dispose() {
    _to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final list = (_from == null ? s.activeAnimals : s.animalsInGroup(_from!))..sort((a, b) => a.tag.compareTo(b.tag));
    final target = _to.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(t('Toplu grup değiştir'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          Text(t('Hangi gruptan?'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          _GroupChips(selected: _from, onSelect: (g) => setState(() {
                _from = g;
                _sel.clear();
              })),
          const SizedBox(height: 10),
          Field(label: t('Yeni grup'), controller: _to, onChanged: (_) => setState(() {}), hint: t('Mevcut grup adı veya yeni ad')),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final g in s.groups)
              ActionChip(label: Text(g), onPressed: () => setState(() => _to.text = g)),
          ]),
          const SizedBox(height: 10),
          DateField(label: t('Geçiş tarihi'), value: _date, lastDate: today(), onChanged: (d) => setState(() => _date = d ?? _date)),
          const SizedBox(height: 4),
          Text(t('Geçiş tarihinden önceki günlerin yem gideri eski grubun rasyonuyla hesaplanır.'), style: const TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text(tf('{n} hayvan seçildi', {'n': _sel.length}), style: const TextStyle(fontWeight: FontWeight.w700))),
              TextButton(
                onPressed: () => setState(() => _sel.length == list.length ? _sel.clear() : _sel.addAll(list.map((a) => a.id!))),
                child: Text(_sel.length == list.length ? t('Seçimi kaldır') : t('Hepsini seç')),
              ),
            ],
          ),
          for (final a in list)
            AnimalRowTile(
              animal: a,
              kg: s.lastWeight(a),
              checked: _sel.contains(a.id),
              onTap: () => setState(() => _sel.contains(a.id) ? _sel.remove(a.id) : _sel.add(a.id!)),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _sel.isEmpty || target.isEmpty
                ? null
                : () async {
                    final chosen = list.where((a) => _sel.contains(a.id)).toList();
                    await s.moveAnimals(chosen, target, date: toIso(_date));
                    if (!context.mounted) return;
                    showSnack(context, tf('{n} hayvan {g} grubuna taşındı', {'n': chosen.length, 'g': target}));
                    Navigator.of(context).pop();
                  },
            icon: const Icon(Icons.swap_horiz),
            label: Text(target.isEmpty ? t('Yeni grubu yazın') : tf('{g} grubuna taşı', {'g': target})),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), elevation: 3),
          ),
        ),
      ),
    );
  }
}

// ======================================================================= İçe aktarma
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  ImportTable? _table;
  String _species = Species.sigir;
  bool _speciesSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_speciesSet) return;
    _speciesSet = true;
    _species = StoreScope.read(context).farmSpecies.first;
  }
  final _group = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _group.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final tb = await AnimalImporter.pick();
      setState(() {
        _table = tb;
        if (tb == null) _error = null;
        if (tb != null && !tb.fields.contains(ImportField.tag)) {
          _error = t('Küpe numarası sütunu bulunamadı. Sütun başlığını aşağıdan "Küpe" olarak seçin.');
        }
      });
    } catch (_) {
      setState(() => _error = t('Dosya okunamadı. .xlsx veya .csv olarak kaydedip tekrar deneyin (eski .xls desteklenmez).'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _fieldLabel(ImportField f) => switch (f) {
        ImportField.tag => t('Küpe'),
        ImportField.name => t('Adı'),
        ImportField.species => t('Tür'),
        ImportField.breed => t('Irk'),
        ImportField.sex => t('Cinsiyet'),
        ImportField.birth => t('Doğum tarihi'),
        ImportField.entry => t('Giriş tarihi'),
        ImportField.mother => t('Ana küpe'),
        ImportField.group => t('Grup'),
        ImportField.weight => t('Kilo'),
        ImportField.ignore => t('Kullanma'),
      };

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tb = _table;
    final animals = tb == null
        ? <Animal>[]
        : AnimalImporter.toAnimals(tb, defaultSpecies: _species, defaultGroup: _group.text.trim().isEmpty ? 'Grupsuz' : _group.text.trim());
    final dup = animals.where((a) => s.tagExists(a.tag)).length;
    return Scaffold(
      appBar: AppBar(title: Text(t('Excel\'den içe aktar'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          InfoBanner(
            t('TÜRKVET / il-ilçe müdürlüğünden aldığınız hayvan listesini veya kendi Excel dosyanızı seçin. İlk satırda sütun başlıkları olmalı (Küpe No, Irkı, Cinsiyeti, Doğum Tarihi…). Mevcut kayıtlar silinmez; aynı küpe atlanır.'),
            kind: BannerKind.info,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.upload_file),
            label: Text(tb == null ? t('Dosya seç (.xlsx, .csv)') : t('Başka dosya seç')),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          if (_error != null) ...[const SizedBox(height: 10), InfoBanner(_error!, kind: BannerKind.error)],
          if (tb != null) ...[
            const SizedBox(height: 14),
            SectionTitle(t('Sütunlar')),
            Text(t('Her sütunun neye karşılık geldiğini kontrol edin.'), style: const TextStyle(fontSize: 12.5, color: C.muted)),
            const SizedBox(height: 6),
            for (var i = 0; i < tb.headers.length; i++)
              Row(
                children: [
                  Expanded(
                    child: Text(tb.headers[i].isEmpty ? tf('{n}. sütun', {'n': i + 1}) : tb.headers[i],
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                  DropdownButton<ImportField>(
                    value: tb.fields[i],
                    items: [for (final f in ImportField.values) DropdownMenuItem(value: f, child: Text(_fieldLabel(f)))],
                    onChanged: (f) => setState(() => tb.fields[i] = f ?? ImportField.ignore),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            if (!tb.fields.contains(ImportField.species)) ...[
              Text(t('Dosyada tür sütunu yok; hepsi şu tür olarak eklensin:'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ChoiceRow<String>(options: [for (final sp in StoreScope.of(context).speciesChoices(_species)) (sp, Species.label(sp))], icons: speciesIcons, selected: _species, height: 42, onSelect: (v) => setState(() => _species = v)),
              const SizedBox(height: 12),
            ],
            if (!tb.fields.contains(ImportField.group)) ...[
              Field(label: t('Besleme grubu'), controller: _group, hint: t('Grupsuz'), onChanged: (_) => setState(() {})),
              const SizedBox(height: 12),
            ],
            SectionTitle(tf('Önizleme ({n} hayvan)', {'n': animals.length})),
            if (dup > 0) Text(tf('{d} küpe zaten kayıtlı, atlanacak.', {'d': dup}), style: const TextStyle(fontSize: 12.5, color: C.warnInk)),
            const SizedBox(height: 6),
            for (final a in animals.take(30))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  IconTile(Ic.forSpecies(a.species), fg: C.green, bg: C.leafBg, box: 32, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${a.label} · ${a.breed.isEmpty ? Species.label(a.species) : a.breed} · ${t(a.sex)} · ${a.birthDate == null ? '—' : fmtIsoDate(a.birthDate)}',
                      style: TextStyle(fontSize: 13, color: s.tagExists(a.tag) ? C.muted : C.ink),
                    ),
                  ),
                ]),
              ),
            if (animals.length > 30) Text(tf('… ve {n} hayvan daha', {'n': animals.length - 30}), style: const TextStyle(color: C.muted)),
          ],
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: tb == null
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: animals.length - dup <= 0 || _busy
                      ? null
                      : () async {
                          if (!await ensureCanAddAnimal(context, animals.length - dup) || !context.mounted) return;
                          setState(() => _busy = true);
                          final n = await s.addAnimals(animals);
                          if (!context.mounted) return;
                          showSnack(context, tf('{n} hayvan eklendi', {'n': n}));
                          Navigator.of(context).pop();
                        },
                  icon: const Icon(Icons.check),
                  label: Text(tf('{n} hayvanı ekle', {'n': animals.length - dup})),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), elevation: 3),
                ),
              ),
            ),
    );
  }
}
