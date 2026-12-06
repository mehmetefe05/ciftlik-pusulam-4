import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animals_screen.dart';
import 'feed_plan_screen.dart';
import 'feed_screen.dart';
import 'health_screen.dart';
import 'settings_screen.dart';
import 'slaughter_screen.dart';
import 'voice_sheet.dart';
import 'weight_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _go(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final adv = s.advancedMode;
    final alerts = s.alerts;
    final species = Species.all.where((sp) => s.countBySpecies(sp) > 0).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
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
                        onTap: () => _go(context, a.contains('stoğu') ? const FeedScreen() : const HealthScreen()),
                        child: InfoBanner(a, icon: a.contains('stoğu') ? Ic.sack : Ic.syringe),
                      ),
                    ),
                  const SizedBox(height: 4),
                  _MenuGrid(
                    tiles: [
                      _Tile('Hayvanlarım', 'Liste & ekle', Ic.cow, C.green, C.leafBg, () => _go(context, const AnimalsScreen())),
                      _Tile('Kilo Takibi', 'Tartım gir', Ic.scale, C.blue, C.blueBg, () => _go(context, const WeightScreen())),
                      _Tile('Yem & Yemleme', 'Stok, rasyon', Ic.sack, C.brown, C.brownBg, () => _go(context, const FeedScreen())),
                      _Tile('Sağlık & Aşı', '${s.pendingVaccines.length} aşı bekliyor', Ic.syringe, C.red, C.redBg,
                          () => _go(context, const HealthScreen())),
                      if (adv) ...[
                        _Tile('Kesim Hesabı', 'Karkas & kâr', Ic.slaughter, C.rust, C.rustBg, () => _go(context, const SlaughterScreen())),
                        _Tile('Yıllık Yem Planı', '12 ay, bütçe', Ic.calendar, C.olive, C.oliveBg, () => _go(context, const FeedPlanScreen())),
                      ],
                    ],
                  ),
                  if (adv) ...[const SizedBox(height: 12), const _ProfitCard()],
                  const SizedBox(height: 12),
                  const _TodayTasks(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            onPressed: () => showVoiceSheet(context),
            icon: const AppIcon(Ic.mic, size: 22, color: C.cream, stroke: 2),
            label: const Text('Sesle Hızlı Kayıt'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onSettings;
  const _Header({required this.onSettings});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final adv = s.advancedMode;
    final name = s.farmerName;
    return Container(
      color: C.green,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
            child: Row(
              children: [
                const AppIcon(Ic.compass, size: 34, color: C.cream),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Çiftlik Pusulam', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.cream)),
                      Text(name.isEmpty ? 'Hoş geldiniz' : 'Merhaba, $name', style: const TextStyle(fontSize: 13.5, color: C.mint)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Ayarlar',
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
                Positioned(
                  left: 20,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: C.greenDark, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        _ModeButton('Basit', !adv, () => s.setSetting('advanced', '0')),
                        const SizedBox(width: 3),
                        _ModeButton('Gelişmiş', adv, () => s.setSetting('advanced', '1')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  const _ModeButton(this.label, this.on, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? C.cream : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? C.green : C.mint)),
          ),
        ),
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
          ? const Padding(
              padding: EdgeInsets.all(6),
              child: Text('Henüz hayvan yok. "Hayvanlarım"dan ilk hayvanınızı ekleyin.',
                  textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontWeight: FontWeight.w600)),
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
  _Tile(this.title, this.sub, this.icon, this.fg, this.bg, this.onTap);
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfitCard extends StatelessWidget {
  const _ProfitCard();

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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          const IconTile(Ic.coins, fg: C.gold, bg: C.green2, box: 46, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Çıkan $exits hayvanın net sonucu', style: const TextStyle(fontSize: 12.5, color: C.mint, fontWeight: FontWeight.w600)),
                Text(fmtSignedMoney(realized),
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: C.cream)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Günlük yem', style: TextStyle(fontSize: 12, color: C.mint)),
              Text(fmtMoney(s.dailyFeedCost), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.cream)),
            ],
          ),
        ],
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
  String _when = 'Bugün';
  final _title = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final t = _title.text.trim();
    if (t.isEmpty) return;
    await StoreScope.read(context).addTask(t, _when);
    _title.clear();
    setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final list = s.todayTasks;
    final done = list.where((t) => t.done).length;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIcon(Ic.tasks, size: 22, color: C.green, stroke: 2),
              const SizedBox(width: 8),
              const Expanded(child: Text('Bugünün İşleri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              Text('$done / ${list.length} tamam', style: const TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
              const SizedBox(width: 6),
              RoundIconButton(
                icon: _adding ? Icons.close : Icons.add,
                tooltip: _adding ? 'Vazgeç' : 'Yeni iş ekle',
                primary: !_adding,
                size: 44,
                onTap: () => setState(() => _adding = !_adding),
              ),
            ],
          ),
          if (_adding) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _title,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _add(),
                    decoration: const InputDecoration(hintText: 'Örn. Ahırı temizle'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _add, style: FilledButton.styleFrom(minimumSize: const Size(72, 52)), child: const Text('Ekle')),
              ],
            ),
            const SizedBox(height: 8),
            ChoiceRow<String>(
              options: const [('Sabah', 'Sabah'), ('Öğle', 'Öğle'), ('Akşam', 'Akşam'), ('Bugün', 'Bugün')],
              selected: _when,
              height: 40,
              onSelect: (v) => setState(() => _when = v),
            ),
            const SizedBox(height: 4),
          ],
          const SizedBox(height: 4),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('Bugün için iş yok. + ile ekleyin.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
            ),
          for (final t in list)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => s.toggleTask(t),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: t.done ? C.green : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: t.done ? C.green : const Color(0xFFB9B09C), width: 2),
                            ),
                            child: t.done ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.title,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: t.done ? const Color(0xFF8A8473) : C.ink,
                                      decoration: t.done ? TextDecoration.lineThrough : null,
                                    )),
                                Text(t.whenLabel, style: const TextStyle(fontSize: 12, color: C.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'İşi sil',
                  onPressed: () => s.deleteTask(t),
                  icon: const AppIcon(Ic.trash, size: 20, color: Color(0xFF8A8473)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
