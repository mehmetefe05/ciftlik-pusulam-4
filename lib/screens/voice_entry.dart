// Sesle kayıt: Android'in ses penceresi açılır, söylenen cümle kayda çevrilir ve
// HER ZAMAN düzenlenebilir bir onay ekranında gösterilir. Kullanıcı onaylamadan hiçbir şey kaydedilmez.
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/region.dart';
import '../logic/voice_parse.dart';
import '../platform/speech.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animal_filter.dart';
import 'quick_entry.dart';

/// Sesle kayıt şimdilik yalnızca Türkçe cümleleri anlar.
bool get voiceEntryAvailable => Region.current.lang == 'tr';

const voiceExamples = [
  '1234 numara 480 kilo geldi',
  "1234'e 5 kilo arpa verdim",
  'Besi grubuna 40 kilo saman verdim',
  'Sarıkız sabah 18 litre süt verdi',
  'Besi grubuna şap aşısı yapıldı',
  '1234 için veterinere 1500 lira ödedim',
];

Future<void> startVoiceEntry(BuildContext context) async {
  final s = StoreScope.read(context);
  while (context.mounted) {
    List<String>? heard;
    try {
      heard = await Speech.listen(prompt: t('Söyleyin, ör. "1234 numara 480 kilo geldi"'));
    } on SpeechUnavailable {
      if (context.mounted) await _noRecognizer(context);
      return;
    }
    if (heard == null || !context.mounted) return; // vazgeçti
    final cmd = heard.isEmpty
        ? VoiceCommand('')
        : parseBest(heard, animals: s.activeAnimals, feeds: s.feeds, groups: s.groups);
    final next = await showAppSheet<String>(
      context,
      title: t('Sesle kayıt'),
      builder: (_) => _VoiceConfirm(cmd: cmd, heard: heard!),
    );
    if (next != 'again') return;
  }
}

Future<void> _noRecognizer(BuildContext context) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Konuşma tanıma bulunamadı')),
        content: Text(t('Bu cihazda Google’ın konuşma tanıma hizmeti yok ya da kapalı. Play Store’dan "Google" uygulamasını yükleyip güncelleyin, sonra tekrar deneyin.')),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(t('Tamam')))],
      ),
    );

/// Ana ekranda "Hızlı kayıt" düğmesinin üstündeki küçük mikrofon düğmesi.
class VoiceFab extends StatelessWidget {
  const VoiceFab({super.key});

  @override
  Widget build(BuildContext context) => FloatingActionButton.small(
        heroTag: 'sesle-kayit',
        tooltip: t('Sesle kayıt'),
        backgroundColor: C.leafBg,
        foregroundColor: C.green,
        elevation: 2,
        shape: const CircleBorder(side: BorderSide(color: C.leafBorder, width: 1.5)),
        onPressed: () => startVoiceEntry(context),
        child: const AppIcon(Ic.mic, size: 24, color: C.green, stroke: 2),
      );
}

class _VoiceConfirm extends StatefulWidget {
  final VoiceCommand cmd;
  final List<String> heard;
  const _VoiceConfirm({required this.cmd, required this.heard});

  @override
  State<_VoiceConfirm> createState() => _VoiceConfirmState();
}

class _VoiceConfirmState extends State<_VoiceConfirm> {
  final _text = TextEditingController();
  final _amount = TextEditingController();
  final _name = TextEditingController();
  final _cost = TextEditingController();
  final _wdDays = TextEditingController();

