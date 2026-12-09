// İlk açılış rehberi: ana ekrandaki bölümleri sırayla vurgulayıp kısa açıklama gösterir.
// Ekrana dokununca sonraki adıma geçer; "Geç" ile kapanır. Ayarlar'dan tekrar açılabilir.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/i18n.dart';
import '../logic/region.dart';
import 'theme.dart';

class TourKeys {
  static final animals = GlobalKey(debugLabel: 'tour-animals');
  static final weight = GlobalKey(debugLabel: 'tour-weight');
  static final feed = GlobalKey(debugLabel: 'tour-feed');
  static final slaughter = GlobalKey(debugLabel: 'tour-slaughter');
  static final profit = GlobalKey(debugLabel: 'tour-profit');
  static final quick = GlobalKey(debugLabel: 'tour-quick');
  static final settings = GlobalKey(debugLabel: 'tour-settings');
  static final voice = GlobalKey(debugLabel: 'tour-voice');
}

class _Step {
  final GlobalKey? target;
  final IconData icon;
  final String title;
  final String text;
  const _Step(this.target, this.icon, this.title, this.text);
}

List<_Step> _steps() => [
      _Step(null, Icons.explore_outlined, t('Hoş geldiniz'),
          t('Çiftlik Pusulam, hangi hayvanın kâr ettiğini ve ne zaman satmanız gerektiğini gösterir. Bir dakikada nasıl çalıştığına bakalım.')),
      _Step(TourKeys.animals, Icons.pets_outlined, t('1. Hayvanlarınızı ekleyin'),
          t('Küpe numarası, ırk ve alış fiyatıyla hayvanlarınızı ekleyin. Excel listeniz varsa toplu olarak içe aktarabilirsiniz.')),
      _Step(TourKeys.weight, Icons.monitor_weight_outlined, t('2. Tartıları girin'),
          t('Uygulama günlük kilo artışını hesaplar ve ırkına göre değerlendirir. Geride kalan hayvanı erkenden görürsünüz.')),
      _Step(TourKeys.feed, Icons.grass_outlined, t('3. Rasyonu ve yem fiyatlarını yazın'),
          t('Ahırın günlük rasyonunu bir kez girin, her gün "yemleme yapıldı" deyin. Yem masrafı hayvan başına kendiliğinden hesaplanır.')),
      _Step(TourKeys.slaughter, Icons.sell_outlined, t('4. Ne zaman satmalı?'),
          t('Kesime hazır hayvanları, tahmini net kârı ve zarar etmemek için en düşük karkas fiyatını (başa baş) burada görürsünüz.')),
      _Step(TourKeys.profit, Icons.trending_up, t('5. Kâr ve zarar'),
          t('Çiftliğin ay ay ne kazandırdığını buradan takip edin. Ayrıntı için karta dokunun.')),
      _Step(TourKeys.quick, Icons.add_circle_outline, t('6. Hızlı kayıt'),
          t('Tartı, yemleme, süt ve aşı kayıtlarını ahırdayken tek dokunuşla girin.')),
      if (Region.current.lang == 'tr')
        _Step(TourKeys.voice, Icons.mic_none, t('7. Sesle kayıt'),
            t('Eliniz doluysa mikrofona dokunup söyleyin: "1234 numara 480 kilo geldi". Uygulama yazar, siz onaylarsınız.')),
      _Step(TourKeys.settings, Icons.settings_outlined, Region.current.lang == 'tr' ? t('8. Ayarlar') : t('7. Ayarlar'),
          t('Ortak hesap (ailece kullanım), yedekleme ve fiyat ayarları burada. Bu rehberi de buradan tekrar açabilirsiniz.')),
    ];

class TourOverlay extends StatefulWidget {
  final VoidCallback onDone;
  const TourOverlay({super.key, required this.onDone});

  @override
  State<TourOverlay> createState() => _TourOverlayState();
}

