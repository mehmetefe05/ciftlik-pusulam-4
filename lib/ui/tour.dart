// İlk açılış rehberi: ana ekrandaki bölümleri sırayla vurgulayıp kısa açıklama gösterir.
// Ekrana dokununca sonraki adıma geçer; "Geç" ile kapanır. Ayarlar'dan tekrar açılabilir.
import 'package:flutter/material.dart';

import '../logic/i18n.dart';
import 'theme.dart';

class TourKeys {
  static final animals = GlobalKey(debugLabel: 'tour-animals');
  static final weight = GlobalKey(debugLabel: 'tour-weight');
  static final feed = GlobalKey(debugLabel: 'tour-feed');
  static final slaughter = GlobalKey(debugLabel: 'tour-slaughter');
  static final profit = GlobalKey(debugLabel: 'tour-profit');
  static final quick = GlobalKey(debugLabel: 'tour-quick');
  static final settings = GlobalKey(debugLabel: 'tour-settings');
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
      _Step(TourKeys.settings, Icons.settings_outlined, t('7. Ayarlar'),
          t('Ortak hesap (ailece kullanım), yedekleme ve fiyat ayarları burada. Bu rehberi de buradan tekrar açabilirsiniz.')),
    ];

class TourOverlay extends StatefulWidget {
  final VoidCallback onDone;
  const TourOverlay({super.key, required this.onDone});

  @override
  State<TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends State<TourOverlay> {
  late final List<_Step> _all = _steps();
  int _i = 0;
  Rect? _hole;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  @override
  Widget build(BuildContext context) {
    final step = _all[_i];
    final size = MediaQuery.of(context).size;
    final hole = _hole;
    final below = hole == null || hole.center.dy < size.height * 0.5;
    final card = Material(
      color: Colors.white,
      elevation: 6,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(step.icon, color: C.green, size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text(step.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: C.green))),
            ]),
            const SizedBox(height: 8),
            Text(step.text, style: const TextStyle(fontSize: 15, height: 1.4, color: C.ink)),
            const SizedBox(height: 6),
            Row(children: [
              TextButton(onPressed: widget.onDone, child: Text(t('Geç'))),
              const Spacer(),
              Text('${_i + 1} / ${_all.length}', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              FilledButton(onPressed: _next, child: Text(_i == _all.length - 1 ? t('Bitir') : t('İleri'))),
            ]),
          ],
        ),
      ),
    );
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _HolePainter(hole))),
            Positioned(
              left: 16,
              right: 16,
              top: below ? (hole == null ? size.height * 0.3 : (hole.bottom + 14).clamp(0.0, size.height - 260)) : null,
              bottom: below ? null : (size.height - hole!.top + 14).clamp(0.0, size.height - 260),
              child: card,
            ),
          ],
        ),
      ),
    );
  }
}

class _HolePainter extends CustomPainter {
  final Rect? hole;
  _HolePainter(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Path()..addRect(Offset.zero & size);
    final p = hole == null ? bg : Path.combine(PathOperation.difference, bg, Path()..addRRect(RRect.fromRectAndRadius(hole!, const Radius.circular(16))));
    canvas.drawPath(p, Paint()..color = const Color(0xB3000000));
    if (hole != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(hole!, const Radius.circular(16)),
        Paint()
          ..color = const Color(0xFFE8C98B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(_HolePainter old) => old.hole != hole;
}
