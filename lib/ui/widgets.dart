import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/region.dart';
import 'icons.dart';
import 'theme.dart';

/// Tür seçeneklerinde figür göstermek için: ChoiceRow(icons: speciesIcons)
final Map<Object?, String> speciesIcons = {for (final sp in const ['sigir', 'manda', 'koyun', 'keci']) sp: Ic.forSpecies(sp)};

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = C.card,
    this.borderColor = C.border,
    this.borderWidth = 1,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: color,
      elevation: 1,
      shadowColor: const Color(0x1F2B2A26),
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: borderColor, width: borderWidth)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(color: C.gold, borderRadius: BorderRadius.circular(2)),
          ),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final String? icon;
  final Color iconColor;
  final double valueSize;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.valueColor = C.ink,
    this.icon,
    this.iconColor = C.green,
    this.valueSize = 19,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[AppIcon(icon!, size: 22, color: iconColor), const SizedBox(height: 6)],
          Text(label, style: const TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: valueSize, fontWeight: FontWeight.w800, color: valueColor)),
        ],
      ),
    );
  }
}

/// Büyük, dokunması kolay seçim düğmeleri (tek seçim).
class ChoiceRow<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelect;
  final double height;
  final bool wrap;
  final Map<Object?, String>? icons; // seçeneğin yanında gösterilecek simge (ör. tür figürü)

  const ChoiceRow({super.key, required this.options, required this.selected, required this.onSelect, this.height = 48, this.wrap = false, this.icons});

  Widget _chip(T value, String label, {bool expand = true}) {
    final on = value == selected;
    final child = Material(
      color: on ? C.leafBg : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: on ? C.green : C.border, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onSelect(value),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: icons?[value] == null
              ? Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? C.green : C.ink))
              : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                  AppIcon(icons![value]!, size: 20, color: on ? C.green : C.ink2),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? C.green : C.ink)),
                  ),
                ]),
        ),
      ),
    );
    return Semantics(selected: on, button: true, child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (wrap) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final o in options) _chip(o.$1, o.$2, expand: false)],
      );
    }
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _chip(options[i].$1, options[i].$2)),
        ],
      ],
    );
  }
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final bool primary;
  final double size;

  const RoundIconButton({super.key, required this.icon, required this.onTap, required this.tooltip, this.primary = false, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: primary ? C.green : C.sand,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: primary ? C.cream : C.ink, size: 24, semanticLabel: tooltip),
          ),
        ),
      ),
    );
  }
}

enum BannerKind { warn, ok, error, info }

class InfoBanner extends StatelessWidget {
  final String text;
  final BannerKind kind;
  final String? icon;
  final Widget? trailing;

  const InfoBanner(this.text, {super.key, this.kind = BannerKind.warn, this.icon, this.trailing});

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (kind) {
      BannerKind.warn => (C.warnBg, C.warnBorder, C.warnInk),
      BannerKind.ok => (C.leafBg, C.leafBorder, C.green),
      BannerKind.error => (C.redBg, const Color(0xFFE5BDBD), C.red),
      BannerKind.info => (C.blueBg, const Color(0xFFC4DCE6), C.blue),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
      child: Row(
        children: [
          AppIcon(icon ?? Ic.info, size: 22, color: fg),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13.5, color: fg, fontWeight: FontWeight.w600, height: 1.35))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class Bar extends StatelessWidget {
  final double fraction;
  final Color color;
  final double height;
  final Color background;
  const Bar({super.key, required this.fraction, required this.color, this.height = 10, this.background = C.line});

  @override
  Widget build(BuildContext context) {
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: height,
        color: background,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: f, child: Container(color: color)),
      ),
    );
  }
}

/// Yan yana renkli parçalardan oluşan çubuk (oranların toplamı 1'i geçmemeli).
class SegmentBar extends StatelessWidget {
  final List<(double, Color)> segments;
  final double height;
  final Color background;
  const SegmentBar({super.key, required this.segments, this.height = 14, this.background = C.line});

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[];
    var used = 0;
    for (final seg in segments) {
      final flex = (seg.$1.isNaN ? 0.0 : seg.$1.clamp(0.0, 1.0) * 1000).round();
      if (flex <= 0) continue;
      used += flex;
      parts.add(Expanded(flex: flex, child: ColoredBox(color: seg.$2)));
    }
    if (used < 1000) parts.add(Expanded(flex: 1000 - used, child: ColoredBox(color: background)));
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(height: height, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: parts)),
    );
  }
}