/// Elle çizilmiş görünümlü ok biçimleri: 120×110'luk kutuda, uç (100,16)'da.
/// Her adımda farklısı kullanılır: halka sayısı, büyüklüğü, uzunluğu ve eğimi değişir.
class _ArrowKind {
  final List<List<double>> segs; // ilk eleman başlangıç [x,y]; sonrakiler kübik [c1x,c1y,c2x,c2y,x,y]
  final double width, rot, secs;
  const _ArrowKind(this.segs, this.width, this.rot, this.secs);
}

const _arrowKinds = [
  _ArrowKind([[12, 104], [22, 84, 48, 92, 60, 80], [74, 66, 58, 46, 44, 54], [30, 62, 42, 82, 60, 76], [80, 69, 90, 44, 100, 16]], 4.5, 0, 1.3),
  _ArrowKind([[2, 100], [24, 106, 40, 78, 58, 82], [76, 86, 82, 60, 90, 40], [94, 30, 97, 22, 100, 16]], 5, -0.06, 1.1),
  _ArrowKind([[0, 104], [14, 92, 30, 98, 34, 86], [38, 72, 20, 72, 24, 84], [28, 96, 56, 92, 60, 78], [64, 62, 46, 62, 50, 74], [54, 88, 92, 66, 100, 16]], 4, 0.09, 1.6),
  _ArrowKind([[8, 106], [30, 104, 54, 96, 62, 78], [70, 58, 54, 50, 50, 62], [46, 76, 70, 80, 84, 60], [92, 48, 97, 30, 100, 16]], 5, -0.05, 1.3),
  _ArrowKind([[-10, 96], [10, 104, 14, 84, 3, 85], [-7, 86, 0, 105, 22, 100], [60, 92, 88, 66, 100, 16]], 4.5, 0.14, 1.4),
  _ArrowKind([[30, 100], [62, 104, 68, 72, 50, 70], [34, 68, 36, 92, 56, 88], [78, 84, 88, 50, 100, 16]], 5, -0.16, 1.2),
  _ArrowKind([[8, 104], [40, 100, 70, 92, 76, 64], [80, 44, 58, 40, 60, 55], [62, 70, 86, 62, 100, 16]], 4.5, 0.07, 1.4),
  _ArrowKind([[18, 106], [6, 80, 40, 70, 30, 58], [22, 48, 10, 60, 22, 66], [46, 78, 84, 60, 100, 16]], 5, -0.07, 1.3),
];

const _gold = Color(0xFFF2C94C);

class _TourOverlayState extends State<TourOverlay> with TickerProviderStateMixin {
  late final List<_Step> _all = _steps();
  int _i = 0;
  Rect? _hole;
  late final AnimationController _draw = AnimationController(vsync: this);
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  @override
  void dispose() {
    _draw.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    final key = _all[_i].target;
    final ctx = key?.currentContext;
    if (ctx == null) {
      setState(() => _hole = null);
      return;
    }
    await Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 250), alignment: 0.4);
    if (!mounted) return;
    final box = ctx.findRenderObject() as RenderBox?;
    final me = context.findRenderObject() as RenderBox?;
    if (box == null || me == null || !box.attached) {
      setState(() => _hole = null);
      return;
    }
    final topLeft = box.localToGlobal(Offset.zero, ancestor: me);
    setState(() => _hole = (topLeft & box.size).inflate(6));
    // Ok her adımda bir kez çizilir
    final kind = _arrowKinds[_i % _arrowKinds.length];
    _draw.duration = Duration(milliseconds: (kind.secs * 1000).round() + 250);
    _draw.forward(from: 0);
  }

  void _next() {
    if (_i >= _all.length - 1) {
      widget.onDone();
      return;
    }
    setState(() {
      _i++;
      _hole = null;
    });
    _draw.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  @override
  Widget build(BuildContext context) {
    final step = _all[_i];
    final size = MediaQuery.of(context).size;
    final hole = _hole;
    final welcome = step.target == null;
    final below = hole == null || hole.center.dy < size.height * 0.5;
    const textH = 230.0;
    double? top, bottom;
    if (hole == null) {
      top = size.height * 0.32;
    } else if (below) {
      top = (hole.bottom + 112).clamp(16.0, size.height - textH);
    } else {
      bottom = (size.height - hole.top + 112).clamp(16.0, size.height - textH);
    }
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${_i + 1} / ${_all.length}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _gold, letterSpacing: .5)),
        const SizedBox(height: 4),
        Text(step.title, style: const TextStyle(fontSize: 26, height: 1.15, fontWeight: FontWeight.w900, color: Colors.white)),
        const SizedBox(height: 8),
        Text(step.text, style: const TextStyle(fontSize: 16.5, height: 1.45, color: Color(0xEBFFFFFF))),
        const SizedBox(height: 14),
        Row(children: [
          TextButton(
            onPressed: widget.onDone,
            style: TextButton.styleFrom(foregroundColor: const Color(0xCCFFFFFF)),
            child: Text(t('Geç'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var k = 0; k < _all.length; k++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: k == _i ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(color: k == _i ? Colors.white : const Color(0x59FFFFFF), borderRadius: BorderRadius.circular(4)),
                ),
            ]),
          ),
          FilledButton(
            onPressed: _next,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: C.green,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(_i == _all.length - 1 ? t('Bitir') : t('İleri'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          ),
        ]),
      ],
    );
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_draw, _pulse]),
                builder: (_, __) => CustomPaint(
                  painter: _TourPainter(
                    hole: welcome ? null : hole,
                    below: below,
                    kind: _arrowKinds[_i % _arrowKinds.length],
                    progress: _draw.value,
                    pulse: _pulse.value,
                    screenW: size.width,
                  ),
                ),
              ),
            ),
            Positioned(left: 24, right: 24, top: top, bottom: bottom, child: text),
          ],
        ),
      ),
    );
  }
}