  VoiceKind _kind = VoiceKind.unknown;
  Animal? _animal;
  List<Animal> _choices = [];
  String? _group;
  bool _all = false;
  Feed? _feed;
  List<Feed> _feedChoices = [];
  bool _perHead = false;
  String _session = 'Günlük';
  String _healthType = HealthType.asi;
  String _category = 'Diğer';
  String _wdType = 'Et';
  int _daysAgo = 0;
  bool _understood = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load(widget.cmd);
  }

  @override
  void dispose() {
    for (final c in [_text, _amount, _name, _cost, _wdDays]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(VoiceCommand c) {
    _text.text = c.heard;
    _kind = c.kind;
    _animal = c.animal;
    _choices = c.animalChoices;
    _group = c.group;
    _all = c.allAnimals;
    _feed = c.feed;
    _feedChoices = c.feedChoices;
    _perHead = c.perHead;
    _session = c.session;
    _healthType = c.healthType;
    _category = c.expenseCategory;
    _daysAgo = c.daysAgo;
    _amount.text = c.amount == null ? '' : fmtInput(c.amount!, decimals: c.amount! % 1 == 0 ? 0 : 1);
    _cost.text = c.cost == null ? '' : fmtInput(c.cost!, decimals: 0);
    _name.text = c.healthName;
    _understood = c.kind != VoiceKind.unknown || c.hasTarget || c.amount != null;
  }

  void _reparse(String text) {
    final s = StoreScope.read(context);
    setState(() => _load(parseVoice(text, animals: s.activeAnimals, feeds: s.feeds, groups: s.groups)));
  }

  List<Animal> _targets(AppStore s) => _animal != null
      ? [_animal!]
      : _group != null
          ? s.animalsInGroup(_group!)
          : _all
              ? s.activeAnimals
              : const [];

  double? get _num => parseNum(_amount.text);

  /// Gruba ya da tüm hayvanlara verilen toplam yem
  double _feedTotal(AppStore s) {
    final kg = _num ?? 0;
    if (_animal != null) return kg;
    return _perHead ? kg * _targets(s).length : kg;
  }

  // ------------------------------------------------------------ Kaydetme

  String? _validate(AppStore s) {
    if (_kind == VoiceKind.unknown) return t('Kayıt türünü seçin.');
    if (_targets(s).isEmpty) {
      return _kind == VoiceKind.weigh ? t('Hayvanı seçin.') : t('Hayvanı ya da grubu seçin.');
    }
    if (_kind == VoiceKind.milk && _all) return t('Süt için bir hayvan ya da grup seçin.');
    if (_kind != VoiceKind.health && (_num == null || _num! <= 0)) return t('Miktarı girin.');
    if (_kind == VoiceKind.feed) {
      if (_feed == null) return t('Yemi seçin.');
      if (_feed!.stockKg <= 0) return t('Bu yemden stokta yok. Önce yem stoğu ekleyin.');
    }
    return null;
  }

  Future<void> _save({required bool again}) async {
    final s = StoreScope.read(context);
    final err = _validate(s);
    if (err != null) {
      showSnack(context, err);
      return;
    }
    setState(() => _busy = true);
    final date = toIso(today().subtract(Duration(days: _daysAgo)));
    final targets = _targets(s);
    final n = targets.length;
    final v = _num ?? 0;
    String done;
    try {
      switch (_kind) {
        case VoiceKind.weigh:
          await s.addWeighing(_animal!.id!, date, v, note: t('Sesle kayıt'));
          done = tf('{tag}: {kg} kaydedildi.', {'tag': _animal!.tag, 'kg': fmtKg(v)});
        case VoiceKind.feed:
          final f = _feed!;
          if (_animal != null) {
            await s.feedSingle(_animal!, f, v, date: date);
          } else {
            // Grup ya da tüm hayvanlar: her besleme grubuna hayvan sayısıyla orantılı pay
            final total = _feedTotal(s);
            final byGroup = <String, int>{};
            for (final a in targets) {
              byGroup[a.groupName] = (byGroup[a.groupName] ?? 0) + 1;
            }
            for (final e in byGroup.entries) {
              final share = total * e.value / n;
              final plan = s.rations
                  .where((r) => r.groupName == e.key && r.feedId == f.id)
                  .fold(0.0, (t, r) => t + r.kgPerHead * e.value);
              await s.feedGroup(e.key, {f.id!: share}, planned: {f.id!: plan}, date: date);
            }
          }
          done = tf('{feed}: {kg} yem kaydedildi.', {'feed': f.name, 'kg': fmtKg(_feedTotal(s))});
        case VoiceKind.milk:
          if (_animal != null) {
            await s.addMilk([
              MilkRecord(date: date, animalId: _animal!.id, groupName: _animal!.groupName, species: _animal!.species, session: _session, liters: v)
            ]);
          } else {
            final counts = <String, int>{};
            for (final a in targets) {
              counts[a.species] = (counts[a.species] ?? 0) + 1;
            }
            final sp = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
            await s.addMilk([MilkRecord(date: date, groupName: _group!, species: sp, session: _session, liters: v)]);
          }
          done = tf('{l} litre süt kaydedildi.', {'l': fmtNum(v, decimals: v % 1 == 0 ? 0 : 1)});
        case VoiceKind.health:
          final name = _name.text.trim().isEmpty ? HealthType.label(_healthType) : _name.text.trim();
          final cost = parseNum(_cost.text) ?? 0;
          final wd = _healthType == HealthType.tedavi ? (int.tryParse(_wdDays.text.trim()) ?? 0) : 0;
          for (final a in targets) {
            await s.addHealth(HealthRecord(
              animalId: a.id!,
              type: _healthType,
              name: name,
              date: date,
              done: _healthType == HealthType.asi,
              ongoing: _healthType == HealthType.tedavi,
              withdrawalEnd: wd > 0 ? toIso(fromIso(date).add(Duration(days: wd))) : null,
              withdrawalType: wd > 0 ? _wdType : '',
              cost: cost / n,
            ));
          }
          done = n == 1
              ? tf('{tag}: {name} kaydedildi.', {'tag': targets.first.tag, 'name': name})
              : tf('{n} hayvana {name} kaydedildi.', {'n': n, 'name': name});
        case VoiceKind.expense:
          for (final a in targets) {
            await s.addExpense(Expense(animalId: a.id!, category: _category, amount: v / n, date: date));
          }
          done = tf('{money} gider kaydedildi.', {'money': fmtMoney(v)});
        case VoiceKind.unknown:
          return;
      }
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, t('Kaydedilemedi. Bu çiftlikte kayıt yetkiniz olmayabilir.'));
      }
      return;
    }
    if (!mounted) return;
    showSnack(context, done);
    Navigator.of(context).pop(again ? 'again' : 'done');
  }

  // ------------------------------------------------------------ Uyarılar

  List<(BannerKind, String)> _notes(AppStore s) {
    final out = <(BannerKind, String)>[];
    final v = _num;
    final targets = _targets(s);
    switch (_kind) {
      case VoiceKind.weigh:
        final a = _animal;
        if (a != null && v != null && v > 0) {
          final last = s.lastWeight(a);
          final max = Species.isLarge(a.species) ? 1500.0 : 200.0;
          if (v > max) {
            out.add((BannerKind.error, tf('{kg} bir {sp} için çok yüksek. Rakamı kontrol edin.', {'kg': fmtKg(v), 'sp': Species.label(a.species)})));
          } else if (last != null && last > 0 && (v - last).abs() / last > 0.25) {
            out.add((BannerKind.warn, tf('Son tartım {kg} idi; fark büyük. Rakamı kontrol edin.', {'kg': fmtKg(last)})));
          }
        }
      case VoiceKind.feed:
        final f = _feed;
        if (f != null && v != null && v > 0) {
          final total = _feedTotal(s);
          if (f.stockKg <= 0) {
            out.add((BannerKind.error, t('Bu yemden stokta yok. Önce yem stoğu ekleyin.')));
          } else if (total > f.stockKg + 0.01) {
            out.add((BannerKind.warn, tf('Stokta {kg} var; kayda en fazla bu kadar geçer.', {'kg': fmtKg(f.stockKg)})));
          }
          if (_animal == null && targets.isNotEmpty) {
            out.add((BannerKind.info, tf('Toplam {kg}, {n} hayvan.', {'kg': fmtKg(total), 'n': targets.length})));
          }
        }
      case VoiceKind.milk:
        final a = _animal;
        if (a != null && v != null && v > (Species.isLarge(a.species) ? 70 : 8)) {
          out.add((BannerKind.warn, t('Bir hayvan için çok yüksek bir süt miktarı. Rakamı kontrol edin.')));
        }
        final inWd = targets.where((x) => (s.withdrawalFor(x.id!)?.withdrawalType ?? '').contains('Süt')).toList();
        if (inWd.isNotEmpty) {
          out.add((
            BannerKind.error,
            inWd.length == 1
                ? tf('{tag} süt arınma süresinde; sütü satılmamalı.', {'tag': inWd.first.tag})
                : tf('{n} hayvan süt arınma süresinde; sütleri satılmamalı.', {'n': inWd.length}),
          ));
        }
      case VoiceKind.health:
        if (targets.length > 1) {
          out.add((BannerKind.info, tf('{n} hayvanın her birine ayrı kayıt açılır.', {'n': targets.length})));
        }
      case VoiceKind.expense:
        if (targets.length > 1 && v != null && v > 0) {
          out.add((
            BannerKind.info,
            tf('{n} hayvana eşit bölünür: hayvan başı {money}.', {'n': targets.length, 'money': fmtMoney(v / targets.length)}),
          ));
        }
      case VoiceKind.unknown:
        break;
    }
    return out;
  }

  // ------------------------------------------------------------ Seçiciler

  Future<void> _pickAnimal() async {
    final a = await pickAnimal(context);
    if (a == null || !mounted) return;
    setState(() {
      _animal = a;
      _choices = [];
      _group = null;
      _all = false;
    });
  }

  Future<void> _pickGroup() async {
    final s = StoreScope.read(context);
    final allowAll = _kind != VoiceKind.milk;
    final g = await showAppSheet<String>(
      context,
      title: t('Grup seçin'),
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final g in s.groups.where((g) => s.animalsInGroup(g).isNotEmpty))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const IconTile(Ic.cow, fg: C.green, bg: C.leafBg, box: 42, size: 24),
              title: Text(g, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(tf('{n} hayvan', {'n': s.animalsInGroup(g).length})),
              onTap: () => Navigator.of(ctx).pop(g),
            ),
          if (allowAll)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const IconTile(Ic.tasks, fg: C.green, bg: C.leafBg, box: 42, size: 24),
              title: Text(t('Tüm hayvanlar'), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(tf('{n} hayvan', {'n': s.activeAnimals.length})),
              onTap: () => Navigator.of(ctx).pop('\u0000all'),
            ),
        ],
      ),
    );
    if (g == null || !mounted) return;
    setState(() {
      _animal = null;
      _choices = [];
      _all = g == '\u0000all';
      _group = _all ? null : g;
    });
  }

  // ------------------------------------------------------------ Görünüm

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(s, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
      );

  Widget _targetSection(AppStore s) {
    final canGroup = _kind != VoiceKind.weigh;
    if (_animal != null) {
      return AnimalRowTile(
        animal: _animal!,
        kg: s.lastWeight(_animal!),
        subRight: t('Değiştir'),
        subRightColor: C.green,
        onTap: _pickAnimal,
      );
    }
    if (_choices.length > 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoBanner(tf('Bu numaraya {n} hayvan uyuyor. Hangisi?', {'n': _choices.length})),
          const SizedBox(height: 6),
          for (final a in _choices)
            AnimalRowTile(animal: a, kg: s.lastWeight(a), onTap: () => setState(() {
                  _animal = a;
                  _choices = [];
                })),
        ],
      );
    }
    if ((_group != null || _all) && canGroup) {
      final n = _targets(s).length;
      return Material(
        color: C.leafBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _pickGroup,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const IconTile(Ic.cow, fg: C.green, bg: Colors.white, box: 44, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_all ? t('Tüm hayvanlar') : tf('Grup: {g}', {'g': _group!}),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(tf('{n} hayvan', {'n': n}), style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Text(t('Değiştir'), style: const TextStyle(color: C.green, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _pickAnimal,
            icon: const AppIcon(Ic.cow, size: 20, color: C.green),
            label: Text(t('Hayvan seç')),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ),
        if (canGroup) ...[
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickGroup,
              icon: const AppIcon(Ic.tasks, size: 20, color: C.green),
              label: Text(t('Grup seç')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _fields(AppStore s) {
    switch (_kind) {
      case VoiceKind.weigh:
        return [_label(t('Ağırlık')), Field(label: t('Kilo (kg)'), controller: _amount, number: true, onChanged: (_) => setState(() {}))];
      case VoiceKind.feed:
        final options = _feedChoices.length > 1 ? _feedChoices : s.feeds;
        return [
          _label(t('Yem')),
          if (s.feeds.isEmpty)
            InfoBanner(t('Önce yem stoğu ekleyin.'))
          else ...[
            if (_feedChoices.length > 1) Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(t('Birden fazla yem uyuyor, hangisi?'), style: const TextStyle(color: C.amber, fontWeight: FontWeight.w700)),
            ),
            ChoiceRow<int?>(
              wrap: true,
              height: 42,
              options: [for (final f in options) (f.id, '${f.name} · ${fmtKg(f.stockKg)}')],
              selected: _feed?.id,
              onSelect: (id) => setState(() {
                _feed = s.feeds.firstWhere((f) => f.id == id);
                _feedChoices = [];
              }),
            ),
            if (_feedChoices.length > 1)
              TextButton(onPressed: () => setState(() => _feedChoices = []), child: Text(t('Tüm yemleri göster'))),
          ],
          const SizedBox(height: 10),
          Field(
            label: _animal == null && _perHead ? t('Hayvan başı (kg)') : t('Miktar (kg)'),
            controller: _amount,
            number: true,
            onChanged: (_) => setState(() {}),
          ),
          if (_animal == null && (_group != null || _all))
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _perHead,
              onChanged: (v) => setState(() => _perHead = v),
              title: Text(t('Söylenen miktar hayvan başına'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
        ];
      case VoiceKind.milk:
        return [
          _label(t('Süt')),
          Field(label: t('Litre'), controller: _amount, number: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 10),
          ChoiceRow<String>(
            options: [('Sabah', t('Sabah')), ('Akşam', t('Akşam')), ('Günlük', t('Günlük'))],
            selected: _session,
            onSelect: (v) => setState(() => _session = v),
            height: 42,
          ),
        ];
      case VoiceKind.health:
        return [
          _label(t('Sağlık')),
          ChoiceRow<String>(
            options: [
              (HealthType.asi, HealthType.label(HealthType.asi)),
              (HealthType.tedavi, HealthType.label(HealthType.tedavi)),
              (HealthType.muayene, HealthType.label(HealthType.muayene)),
            ],
            selected: _healthType,
            onSelect: (v) => setState(() => _healthType = v),
            height: 42,
          ),
          const SizedBox(height: 10),
          Field(
            label: _healthType == HealthType.asi
                ? t('Aşı adı')
                : _healthType == HealthType.tedavi
                    ? t('İlaç / tedavi')
                    : t('Not'),
            controller: _name,
          ),
          const SizedBox(height: 10),
          Field(label: t('Ücret (isteğe bağlı)'), controller: _cost, number: true),
          if (_healthType == HealthType.tedavi) ...[
            const SizedBox(height: 10),
            Field(
              label: t('İlaç arınma süresi (gün, varsa)'),
              controller: _wdDays,
              number: true,
              onChanged: (_) => setState(() {}),
            ),
            if ((int.tryParse(_wdDays.text.trim()) ?? 0) > 0) ...[
              const SizedBox(height: 8),
              ChoiceRow<String>(
                options: [('Et', t('Et')), ('Süt', t('Süt')), ('Et ve süt', t('Et + süt'))],
                selected: _wdType,
                onSelect: (v) => setState(() => _wdType = v),
                height: 42,
              ),
            ],
          ],
        ];
      case VoiceKind.expense:
        return [
          _label(t('Gider')),
          Field(label: t('Tutar'), controller: _amount, number: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 10),
          ChoiceRow<String>(
            wrap: true,
            height: 42,
            options: [
              ('Veteriner', t('Veteriner')),
              ('Aşı & ilaç', t('Aşı & ilaç')),
              ('Nakliye', t('Nakliye')),
              ('İşçilik', t('İşçilik')),
              ('Ek yem', t('Ek yem')),
              ('Diğer', t('Diğer')),
            ],
            selected: _category,
            onSelect: (v) => setState(() => _category = v),
          ),
        ];
      case VoiceKind.unknown:
        return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final others = widget.heard.where((h) => h.trim() != _text.text.trim()).take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Duyulan cümle (düzeltilebilir)
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          decoration: BoxDecoration(color: C.sand, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              const AppIcon(Ic.mic, size: 22, color: C.green),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  onSubmitted: _reparse,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    hintText: t('Söylediğinizi buraya da yazabilirsiniz'),
                  ),
                ),
              ),
              IconButton(
                tooltip: t('Yeniden yorumla'),
                onPressed: () => _reparse(_text.text),
                icon: const Icon(Icons.refresh, color: C.green),
              ),
            ],
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(t('Başka duyulan:'), style: const TextStyle(color: C.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
              for (final o in others) ActionChip(label: Text(o, style: const TextStyle(fontSize: 12.5)), onPressed: () => _reparse(o)),
            ],
          ),
        ],
        if (!_understood) ...[
          const SizedBox(height: 10),
          InfoBanner(t('Ne kaydedileceğini anlayamadım. Türünü aşağıdan seçin ya da tekrar söyleyin.')),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('Şöyle söyleyebilirsiniz:'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final e in voiceExamples)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('“$e”', style: const TextStyle(color: C.ink2, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
        ],
        _label(t('Kayıt türü')),
        ChoiceRow<VoiceKind>(
          wrap: true,
          height: 42,
          options: [
            (VoiceKind.weigh, t('Tartım')),
            (VoiceKind.feed, t('Yem')),
            if (s.showMilkModule || _kind == VoiceKind.milk) (VoiceKind.milk, t('Süt')),
            (VoiceKind.health, t('Sağlık')),
            (VoiceKind.expense, t('Gider')),
          ],
          icons: const {
            VoiceKind.weigh: Ic.scale,
            VoiceKind.feed: Ic.sack,
            VoiceKind.milk: Ic.milk,
            VoiceKind.health: Ic.syringe,
            VoiceKind.expense: Ic.coins,
          },
          selected: _kind,
          onSelect: (k) => setState(() {
            _kind = k;
            _understood = true;
            if (k == VoiceKind.weigh) {
              _group = null;
              _all = false;
            }
          }),
        ),
        if (_kind != VoiceKind.unknown) ...[
          _label(_kind == VoiceKind.weigh ? t('Hayvan') : t('Hayvan ya da grup')),
          _targetSection(s),
          ..._fields(s),
          _label(t('Tarih')),
          ChoiceRow<int>(
            options: [(0, t('Bugün')), (1, t('Dün')), (2, t('Önceki gün'))],
            selected: _daysAgo,
            onSelect: (v) => setState(() => _daysAgo = v),
            height: 42,
          ),
          for (final (kind, text) in _notes(s)) ...[
            const SizedBox(height: 8),
            InfoBanner(text, kind: kind, icon: kind == BannerKind.info ? Ic.info : Ic.warn),
          ],
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy || _kind == VoiceKind.unknown ? null : () => _save(again: false),
          icon: const Icon(Icons.check),
          label: Text(t('Kaydet')),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy || _kind == VoiceKind.unknown ? null : () => _save(again: true),
          icon: const AppIcon(Ic.mic, size: 20, color: C.green),
          label: Text(t('Kaydet ve yenisini söyle')),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
        TextButton.icon(
          onPressed: _busy ? null : () => Navigator.of(context).pop('again'),
          icon: const Icon(Icons.replay),
          label: Text(t('Tekrar söyle')),
        ),
      ],
    );
  }
}