/// Etiketli büyük metin kutusu.
class Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool number;
  final bool upper;
  final String? error;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  final TextInputAction action;

  const Field({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.number = false,
    this.upper = false,
    this.error,
    this.onChanged,
    this.suffix,
    this.action = TextInputAction.next,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: action,
          keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          textCapitalization: upper ? TextCapitalization.characters : TextCapitalization.sentences,
          inputFormatters: number ? numberFormatters : null,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          decoration: InputDecoration(hintText: hint, errorText: error, suffixIcon: suffix),
        ),
      ],
    );
  }
}

/// Alttan açılan pencere (klavye açılınca yukarı kayar).
Future<T?> showAppSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  IconButton(
                    tooltip: t('Kapat'),
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close),
                    style: IconButton.styleFrom(backgroundColor: C.sand, minimumSize: const Size(44, 44)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              builder(ctx),
            ],
          ),
        ),
      ),
    ),
  );
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message, style: const TextStyle(fontSize: 15))));
}

Future<bool> confirm(BuildContext context, {required String title, required String message, String? ok, bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message, style: const TextStyle(fontSize: 15)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('Vazgeç'))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: danger ? C.red : C.green, minimumSize: const Size(80, 46)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok ?? t('Evet')),
        ),
      ],
    ),
  );
  return r ?? false;
}

class Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const Pill(this.text, {super.key, this.bg = C.leafBg, this.fg = C.green});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool bold;
  const KeyValueRow(this.label, this.value, {super.key, this.valueColor = C.ink, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: bold ? 15 : 14, color: bold ? C.ink : C.muted, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
          ),
          Text(value, style: TextStyle(fontSize: bold ? 17 : 14.5, fontWeight: FontWeight.w800, color: valueColor)),
        ],
      ),
    );
  }
}