class _TourPainter extends CustomPainter {
  final Rect? hole;
  final bool below;
  final _ArrowKind kind;
  final double progress, pulse, screenW;
  _TourPainter({required this.hole, required this.below, required this.kind, required this.progress, required this.pulse, required this.screenW});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Path()..addRect(Offset.zero & size);
    final h = hole;
    final rr = h == null ? null : RRect.fromRectAndRadius(h, const Radius.circular(18));
    canvas.drawPath(rr == null ? bg : Path.combine(PathOperation.difference, bg, Path()..addRRect(rr)), Paint()..color = const Color(0xE6060A06));
    if (h == null || rr == null) return;

    // Nabız gibi atan sarı çerçeve
    final grow = 1 + pulse * 0.08;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: h.center, width: h.width * grow, height: h.height * grow), const Radius.circular(18)),
      Paint()
        ..color = _gold.withValues(alpha: 0.9 * (1 - pulse))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Elle çizilmiş ok: kendini bir kez çizer, sonra ucu belirir
    final drawT = (progress * (kind.secs + 0.25) - 0.25).clamp(0.0, kind.secs) / kind.secs;
    if (drawT <= 0) return;
    final path = Path()..moveTo(kind.segs[0][0], kind.segs[0][1]);
    for (final c in kind.segs.skip(1)) {
      path.cubicTo(c[0], c[1], c[2], c[3], c[4], c[5]);
    }
    final tipX = (h.center.dx + 10).clamp(110.0, screenW - 10);
    final tipY = below ? h.bottom + 10 : h.top - 10;
    canvas.save();
    canvas.translate(tipX, tipY);
    canvas.rotate(kind.rot);
    if (!below) canvas.scale(1, -1);
    canvas.translate(-100, -16);
    final paint = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = kind.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * drawT), paint);
    if (drawT >= 1) {
      // Ok başı: çizginin son yönüne göre, iki kanat ±28°
      final last = kind.segs.last;
      final bx = last[2] - 100, by = last[3] - 16;
      final bl = math.sqrt(bx * bx + by * by);
      final ux = bx / bl, uy = by / bl;
      const a = 0.49, l = 16.0;
      final ca = math.cos(a), sa = math.sin(a);
      final head = Path()
        ..moveTo(100 + l * (ux * ca - uy * sa), 16 + l * (ux * sa + uy * ca))
        ..lineTo(100, 16)
        ..lineTo(100 + l * (ux * ca + uy * sa), 16 + l * (-ux * sa + uy * ca));
      canvas.drawPath(head, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TourPainter old) => true;
}
