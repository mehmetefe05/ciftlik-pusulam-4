import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/backup.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/notifications.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/tour.dart';
import '../ui/widgets.dart';
import 'animals_screen.dart';
import 'feed_plan_screen.dart';
import 'feed_screen.dart';
import 'health_screen.dart';
import 'milk_screen.dart';
import 'repro_screen.dart';
import '../data/reproduction.dart';
import 'profit_screen.dart';
import 'settings_screen.dart';
import 'slaughter_screen.dart';
import 'weight_screen.dart';
import '../platform/ads.dart';
import 'quick_entry.dart';
import 'voice_entry.dart';
import '../logic/monetization_config.dart';
import 'premium_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _go(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final alerts = s.alerts;
    final species = Species.all.where((sp) => s.countBySpecies(sp) > 0).toList();

    final showTour = s.settings['tour_done'] != '1';
    return Stack(children: [
      Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: voiceEntryAvailable ? 150 : 90),
          children: [
            _Header(onSettings: () => _go(context, const SettingsScreen())),
            Transform.translate(
              offset: const Offset(0, -18),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _HerdSummary(species: species),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final a in alerts.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GestureDetector(
                        onTap: () => _go(context, a.$2 ? const FeedScreen() : const HealthScreen()),
                        child: InfoBanner(a.$1, icon: a.$2 ? Ic.sack : Ic.syringe),
                      ),
                    ),
                  if (s.needsBackupReminder) ...[
                    _BackupReminder(store: s),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 4),
                  _MenuGrid(
                    tiles: [
                      _Tile(t('Hayvanlarım'), t('Liste & ekle'), Ic.cow, C.green, C.leafBg, () => _go(context, const AnimalsScreen()), key: TourKeys.animals),
                      _Tile(t('Kilo Takibi'), t('Tartım gir'), Ic.scale, C.blue, C.blueBg, () => _go(context, const WeightScreen()), key: TourKeys.weight),
                      _Tile(t('Yem & Yemleme'), t('Stok, rasyon'), Ic.sack, C.brown, C.brownBg, () => _go(context, const FeedScreen()), key: TourKeys.feed),
                      _Tile(t('Sağlık & Aşı'), tf('{n} aşı bekliyor', {'n': s.pendingVaccines.length}), Ic.syringe, C.red, C.redBg,
                          () => _go(context, const HealthScreen())),
                      if (s.showMilkModule)
                        _Tile(t('Süt Takibi'), tf('{n} lt bugün', {'n': fmtNum(_todayMilk(s), decimals: 1)}), Ic.milk, C.blue, C.blueBg,
                            () => _go(context, const MilkScreen())),
                      if (s.breedingFemales.isNotEmpty)
                        _Tile(t('Üreme Takibi'), _reproSub(s), Ic.heart, C.rust, C.rustBg, () => _go(context, const ReproHerdScreen())),
                      _Tile(t('Kesim Hesabı'), t('Karkas & kâr'), Ic.slaughter, C.rust, C.rustBg, () => _go(context, const SlaughterScreen()), key: TourKeys.slaughter),
                      _Tile(t('Yıllık Yem Planı'), t('12 ay, bütçe'), Ic.calendar, C.olive, C.oliveBg, () => _go(context, const FeedPlanScreen()), premium: PremiumFeature.feedPlan),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ProfitCard(key: TourKeys.profit),
                  const SizedBox(height: 12),
                  const _TodayTasks(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (voiceEntryAvailable) ...[
            VoiceFab(key: TourKeys.voice),
            const SizedBox(height: 12),
          ],
          FloatingActionButton.extended(
            key: TourKeys.quick,
            heroTag: 'hizli-kayit',
            onPressed: () => showQuickEntry(context),
            icon: const Icon(Icons.add),
            label: Text(t('Hızlı kayıt'), style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      bottomNavigationBar: const BannerAdSlot(),
    ),
      if (showTour) TourOverlay(onDone: () => s.setSetting('tour_done', '1')),
    ]);
  }
}

double _todayMilk(AppStore s) {
  final d = toIso(today());
  return s.milk.where((m) => m.date == d).fold(0.0, (t, m) => t + m.liters);
}

class _Header extends StatelessWidget {
  final VoidCallback onSettings;
  const _Header({required this.onSettings});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final name = s.farmerName;
    return Container(
      color: C.green,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
            child: Row(
              children: [
                const AppLogo(size: 46, mark: true),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('Çiftlik Pusulam'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.cream)),
                      Text(name.isEmpty ? t('Hoş geldiniz') : tf('Merhaba, {name}', {'name': name}), style: const TextStyle(fontSize: 13.5, color: C.mint)),
                    ],
                  ),
                ),
                IconButton(
                  key: TourKeys.settings,
                  tooltip: t('Ayarlar'),
                  onPressed: onSettings,
                  style: IconButton.styleFrom(backgroundColor: C.green2, minimumSize: const Size(48, 48)),
                  icon: const AppIcon(Ic.settings, size: 22, color: C.cream),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 110,
            child: Stack(
              children: [
                Positioned.fill(child: SvgPicture.string(farmLandscapeSvg, fit: BoxFit.cover, alignment: Alignment.bottomCenter)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HerdSummary extends StatelessWidget {
  final List<String> species;
  const _HerdSummary({required this.species});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.border),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: species.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(6),
              child: Text(t('Henüz hayvan yok. "Hayvanlarım"dan ilk hayvanınızı ekleyin.'),
                  textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600)),
            )
          : Row(
              children: [
                for (var i = 0; i < species.length; i++)
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: i == 0 ? null : const Border(left: BorderSide(color: C.line)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcon(Ic.forSpecies(species[i]), size: 30, color: C.green),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${s.countBySpecies(species[i])}',
                                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.1)),
                              Text(Species.label(species[i]),
                                  style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Tile {
  final String title;
  final String sub;
  final String icon;
  final Color fg;
  final Color bg;
  final VoidCallback onTap;
  final Key? key;
  final String? premium; // Premium özellik ise kilit etiketi gösterilir
  _Tile(this.title, this.sub, this.icon, this.fg, this.bg, this.onTap, {this.key, this.premium});
}

class _MenuGrid extends StatelessWidget {
  final List<_Tile> tiles;
  const _MenuGrid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      rows.add(Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _tile(tiles[i])),
              const SizedBox(width: 12),
              Expanded(child: i + 1 < tiles.length ? _tile(tiles[i + 1]) : const SizedBox()),
            ],
          ),
        ),
      ));
    }
    return Column(children: rows);
  }

  Widget _tile(_Tile t) {
    return AppCard(
      key: t.key,
      onTap: t.onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconTile(t.icon, fg: t.fg, bg: t.bg, box: 48, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(t.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(t.sub, style: const TextStyle(fontSize: 12, color: C.muted)),
                if (t.premium != null) ...[const SizedBox(height: 4), PremiumLock(t.premium!)],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfitCard extends StatelessWidget {
  const _ProfitCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    var realized = 0.0;
    var exits = 0;
    for (final a in s.archivedAnimals) {
      final revenue = a.status == AnimalStatus.kesildi
          ? (a.carcassKg ?? 0.0) * (a.carcassPrice ?? 0.0)
          : a.status == AnimalStatus.satildi
              ? (a.salePrice ?? 0.0)
              : 0.0;
      final cost = s.totalCostOf(a) + (a.status == AnimalStatus.kesildi ? (a.slaughterFee ?? 0.0) : 0.0);
      realized += revenue - cost;
      exits++;
    }
    final month = s.profitFor(today().subtract(const Duration(days: 29)), today());
    return Material(
      color: C.green,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfitScreen())),
        child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const IconTile(Ic.coins, fg: C.gold, bg: C.green2, box: 46, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(t('Son 30 gün kâr / zarar'), style: const TextStyle(fontSize: 12.5, color: C.mint, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  const PremiumLock(PremiumFeature.profit),
                ]),
                Text(fmtSignedMoney(month.net),
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: C.cream)),
                Text(tf('Çıkan {n} hayvanın net sonucu: {x}', {'n': exits, 'x': fmtSignedMoney(realized)}),
                    style: const TextStyle(fontSize: 11.5, color: C.mint)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(t('Günlük yem'), style: const TextStyle(fontSize: 12, color: C.mint)),
              Text(fmtMoney(s.dailyFeedCost), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.cream)),
              const SizedBox(height: 4),
              const Icon(Icons.chevron_right, color: C.mint),
            ],
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _TodayTasks extends StatefulWidget {
  const _TodayTasks();

  @override
  State<_TodayTasks> createState() => _TodayTasksState();
}

class _TodayTasksState extends State<_TodayTasks> {
  bool _adding = false;
  String _when = 'Sabah';
  String _customTime = '';
  bool _repeat = false;
  final _title = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  String _timeFor(AppStore s) => switch (_when) {
        'Saat' => _customTime,
        'Bugün' => '',
        _ => s.slotTime(_when),
      };

  Future<void> _pickTime() async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: _customTime.isEmpty
          ? now
          : TimeOfDay(hour: int.parse(_customTime.split(':')[0]), minute: int.parse(_customTime.split(':')[1])),
      helpText: t('Hatırlatma saati'),
      builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked != null) {
      setState(() {
        _when = 'Saat';
        _customTime = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _add() async {
    final s = StoreScope.read(context);
    final title = _title.text.trim();
    if (title.isEmpty) return;
    if (_when == 'Saat' && _customTime.isEmpty) {
      await _pickTime();
      if (_customTime.isEmpty) return;
    }
    final time = _timeFor(s);
    if (time.isNotEmpty && s.notificationsOn) await Notifier.requestPermission();
    await s.addTask(title, _when, time: time, repeat: _repeat);
    _title.clear();
    if (mounted) {
      setState(() {
        _adding = false;
        _repeat = false;
      });
      if (time.isNotEmpty && s.notificationsOn) showSnack(context, tf("{time}'da hatırlatılacak", {'time': time}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final list = s.todayTasks;
    final done = list.where(s.taskDoneToday).length;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIcon(Ic.tasks, size: 22, color: C.green, stroke: 2),
              const SizedBox(width: 8),
              Expanded(child: Text(t('Bugünün İşleri'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              Text(tf('{d} / {n} tamam', {'d': done, 'n': list.length}), style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
              const SizedBox(width: 6),
              RoundIconButton(
                icon: _adding ? Icons.close : Icons.add,
                tooltip: _adding ? t('Vazgeç') : t('Yeni iş ekle'),
                primary: !_adding,
                size: 44,
                onTap: () => setState(() => _adding = !_adding),
              ),
            ],
          ),
          if (_adding) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _title,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(hintText: t('Örn. Ahırı temizle')),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final slot in ['Sabah', 'Öğle', 'Akşam'])
                  ChoiceChip(
                    label: Text('${t(slot)} ${s.slotTime(slot)}'),
                    selected: _when == slot,
                    showCheckmark: false,
                    selectedColor: C.green,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: C.border),
                    labelStyle: TextStyle(fontWeight: FontWeight.w700, color: _when == slot ? C.cream : C.ink2),
                    onSelected: (_) => setState(() => _when = slot),
                  ),
                ChoiceChip(
                  avatar: Icon(Icons.schedule, size: 18, color: _when == 'Saat' ? C.cream : C.ink2),
                  label: Text(_customTime.isEmpty ? t('Saat seç') : _customTime),
                  selected: _when == 'Saat',
                  showCheckmark: false,
                  selectedColor: C.green,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: C.border),
                  labelStyle: TextStyle(fontWeight: FontWeight.w700, color: _when == 'Saat' ? C.cream : C.ink2),
                  onSelected: (_) => _pickTime(),
                ),
                ChoiceChip(
                  label: Text(t('Saatsiz')),
                  selected: _when == 'Bugün',
                  showCheckmark: false,
                  selectedColor: C.green,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: C.border),
                  labelStyle: TextStyle(fontWeight: FontWeight.w700, color: _when == 'Bugün' ? C.cream : C.ink2),
                  onSelected: (_) => setState(() => _when = 'Bugün'),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _repeat,
              onChanged: (v) => setState(() => _repeat = v),
              title: Text(t('Her gün tekrarla'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            FilledButton(onPressed: _add, child: Text(t('İşi Ekle'))),
            if (!s.notificationsOn)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(t("Bildirimler kapalı. Ayarlar'dan açabilirsiniz."), style: const TextStyle(fontSize: 12, color: C.muted)),
              ),
            const SizedBox(height: 4),
          ],
          const SizedBox(height: 4),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(t('Bugün için iş yok. + ile ekleyin.'), textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
            ),
          for (final task in list) _taskRow(s, task),
        ],
      ),
    );
  }

  Widget _taskRow(AppStore s, TaskItem task) {
    final isDone = s.taskDoneToday(task);
    final sub = [
      if (task.time.isNotEmpty) task.time,
      if (task.whenLabel != 'Saat' && task.whenLabel != 'Bugün') t(task.whenLabel),
      if (task.repeat) t('Her gün'),
    ].join(' · ');
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => s.toggleTask(task),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isDone ? C.green : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isDone ? C.green : const Color(0xFFB9B09C), width: 2),
                    ),
                    child: isDone ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(task.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDone ? const Color(0xFF8A8473) : C.ink,
                              decoration: isDone ? TextDecoration.lineThrough : null,
                            )),
                        if (sub.isNotEmpty)
                          Row(
                            children: [
                              if (task.time.isNotEmpty && s.notificationsOn) ...[
                                const AppIcon(Ic.bell, size: 13, color: C.muted, stroke: 2),
                                const SizedBox(width: 4),
                              ],
                              Text(sub, style: const TextStyle(fontSize: 12, color: C.muted)),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: t('İşi sil'),
          onPressed: () async {
            final ok = !task.repeat || await confirm(context, title: t('İşi sil'), message: tf('"{title}" her gün tekrarlanıyor. Tamamen silinsin mi?', {'title': task.title}), ok: t('Sil'), danger: true);
            if (ok) await s.deleteTask(task);
          },
          icon: const AppIcon(Ic.trash, size: 20, color: Color(0xFF8A8473)),
        ),
      ],
    );
  }
}