/// Basit sütun grafik (aylık artış gibi).
class SimpleBars extends StatelessWidget {
  final List<(String, double)> bars;
  final String Function(double) valueText;
  final double height;
  const SimpleBars({super.key, required this.bars, required this.valueText, this.height = 130});

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(t('Grafik için en az iki tartım gerekli.'), style: const TextStyle(color: C.muted)),
      );
    }
    final maxV = bars.map((b) => b.$2).fold<double>(0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < bars.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(valueText(bars[i].$2), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Container(
                      height: maxV <= 0 ? 6 : (bars[i].$2.clamp(0, maxV) / maxV * (height - 50)).clamp(6, height - 50).toDouble(),
                      constraints: const BoxConstraints(maxWidth: 44),
                      decoration: BoxDecoration(
                        color: i == bars.length - 1 ? C.green : C.leaf,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(3)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(bars[i].$1, style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kilo gelişim çizgi grafiği.
class LineChart extends StatelessWidget {
  final List<double> values;
  final double? target;
  final double height;

  /// Alt eksende gösterilecek etiketler (ör. tarihler). values ile aynı uzunlukta olmalı.
  final List<String>? labels;

  /// Noktaların üstüne değer yazılsın mı (ör. "485").
  final bool showValues;
  const LineChart({super.key, required this.values, this.target, this.height = 150, this.labels, this.showValues = true});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: values.isEmpty ? '' : '${fmtNum(values.first, decimals: 1)} → ${fmtNum(values.last, decimals: 1)}',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _LinePainter(values, target, labels, showValues)),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  final double? target;
  final List<String>? labels;
  final bool showValues;
  _LinePainter(this.values, this.target, this.labels, this.showValues);

  TextPainter _text(String s, {double size = 10.5, Color color = C.muted, FontWeight weight = FontWeight.w600}) =>
      TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: weight)),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    var lo = values.reduce((a, b) => a < b ? a : b);
    var hi = values.reduce((a, b) => a > b ? a : b);
    if (target != null) hi = hi > target! ? hi : target!;
    final pad = (hi - lo) * 0.12 + 1;
    lo -= pad;
    hi += pad;

    final hasLabels = labels != null && labels!.length == values.length;
    const left = 40.0; // y ekseni yazıları
    const right = 12.0;
    final top = showValues ? 20.0 : 10.0;
    final bottom = hasLabels ? 22.0 : 10.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    double x(int i) => values.length == 1 ? left + w / 2 : left + i * w / (values.length - 1);
    double y(double v) => top + h - (v - lo) / (hi - lo) * h;

    // Yatay kılavuz çizgileri ve y ekseni değerleri
    final grid = Paint()
      ..color = C.border
      ..strokeWidth = 1;
    for (var k = 0; k <= 3; k++) {
      final v = lo + (hi - lo) * k / 3;
      final gy = y(v);
      canvas.drawLine(Offset(left, gy), Offset(size.width - right, gy), grid);
      final tp = _text(fmtNum(v));
      tp.paint(canvas, Offset(left - 6 - tp.width, gy - tp.height / 2));
    }

    if (target != null) {
      final tp = Paint()
        ..color = C.gold
        ..strokeWidth = 1.5;
      final ty = y(target!);
      for (double dx = left; dx < size.width - right; dx += 9) {
        canvas.drawLine(Offset(dx, ty), Offset(dx + 5, ty), tp);
      }
    }

    // Çizginin altı hafif dolgulu
    final area = Path()..moveTo(x(0), top + h);
    for (var i = 0; i < values.length; i++) {
      area.lineTo(x(i), y(values[i]));
    }
    area
      ..lineTo(x(values.length - 1), top + h)
      ..close();
    canvas.drawPath(area, Paint()..color = C.green.withValues(alpha: 0.08));

    final line = Paint()
      ..color = C.green
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(x(0), y(values[0]));
    for (var i = 1; i < values.length; i++) {
      path.lineTo(x(i), y(values[i]));
    }
    canvas.drawPath(path, line);

    final fill = Paint()..color = Colors.white;
    final ring = Paint()
      ..color = C.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    // Çok nokta varsa yazılar üst üste binmesin: aradakileri atla, ilk ve son her zaman yazılır.
    final step = values.length <= 6 ? 1 : (values.length / 6).ceil();
    bool shown(int i) => i == 0 || i == values.length - 1 || (i % step == 0 && values.length - 1 - i >= step);
    for (var i = 0; i < values.length; i++) {
      final o = Offset(x(i), y(values[i]));
      canvas.drawCircle(o, 4.5, fill);
      canvas.drawCircle(o, 4.5, ring);
      if (!shown(i)) continue;
      if (showValues) {
        final tp = _text(fmtNum(values[i], decimals: 1), size: 11, color: C.ink, weight: FontWeight.w800);
        final dx = _clamp(o.dx - tp.width / 2, 0, size.width - tp.width);
        tp.paint(canvas, Offset(dx, o.dy - 8 - tp.height));
      }
      if (hasLabels) {
        final tp = _text(labels![i]);
        final dx = _clamp(o.dx - tp.width / 2, 0, size.width - tp.width);
        tp.paint(canvas, Offset(dx, size.height - tp.height));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      old.values != values || old.target != target || old.labels != labels || old.showValues != showValues;
}

double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

/// Kısa tarih: "12 Kas"
String shortDate(String iso) {
  final d = fromIso(iso);
  return '${d.day} ${monthsShort[d.month - 1]}';
}

/// Reklam alanı. AdMob eklenene kadar yer tutucudur; [kShowAdPlaceholder] false yapılırsa gizlenir.
const bool kShowAdPlaceholder = true;

class AdSlot extends StatelessWidget {
  const AdSlot({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kShowAdPlaceholder) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Container(
        height: 56,
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: C.border),
        ),
        alignment: Alignment.center,
        child: Text(t('Reklam alanı'), style: const TextStyle(fontSize: 12.5, color: C.muted, fontWeight: FontWeight.w600)),
      ),
    );
  }
}


// ======================================================================= Sayı ve tarih girişi
/// Yazarken binlik ayraç koyar: 100000 -> 100.000 (Türkiye) / 100,000 (İngiltere).
/// Ondalık için bölgenin ayracı kullanılır; klavyedeki diğer ayraç da ondalık sayılır.
class GroupedNumberFormatter extends TextInputFormatter {
  final int maxDecimals;
  const GroupedNumberFormatter({this.maxDecimals = 2});

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final r = Region.current;
    var text = newValue.text;
    if (text.isEmpty) return newValue;
    final other = r.decSep == ',' ? '.' : ',';
    // Kullanıcı tam şimdi diğer ayracı yazdıysa ve henüz ondalık yoksa: ondalık say.
    final cursor = newValue.selection.baseOffset.clamp(0, text.length);
    if (text.length == oldValue.text.length + 1 && cursor > 0 && text[cursor - 1] == other && !oldValue.text.contains(r.decSep) && maxDecimals > 0) {
      text = text.substring(0, cursor - 1) + r.decSep + text.substring(cursor);
    }
    // Rakamları ve tek ondalık ayracını tut.
    final intBuf = StringBuffer();
    final decBuf = StringBuffer();
    var seenDec = false;
    var digitsBeforeCursor = 0;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      final isDigit = ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
      if (isDigit) {
        if (seenDec) {
          if (decBuf.length < maxDecimals) decBuf.write(ch);
        } else {
          intBuf.write(ch);
        }
        if (i < cursor) digitsBeforeCursor++;
      } else if (ch == r.decSep && !seenDec && maxDecimals > 0) {
        seenDec = true;
        if (i < cursor) digitsBeforeCursor++; // ayracı da say
      }
    }
    var intPart = intBuf.toString().replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (intPart.isEmpty && seenDec) intPart = '0';
    final grouped = groupDigits(intPart, r.groupSep);
    final result = seenDec ? '$grouped${r.decSep}${decBuf.toString()}' : grouped;

    // İmleci aynı sayıda rakamın arkasına koy.
    var pos = 0;
    var count = 0;
    while (pos < result.length && count < digitsBeforeCursor) {
      final ch = result[pos];
      if ((ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) || ch == r.decSep) count++;
      pos++;
    }
    return TextEditingValue(text: result, selection: TextSelection.collapsed(offset: pos));
  }
}

