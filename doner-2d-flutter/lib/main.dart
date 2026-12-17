// Döner Dükkânı 2D - Flutter + Flame örnek oyun.
// Oyun sahnesi (şiş, müşteriler) Flame ile çizilir; butonlar ve skor Flutter ile.
import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() => runApp(const DonerApp());

const kRed = Color(0xFFB3261E);
const kRedDark = Color(0xFF8A1C16);
const kGold = Color(0xFFFFB400);
const kTops = ['Domates', 'Soğan', 'Marul'];
const kDayLength = 60.0;

class DonerApp extends StatelessWidget {
  const DonerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Döner Dükkânı',
      home: GamePage(),
    );
  }
}

/// Bir müşterinin siparişi.
class Order {
  Order(this.base, this.tops);
  final String base; // 'Dürüm' ya da 'Ekmek'
  final Set<String> tops;

  int get price => base == 'Dürüm' ? 120 : 100;

  String get text {
    final t = tops.isEmpty ? 'sade' : tops.join(', ').toLowerCase();
    return '$base\n$t';
  }
}

/// Oyunun tüm durumu. Flame ve Flutter tarafı ikisi de bunu dinler.
class GameState extends ChangeNotifier {
  int day = 1;
  int cash = 0;
  int earnedToday = 0;
  int served = 0;
  int lost = 0;
  double timeLeft = kDayLength;
  bool dayOver = false;
  double doneness = 30; // 0 = çiğ, 45-85 = kıvamında, 85+ = yanık
  final List<String> tray = []; // kesilen porsiyonların kalitesi
  String? base;
  String? meat;
  final Set<String> tops = {};
  String message = 'Şiş kıvamına gelince dokun, et kes.';

  String get donenessLabel =>
      doneness < 45 ? 'Çiğ' : (doneness <= 85 ? 'Kıvamında' : 'Yanıyor!');

  void tick(double dt) {
    if (dayOver) return;
    final before = timeLeft.ceil();
    timeLeft -= dt;
    doneness = min(100, doneness + 7 * dt);
    if (timeLeft <= 0) {
      timeLeft = 0;
      dayOver = true;
      notifyListeners();
    } else if (timeLeft.ceil() != before) {
      notifyListeners();
    }
  }

  void say(String m) {
    message = m;
    notifyListeners();
  }

  void cut() {
    if (dayOver) return;
    if (tray.length >= 3) return say('Tepsi dolu, önce dürüm hazırla.');
    final q = doneness < 45 ? 'çiğ' : (doneness <= 85 ? 'iyi' : 'yanık');
    tray.add(q);
    cash -= 15; // et maliyeti
    doneness = 12;
    say(q == 'iyi' ? 'Güzel kesim!' : 'Et $q kesildi...');
  }

  void setBase(String b) {
    if (base == null) cash -= 10;
    base = b;
    notifyListeners();
  }

  void addMeat() {
    if (tray.isEmpty) return say('Önce şişten et kes.');
    final i = tray.contains('iyi') ? tray.indexOf('iyi') : 0;
    meat = tray.removeAt(i);
    notifyListeners();
  }

  void toggle(String t) {
    tops.contains(t) ? tops.remove(t) : tops.add(t);
    notifyListeners();
  }

  void clearPlate() {
    base = null;
    meat = null;
    tops.clear();
    notifyListeners();
  }

  /// Servis sonucu kazanılan parayı döndürür; hazır değilse null.
  int? serve(Order o, double patienceRatio) {
    if (base == null || meat == null) {
      say('Önce ekmek ve et koy.');
      return null;
    }
    var err = 0;
    if (base != o.base) err++;
    for (final t in kTops) {
      if (tops.contains(t) != o.tops.contains(t)) err++;
    }
    if (meat != 'iyi') err++;
    final pay = err == 0
        ? o.price + (20 * patienceRatio).round()
        : (err == 1 ? (o.price * 0.6).round() : (o.price * 0.3).round());
    cash += pay;
    earnedToday += pay;
    served++;
    message = err == 0 ? 'Eline sağlık! +$pay TL' : 'Sipariş eksik/yanlış... +$pay TL';
    clearPlate();
    return pay;
  }

  void customerLeft() {
    lost++;
    say('Bir müşteri beklemekten sıkılıp gitti!');
  }