String _reproSub(AppStore s) {
  final n = s.breedingFemales.where((a) => s.reproInfo(a).state == ReproState.pregnant).length;
  return tf('{n} gebe', {'n': n});
}


class _BackupReminder extends StatelessWidget {
  final AppStore store;
  const _BackupReminder({required this.store});

  @override
  Widget build(BuildContext context) {
    final last = DateTime.tryParse(store.settings['lastBackup'] ?? '');
    return AppCard(
      borderColor: C.amber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(Icons.cloud_upload_outlined, color: C.amber),
            const SizedBox(width: 8),
            Expanded(child: Text(t('Yedek alma zamanı'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 4),
          Text(
            last == null
                ? t('Kayıtlarınız sadece bu telefonda. Telefon kaybolur ya da bozulursa hepsi gider. Bir yedek alıp Drive\'a veya e-postanıza kaydedin.')
                : tf('Son yedek {n} gün önce alındı. Yeni bir yedek alıp Drive\'a veya e-postanıza kaydedin.', {'n': DateTime.now().difference(last).inDays}),
            style: const TextStyle(fontSize: 13, color: C.ink2),
          ),
          const SizedBox(height: 8),
          Row(children: [
            TextButton(onPressed: store.snoozeBackupReminder, child: Text(t('Sonra'))),
            const Spacer(),
            FilledButton.icon(
              onPressed: () async {
                final r = await Backup.export(store);
                if (context.mounted) showSnack(context, tf(r.message, r.args));
              },
              icon: const Icon(Icons.save_alt),
              label: Text(t('Şimdi yedekle')),
            ),
          ]),
        ],
      ),
    );
  }
}