const List<TextInputFormatter> numberFormatters = [GroupedNumberFormatter()];
const List<TextInputFormatter> integerFormatters = [GroupedNumberFormatter(maxDecimals: 0)];

/// Gün.ay.yıl yazarken ayracı kendisi ekler: 07122026 -> 07.12.2026
class DateMaskFormatter extends TextInputFormatter {
  const DateMaskFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final sep = Region.current.dateSep;
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final d = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buf = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 2 || i == 4) buf.write(sep);
      buf.write(d[i]);
    }
    // Silerken ayraçta takılmasın: kullanıcı ayracı sildiyse rakamı da sil
    final text = buf.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Tarih alanı: hem klavyeyle yazılır (07.12.2026) hem takvim simgesinden seçilir.
class DateField extends StatefulWidget {
  final String? label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool allowEmpty;

  const DateField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.allowEmpty = false,
  });

  @override
  State<DateField> createState() => _DateFieldState();
}

class _DateFieldState extends State<DateField> {
  late final TextEditingController _c;
  String? _error;

  DateTime get _first => widget.firstDate ?? DateTime(1990);
  DateTime get _last => widget.lastDate ?? DateTime(2100);

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.value == null ? '' : fmtDate(widget.value!));
  }

  @override
  void didUpdateWidget(covariant DateField old) {
    super.didUpdateWidget(old);
    final current = parseDate(_c.text);
    if (widget.value != null && (current == null || current != widget.value)) {
      final want = fmtDate(widget.value!);
      if (_c.text != want && _error == null) _c.text = want;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _onText(String text) {
    if (text.isEmpty) {
      setState(() => _error = widget.allowEmpty ? null : t('Geçersiz tarih'));
      if (widget.allowEmpty) widget.onChanged(null);
      return;
    }
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) {
      setState(() => _error = null); // yazmaya devam ediyor
      return;
    }
    final d = parseDate(text);
    if (d == null) {
      setState(() => _error = t('Geçersiz tarih'));
    } else if (d.isBefore(_first) || d.isAfter(_last)) {
      setState(() => _error = t('Tarih aralık dışında'));
    } else {
      setState(() => _error = null);
      widget.onChanged(d);
    }
  }

  Future<void> _pick() async {
    final init = parseDate(_c.text) ?? widget.value ?? today();
    final safeInit = init.isBefore(_first) ? _first : (init.isAfter(_last) ? _last : init);
    final d = await showDatePicker(context: context, initialDate: safeInit, firstDate: _first, lastDate: _last);
    if (d != null) {
      _c.text = fmtDate(d);
      setState(() => _error = null);
      widget.onChanged(d);
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: _c,
      onChanged: _onText,
      keyboardType: TextInputType.datetime,
      inputFormatters: const [DateMaskFormatter()],
      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        hintText: t('GG.AA.YYYY'),
        errorText: _error,
        suffixIcon: IconButton(
          tooltip: t('Takvimden seç'),
          onPressed: _pick,
          icon: const AppIcon(Ic.calendar, size: 22, color: C.green),
        ),
      ),
    );
    if (widget.label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        field,
      ],
    );
  }
}
