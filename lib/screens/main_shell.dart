// Ana iskelet: altta sosyal medya uygulamalarındaki gibi gezinme çubuğu (reklam bandının yeri).
// Sekmeler: Ana sayfa · Hayvanlar · [+ Kayıt] · Asistan (Türkçe) / Yem · Ayarlar
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../logic/i18n.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/tour.dart';
import 'animals_screen.dart';
import 'assistant_screen.dart';
import 'feed_screen.dart';
import 'home_screen.dart';
import 'quick_entry.dart';
import 'settings_screen.dart';
import 'voice_entry.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  /// Alt sekmeyi değiştirir (0 ana sayfa, 1 hayvanlar, 2 asistan/yem, 3 ayarlar). İskelet yoksa false.
  static bool goTab(BuildContext context, int tab) {
    final st = context.findAncestorStateOfType<MainShellState>();
    if (st == null) return false;
    st.select(tab);
    return true;
  }

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  int _tab = 0;

  void select(int tab) {
    if (tab != _tab) setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final showTour = s.settings['tour_done'] != '1';
    if (showTour && _tab != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => select(0));
    }
    final assistant = voiceEntryAvailable;
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(0);
      },
      child: Stack(
        children: [
          Scaffold(
            body: IndexedStack(
              index: _tab,
              children: [
                const HomeScreen(),
                const AnimalsScreen(),
                assistant ? const AssistantScreen() : const FeedScreen(),
                const SettingsScreen(),
              ],
            ),
            bottomNavigationBar: _NavBar(
              tab: _tab,
              assistant: assistant,
              onSelect: select,
              onAdd: () => showQuickEntry(context),
            ),
          ),
          if (showTour) TourOverlay(onDone: () => s.setSetting('tour_done', '1')),
        ],
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int tab;
  final bool assistant;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  const _NavBar({required this.tab, required this.assistant, required this.onSelect, required this.onAdd});

  Widget _item(int i, Widget Function(Color) icon, String label, {Key? key}) {
    final on = tab == i;
    final color = on ? C.green : C.muted;
    return Expanded(
      child: InkResponse(
        key: key,
        onTap: () => onSelect(i),
        radius: 34,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(scale: on ? 1.1 : 1, duration: const Duration(milliseconds: 150), child: icon(color)),
            const SizedBox(height: 3),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, fontWeight: on ? FontWeight.w800 : FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: C.border)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _item(0, (c) => Icon(tab == 0 ? Icons.home_rounded : Icons.home_outlined, color: c, size: 27), t('Ana sayfa')),
              _item(1, (c) => AppIcon(Ic.cow, size: 26, color: c), t('Hayvanlar')),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: t('Hızlı kayıt'),
                    child: GestureDetector(
                      key: TourKeys.quick,
                      onTap: onAdd,
                      child: Container(
                        width: 54,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [C.green2, C.green], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: C.green.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 3))],
                        ),
                        child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
                      ),
                    ),
                  ),
                ),
              ),
              assistant
                  ? _item(2, (c) => Icon(tab == 2 ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded, color: c, size: 25), t('Asistan'))
                  : _item(2, (c) => AppIcon(Ic.sack, size: 26, color: c), t('Yem')),
              _item(3, (c) => Icon(tab == 3 ? Icons.settings_rounded : Icons.settings_outlined, color: c, size: 26), t('Ayarlar'),
                  key: TourKeys.settings),
            ],
          ),
        ),
      ),
    );
  }
}