  void nextDay() {
    cash -= 200 + day * 30; // kira
    day++;
    timeLeft = kDayLength;
    earnedToday = 0;
    served = 0;
    lost = 0;
    dayOver = false;
    doneness = 30;
    tray.clear();
    clearPlate();
    say('Gün $day başladı!');
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final game = DonerGame();

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => Stack(
            children: [
              Column(
                children: [
                  _hud(s),
                  Expanded(child: GameWidget(game: game)),
                  _plate(s),
                  _controls(s),
                ],
              ),
              if (s.dayOver) _dayOver(s),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hud(GameState s) => Container(
        color: kRed,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const Expanded(
              child: Text('Döner Dükkânı',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            ),
            _chip('Gün ${s.day}'),
            const SizedBox(width: 8),
            _chip('${s.timeLeft.ceil()} sn'),
            const SizedBox(width: 8),
            _chip('${s.cash} TL'),
          ],
        ),
      );

  Widget _chip(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: kRedDark, borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      );

  Widget _plate(GameState s) {
    final parts = <String>[
      if (s.base != null) s.base!,
      if (s.meat != null) 'et (${s.meat})',
      ...s.tops,
    ];
    return Container(
      width: double.infinity,
      color: kRed,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Column(
        children: [
          Text('Tepsi: ${s.tray.isEmpty ? 'boş' : s.tray.join(' · ')}',
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          Text(parts.isEmpty ? 'Tabak boş' : 'Tabak: ${parts.join(' + ')}',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(s.message, style: const TextStyle(color: kGold, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _controls(GameState s) {
    Widget b(String label, VoidCallback onTap, {bool on = false}) => Padding(
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: on ? kGold : Colors.white,
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: onTap,
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        );
    return Container(
      color: kRedDark,
      padding: const EdgeInsets.all(6),
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          b('Dürüm', () => s.setBase('Dürüm'), on: s.base == 'Dürüm'),
          b('Ekmek', () => s.setBase('Ekmek'), on: s.base == 'Ekmek'),
          b('Et koy', s.addMeat, on: s.meat != null),
          for (final t in kTops) b(t, () => s.toggle(t), on: s.tops.contains(t)),
          b('Çöpe at', s.clearPlate),
        ],
      ),
    );
  }

  Widget _dayOver(GameState s) => Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Gün ${s.day} bitti',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text('Servis: ${s.served}   Kaçan: ${s.lost}'),
              Text('Bugünkü satış: ${s.earnedToday} TL'),
              Text('Kira: ${200 + s.day * 30} TL (yarın kasadan düşer)'),
              Text('Kasa: ${s.cash} TL', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
                onPressed: () {
                  s.nextDay();
                  game.resetCustomers();
                },
                child: const Text('Yeni gün', style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      );
}

/// Flame oyun sahnesi: döner şişi ve 3 müşteri yeri.
class DonerGame extends FlameGame {
  final GameState state = GameState();
  final List<CustomerComponent?> slots = [null, null, null];
  final Random rng = Random();
  double spawnIn = 1.5;
  late SpitComponent spit;

  @override
  Color backgroundColor() => const Color(0xFFF7F7F5);

  @override
  Future<void> onLoad() async {
    spit = SpitComponent();
    add(spit);
    _layout();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) _layout();
  }

  void _layout() {
    spit
      ..size = Vector2(90, min(220, size.y * 0.5))
      ..position = Vector2(16, size.y - min(220, size.y * 0.5) - 8);
    for (var i = 0; i < 3; i++) {
      slots[i]?.layout(i, size);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    state.tick(dt);
    if (state.dayOver) return;
    spawnIn -= dt;
    if (spawnIn <= 0) {
      final free = [for (var i = 0; i < 3; i++) if (slots[i] == null) i];
      if (free.isNotEmpty) {
        final i = free[rng.nextInt(free.length)];
        final order = Order(
          rng.nextBool() ? 'Dürüm' : 'Ekmek',
          {for (final t in kTops) if (rng.nextDouble() < 0.5) t},
        );
        final c = CustomerComponent(i, order, 30 - min(12, state.day * 1.5), rng.nextInt(5));
        c.layout(i, size);
        slots[i] = c;
        add(c);
      }
      spawnIn = 4 + rng.nextDouble() * 4 - min(2.5, state.day * 0.3);
    }
  }

  void serve(CustomerComponent c) {
    final pay = state.serve(c.order, c.patience / c.maxPatience);
    if (pay != null) removeCustomer(c);
  }

  void removeCustomer(CustomerComponent c) {
    if (slots[c.slot] == c) slots[c.slot] = null;
    c.removeFromParent();
  }

  void resetCustomers() {
    for (final c in slots.whereType<CustomerComponent>().toList()) {
      removeCustomer(c);
    }
    spawnIn = 1.5;
  }
}

/// Döner şişi. Rengi pişme durumuna göre değişir; dokununca et kesilir.
class SpitComponent extends PositionComponent with TapCallbacks, HasGameReference<DonerGame> {
  final _label = TextPaint(
    style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w700),
  );

  @override
  void render(Canvas canvas) {
    final d = game.state.doneness;
    final color = d < 45
        ? Color.lerp(const Color(0xFFEFD2AD), const Color(0xFFD9A066), d / 45)!
        : d <= 85
            ? Color.lerp(const Color(0xFFD9A066), const Color(0xFFB5651D), (d - 45) / 40)!
            : Color.lerp(const Color(0xFFB5651D), const Color(0xFF3B2312), (d - 85) / 15)!;
    final w = size.x, h = size.y - 22;
    // demir şiş
    canvas.drawRect(Rect.fromLTWH(w / 2 - 2, 0, 4, h), Paint()..color = const Color(0xFF9AA0A6));
    // et konisi
    final path = Path()
      ..moveTo(w * 0.1, h * 0.1)
      ..lineTo(w * 0.9, h * 0.1)
      ..lineTo(w * 0.75, h * 0.9)
      ..lineTo(w * 0.25, h * 0.9)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    final stripe = Paint()
      ..color = Colors.black.withValues(alpha: 0.12)
      ..strokeWidth = 3;
    for (var y = 0.25; y < 0.9; y += 0.15) {
      canvas.drawLine(Offset(w * 0.15, h * y), Offset(w * 0.85, h * y), stripe);
    }
    _label.render(canvas, game.state.donenessLabel, Vector2(w / 2, h + 2), anchor: Anchor.topCenter);
  }

  @override
  void onTapDown(TapDownEvent event) => game.state.cut();
}

/// Müşteri kartı: yüz, sipariş ve sabır çubuğu. Dokununca servis edilir.
class CustomerComponent extends PositionComponent with TapCallbacks, HasGameReference<DonerGame> {
  CustomerComponent(this.slot, this.order, this.maxPatience, this.look) : patience = maxPatience;

  final int slot;
  final Order order;
  final double maxPatience;
  final int look;
  double patience;

  static const _shirts = [
    Color(0xFF2F6FB5),
    Color(0xFF3A8F5C),
    Color(0xFF7A4FA3),
    Color(0xFFD97A1E),
    Color(0xFF4B5563),
  ];
  final _text = TextPaint(
    style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w700),
  );

  void layout(int i, Vector2 screen) {
    final w = (screen.x - 32) / 3;
    size = Vector2(w - 8, min(190, screen.y * 0.45));
    position = Vector2(16 + i * w + 4, 8);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state.dayOver) return;
    patience -= dt;
    if (patience <= 0) {
      game.state.customerLeft();
      game.removeCustomer(this);
    }
  }

  @override
  void render(Canvas canvas) {
    final w = size.x, h = size.y;
    final card = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), const Radius.circular(14));
    canvas.drawRRect(card, Paint()..color = Colors.white);
    canvas.drawRRect(
      card,
      Paint()
        ..color = const Color(0xFFD9D6D0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // gövde ve kafa
    final cx = w / 2;
    canvas.drawCircle(Offset(cx, 62), 22, Paint()..color = _shirts[look]);
    canvas.drawCircle(Offset(cx, 34), 18, Paint()..color = const Color(0xFFE0AC7E));
    canvas.drawCircle(Offset(cx - 6, 32), 2.5, Paint()..color = Colors.black87);
    canvas.drawCircle(Offset(cx + 6, 32), 2.5, Paint()..color = Colors.black87);
    // sipariş
    var y = 90.0;
    for (final line in order.text.split('\n')) {
      _text.render(canvas, line, Vector2(cx, y), anchor: Anchor.topCenter);
      y += 18;
    }
    // sabır çubuğu
    final r = (patience / maxPatience).clamp(0.0, 1.0);
    canvas.drawRect(Rect.fromLTWH(8, h - 14, w - 16, 6), Paint()..color = const Color(0xFFE5E2DC));
    canvas.drawRect(
      Rect.fromLTWH(8, h - 14, (w - 16) * r, 6),
      Paint()..color = r > 0.5 ? const Color(0xFF2E9D4A) : (r > 0.25 ? kGold : kRed),
    );
  }

  @override
  void onTapDown(TapDownEvent event) => game.serve(this);
}
