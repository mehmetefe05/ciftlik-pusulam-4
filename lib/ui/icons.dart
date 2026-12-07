import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Hayvancılığa özel çizgi simgeler (tek renk, istenen renge boyanır).
class Ic {
  static const cow =
      '<path d="M5 4c0 2 1 3.5 3 4M19 4c0 2-1 3.5-3 4"/><path d="M8 8h8l1 5c0 4-2.2 7-5 7s-5-3-5-7z"/><path d="M8 9.5 4 11l3 1.5M16 9.5l4 1.5-3 1.5"/><ellipse cx="12" cy="16.5" rx="3" ry="2.2"/><path d="M10 11.8h.01M14 11.8h.01"/>';
  static const sheep =
      '<path d="M9 8a2.5 2.5 0 0 1 4-1.6A2.5 2.5 0 0 1 17 7a2.5 2.5 0 0 1 3 3.2 2.5 2.5 0 0 1-1 4.3 2.5 2.5 0 0 1-4 1.2 2.5 2.5 0 0 1-4 0 2.5 2.5 0 0 1-3-2"/><ellipse cx="6" cy="11" rx="2.6" ry="3.2"/><path d="M11 16v4M16 16v4"/>';
  static const goat =
      '<path d="M10 7C9 4 7 3 5 3M14 7c1-3 3-4 5-4"/><path d="M9 7h6l1 6-2 4h-4l-2-4z"/><path d="M9 8.5 5.5 10M15 8.5l3.5 1.5"/><path d="M11 17l1 4 1-4"/><path d="M10.5 11h.01M13.5 11h.01"/>';
  static const scale =
      '<circle cx="12" cy="9" r="5"/><path d="M12 9l2.2-2.2"/><path d="M4 21l2-6.5h12L20 21z"/>';
  static const sack =
      '<path d="M7 3h10l-1 3 2 3v11a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V9l2-3z"/><path d="M8 6h8"/><path d="M12 19v-8"/><path d="M12 13c-1.5 0-2.2-1-2.2-2 1.5 0 2.2 1 2.2 2zM12 13c1.5 0 2.2-1 2.2-2-1.5 0-2.2 1-2.2 2zM12 16.5c-1.5 0-2.2-1-2.2-2 1.5 0 2.2 1 2.2 2zM12 16.5c1.5 0 2.2-1 2.2-2-1.5 0-2.2 1-2.2 2z"/>';
  static const plainSack = '<path d="M7 3h10l-1 3 2 3v11a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V9l2-3z"/><path d="M8 6h8M9 13h6M9 16h4"/>';
  static const syringe =
      '<path d="M18 2l4 4M17 7l3-3M19 9 9 19H5v-4L15 5z"/><path d="M9 15l2 2M12 12l2 2M5 19l-3 3"/>';
  static const heart =
      '<path d="M20.8 8.6c0 5.6-8.8 10.4-8.8 10.4S3.2 14.2 3.2 8.6a4.6 4.6 0 0 1 8.8-1.8 4.6 4.6 0 0 1 8.8 1.8Z"/><path d="M8 11h2l1.5 3L13 8l1.5 3H16"/>';
  static const slaughter = '<path d="M4 20h16"/><path d="M6 20V9l6-5 6 5v11"/><path d="M10 20v-5h4v5"/><path d="M9 11h6"/>';
  static const coins =
      '<ellipse cx="12" cy="6" rx="7" ry="3"/><path d="M5 6v6c0 1.7 3.1 3 7 3s7-1.3 7-3V6"/><path d="M5 12v6c0 1.7 3.1 3 7 3s7-1.3 7-3v-6"/>';
  static const trendUp = '<path d="M3 17l5-5 4 4 8-9"/><path d="M15 7h5v5"/>';
  static const trendDown = '<path d="M3 7l5 5 4-4 8 9"/><path d="M15 17h5v-5"/>';
  static const calendar =
      '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4M7 14h2M11 14h2M15 14h2M7 17h2M11 17h2"/>';
  static const cart = '<path d="M3 4h2l2.5 11h10L20 7H6.5"/><circle cx="9" cy="19" r="1.6"/><circle cx="17" cy="19" r="1.6"/>';
  static const mic = '<rect x="9" y="2" width="6" height="11" rx="3"/><path d="M5 10a7 7 0 0 0 14 0M12 17v4M8 21h8"/>';
  static const barley =
      '<path d="M12 22V6M12 6V2"/><path d="M12 9c-2 0-3-1.5-3-3 2 0 3 1.5 3 3zM12 9c2 0 3-1.5 3-3-2 0-3 1.5-3 3zM12 13c-2 0-3-1.5-3-3 2 0 3 1.5 3 3zM12 13c2 0 3-1.5 3-3-2 0-3 1.5-3 3zM12 17c-2 0-3-1.5-3-3 2 0 3 1.5 3 3zM12 17c2 0 3-1.5 3-3-2 0-3 1.5-3 3z"/>';
  static const corn =
      '<path d="M12 2c2.5 0 4 3 4 8s-1.5 8-4 8-4-3-4-8 1.5-8 4-8z"/><path d="M8.6 7h6.8M8.2 10.5h7.6M8.6 14h6.8M12 3v14"/><path d="M8 12c-3 1-4 4-4 9 3 0 6-2 8-5M16 12c3 1 4 4 4 9-3 0-6-2-8-5"/>';
  static const clover =
      '<path d="M12 11c-3 0-5-2-5-5 3 0 5 2 5 5zM12 11c3 0 5-2 5-5-3 0-5 2-5 5zM12 11c0 3-2 5-5 5 0-3 2-5 5-5z"/><path d="M12 11c2 3 3 6 3 11"/>';
  static const hay =
      '<rect x="3" y="7" width="18" height="12" rx="2"/><path d="M8 7v12M16 7v12"/><path d="M4.5 11h2M4.5 15h2M10 10.5h4M10 13h4M10 15.5h4M17.5 11h2M17.5 15h2"/>';
  static const qr =
      '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><path d="M14 14h3v3h-3zM20 14v.01M20 20h-3M14 20v.01"/>';
  static const doc = '<path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/><path d="M14 3v6h6M8 13h8M8 17h5"/>';
  static const info = '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>';
  static const warn = '<path d="M12 9v4"/><path d="M12 17h.01"/><path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z"/>';
  static const check = '<path d="M5 12l5 5L20 7"/>';
  static const flag = '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>';
  static const exit = '<path d="M10 17l5-5-5-5"/><path d="M15 12H3"/><path d="M21 19V5a2 2 0 0 0-2-2h-6"/>';
  static const tasks = '<rect x="4" y="4" width="16" height="17" rx="2"/><path d="M9 2v4M15 2v4M8 12l2.5 2.5L16 9"/>';
  static const settings =
      '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/>';
  static const compass = '<circle cx="12" cy="12" r="10"/><path d="M15.5 8.5 13.5 13.5 8.5 15.5 10.5 10.5z"/>';
  static const camera = '<path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/>';
  static const trash = '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>';
  static const milk =
      '<path d="M9 2h6v3l2 3v13a1 1 0 0 1-1 1H8a1 1 0 0 1-1-1V8l2-3z"/><path d="M9 5h6"/><path d="M7 12c2 1 4-1 5 0s3 1 5 0"/>';
  static const bell = '<path d="M12 2a5 5 0 0 1 5 5v3a7 7 0 0 0 1.6 4.5L20 17H4l1.4-2.5A7 7 0 0 0 7 10V7a5 5 0 0 1 5-5z"/><path d="M9 21a3 3 0 0 0 6 0"/>';
  static const search = '<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>';

  static String forSpecies(String species) => switch (species) {
        'koyun' => sheep,
        'keci' => goat,
        _ => cow,
      };

  static String forFeed(String icon) => switch (icon) {
        'arpa' => barley,
        'silaj' => corn,
        'yonca' => clover,
        'saman' => hay,
        _ => plainSack,
      };
}

class AppIcon extends StatelessWidget {
  final String body;
  final double size;
  final Color color;
  final double stroke;
  final String? semanticLabel;

  const AppIcon(this.body, {super.key, this.size = 24, this.color = Colors.black, this.stroke = 1.8, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000000" '
        'stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">$body</svg>';
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

/// Renkli kutu içinde simge (menü ve listelerde).
class IconTile extends StatelessWidget {
  final String body;
  final Color fg;
  final Color bg;
  final double box;
  final double size;

  const IconTile(this.body, {super.key, required this.fg, required this.bg, this.box = 48, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: box,
      height: box,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(box / 4)),
      alignment: Alignment.center,
      child: AppIcon(body, size: size, color: fg),
    );
  }
}

/// Ana ekrandaki çiftlik manzarası (ahır, inek, koyunlar).
const String farmLandscapeSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 390 104" preserveAspectRatio="xMidYMax slice">
<circle cx="330" cy="26" r="14" fill="#E8C98B"/>
<path d="M0 70 C80 40 170 52 230 62 S340 56 390 46 V104 H0 Z" fill="#4C7A52"/>
<path d="M0 86 C90 66 200 78 270 82 S360 76 390 72 V104 H0 Z" fill="#5E8F5F"/>
<path d="M262 64 L286 46 L310 64 Z" fill="#7A3B2E"/>
<rect x="266" y="63" width="40" height="26" fill="#A44A3A"/>
<rect x="278" y="71" width="16" height="18" fill="#F6F1E7"/>
<path d="M278 71 L294 89 M294 71 L278 89" stroke="#A44A3A" stroke-width="2"/>
<rect x="150" y="62" width="36" height="17" rx="7" fill="#FFFFFF"/>
<path d="M160 63 c4 0 6 3 5 7 s-6 3-8 1 -1-8 3-8z" fill="#2B2A26"/>
<ellipse cx="177" cy="71" rx="4" ry="3" fill="#2B2A26"/>
<path d="M184 58 c3-2 10-2 12 1 l1 9 c0 3-2 5-6 5 s-7-2-7-5z" fill="#FFFFFF"/>
<ellipse cx="191" cy="70" rx="5" ry="3.4" fill="#E8B4A8"/>
<path d="M186 58 c-1-3 0-4 2-5 M195 58 c1-3 0-4-2-5" stroke="#E8C98B" stroke-width="1.8" fill="none"/>
<circle cx="188.5" cy="63" r="1" fill="#2B2A26"/>
<circle cx="193.5" cy="63" r="1" fill="#2B2A26"/>
<path d="M156 78v9 M162 78v9 M176 78v9 M182 78v9" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round"/>
<path d="M60 78 a5 5 0 0 1 8-4 a5 5 0 0 1 8 0 a5 5 0 0 1 6 6 a5 5 0 0 1-6 6 a5 5 0 0 1-8 0 a5 5 0 0 1-8-2 a5 5 0 0 1 0-6z" fill="#F6F1E7"/>
<ellipse cx="56" cy="80" rx="4" ry="5" fill="#2B2A26"/>
<path d="M66 87v5 M76 87v5" stroke="#2B2A26" stroke-width="2.2" stroke-linecap="round"/>
<path d="M98 84 a4 4 0 0 1 6-3 a4 4 0 0 1 6 0 a4 4 0 0 1 5 5 a4 4 0 0 1-5 4 a4 4 0 0 1-6 0 a4 4 0 0 1-6-2 a4 4 0 0 1 0-4z" fill="#F6F1E7"/>
<ellipse cx="95" cy="85" rx="3.2" ry="4" fill="#2B2A26"/>
<path d="M103 91v4 M111 91v4" stroke="#2B2A26" stroke-width="2" stroke-linecap="round"/>
<path d="M0 92 H40 M0 98 H40 M6 88 V104 M20 88 V104 M34 88 V104" stroke="#E8C98B" stroke-width="2"/>
</svg>
''';

/// Hayvan kartındaki renkli dana çizimi.
const String calfSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 132 104">
<path d="M0 84 C40 78 90 82 132 76 V104 H0 Z" fill="#C9D9BF"/>
<g transform="translate(2,14) scale(0.82)">
<path d="M8 34c-8 2-11 12-9 22" stroke="#2B2A26" stroke-width="2.5" fill="none" stroke-linecap="round"/>
<rect x="8" y="26" width="86" height="44" rx="20" fill="#F3E4CF" stroke="#2B2A26" stroke-width="2.5"/>
<path d="M30 28c9 0 14 7 11 15s-14 8-19 3-2-18 8-18z" fill="#B5652E"/>
<ellipse cx="74" cy="50" rx="10" ry="7" fill="#B5652E"/>
<path d="M22 68v18M36 68v18M68 68v18M82 68v18" stroke="#2B2A26" stroke-width="6" stroke-linecap="round"/>
<path d="M90 20c5-5 24-5 30 2l2 22c0 8-6 12-15 12s-17-4-17-12z" fill="#FFFFFF" stroke="#2B2A26" stroke-width="2.5"/>
<path d="M92 26c4 2 10 2 14-2-2-4-10-6-14 2z" fill="#B5652E"/>
<ellipse cx="107" cy="48" rx="11" ry="7.5" fill="#E8B4A8" stroke="#2B2A26" stroke-width="2"/>
<circle cx="100" cy="33" r="2.2" fill="#2B2A26"/><circle cx="114" cy="33" r="2.2" fill="#2B2A26"/>
<path d="M94 19c-3-6 0-10 4-11M118 19c3-6 0-10-4-11" stroke="#C9A36A" stroke-width="3.5" fill="none" stroke-linecap="round"/>
<path d="M90 26l-11 3 9 6z" fill="#FFFFFF" stroke="#2B2A26" stroke-width="2" stroke-linejoin="round"/>
<path d="M84 30l-3 1 3 2" fill="#F2C94C" stroke="#9A6B1E" stroke-width="1.4"/>
</g>
</svg>
''';

/// Uygulama logosu (yuvarlak köşeli yeşil zemin, pusula ve inek başı). tool/icon/logo.svg ile aynı.
const String logoSvg = r'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#3E6B47"/>
      <stop offset="1" stop-color="#24402A"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="1024" rx="224" fill="url(#bg)"/>
  <path d="M0 800 C 220 715 410 715 570 772 C 730 830 870 812 1024 745 L1024 1024 L0 1024 Z" fill="#2F5233"/>
  <path d="M0 872 C 260 805 470 812 640 860 C 800 905 920 890 1024 852 L1024 1024 L0 1024 Z" fill="#1F3824"/>
  <g transform="translate(512 482)">
    <circle r="318" fill="none" stroke="#F6F1E7" stroke-width="22" opacity="0.95"/>
    <circle r="282" fill="none" stroke="#F6F1E7" stroke-width="6" opacity="0.45"/>
    <path d="M0 0 L-0.0 -48.1 L123.7 -123.7 Z" fill="#C9D9BF"/><path d="M0 0 L48.1 -0.0 L123.7 -123.7 Z" fill="#8FB38A"/><path d="M0 0 L48.1 -0.0 L123.7 123.7 Z" fill="#C9D9BF"/><path d="M0 0 L0.0 48.1 L123.7 123.7 Z" fill="#8FB38A"/><path d="M0 0 L0.0 48.1 L-123.7 123.7 Z" fill="#C9D9BF"/><path d="M0 0 L-48.1 0.0 L-123.7 123.7 Z" fill="#8FB38A"/><path d="M0 0 L-48.1 0.0 L-123.7 -123.7 Z" fill="#C9D9BF"/><path d="M0 0 L-0.0 -48.1 L-123.7 -123.7 Z" fill="#8FB38A"/><path d="M0 0 L52.0 -52.0 L285.0 -0.0 Z" fill="#F6F1E7"/><path d="M0 0 L52.0 52.0 L285.0 -0.0 Z" fill="#D9D2C2"/><path d="M0 0 L52.0 52.0 L0.0 285.0 Z" fill="#F6F1E7"/><path d="M0 0 L-52.0 52.0 L0.0 285.0 Z" fill="#D9D2C2"/><path d="M0 0 L-52.0 52.0 L-285.0 0.0 Z" fill="#F6F1E7"/><path d="M0 0 L-52.0 -52.0 L-285.0 0.0 Z" fill="#D9D2C2"/><path d="M0 0 L-52.0 -52.0 L0.0 -285.0 Z" fill="#F2D79B"/><path d="M0 0 L52.0 -52.0 L0.0 -285.0 Z" fill="#C99A45"/>
    <circle r="138" fill="#F6F1E7"/>
    <circle r="138" fill="none" stroke="#C99A45" stroke-width="10"/>
    <g transform="scale(1.32)" fill="#2F5233">
      <path d="M-40 -50 C -70 -54 -84 -76 -78 -96 C -66 -76 -52 -68 -30 -66 Z"/>
      <path d="M40 -50 C 70 -54 84 -76 78 -96 C 66 -76 52 -68 30 -66 Z"/>
      <path d="M-42 -36 C -74 -40 -88 -22 -80 -8 C -66 -8 -52 -14 -40 -18 Z"/>
      <path d="M42 -36 C 74 -40 88 -22 80 -8 C 66 -8 52 -14 40 -18 Z"/>
      <path d="M-42 -58 C -18 -70 18 -70 42 -58 C 48 -26 40 14 31 38 C 24 56 13 64 0 64 C -13 64 -24 56 -31 38 C -40 14 -48 -26 -42 -58 Z"/>
      <ellipse cx="0" cy="40" rx="27" ry="18" fill="#E8C98B"/>
      <circle cx="-10" cy="40" r="4.5"/>
      <circle cx="10" cy="40" r="4.5"/>
      <circle cx="-20" cy="-16" r="6.5" fill="#F6F1E7"/>
      <circle cx="20" cy="-16" r="6.5" fill="#F6F1E7"/>
      <path d="M-14 -50 C -6 -56 6 -56 14 -50 C 8 -44 -8 -44 -14 -50 Z" fill="#F6F1E7" opacity="0.9"/>
    </g>
  </g>
</svg>''';

/// Zeminsiz pusula işareti (koyu zemin üzerinde kullanmak için). tool/icon/mark.svg ile aynı.
const String logoMarkSvg = r'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="160 130 704 704"><g transform="translate(512 482)">
    <circle r="318" fill="none" stroke="#F6F1E7" stroke-width="22" opacity="0.95"/>
    <circle r="282" fill="none" stroke="#F6F1E7" stroke-width="6" opacity="0.45"/>
    <path d="M0 0 L-0.0 -48.1 L123.7 -123.7 Z" fill="#C9D9BF"/><path d="M0 0 L48.1 -0.0 L123.7 -123.7 Z" fill="#8FB38A"/><path d="M0 0 L48.1 -0.0 L123.7 123.7 Z" fill="#C9D9BF"/><path d="M0 0 L0.0 48.1 L123.7 123.7 Z" fill="#8FB38A"/><path d="M0 0 L0.0 48.1 L-123.7 123.7 Z" fill="#C9D9BF"/><path d="M0 0 L-48.1 0.0 L-123.7 123.7 Z" fill="#8FB38A"/><path d="M0 0 L-48.1 0.0 L-123.7 -123.7 Z" fill="#C9D9BF"/><path d="M0 0 L-0.0 -48.1 L-123.7 -123.7 Z" fill="#8FB38A"/><path d="M0 0 L52.0 -52.0 L285.0 -0.0 Z" fill="#F6F1E7"/><path d="M0 0 L52.0 52.0 L285.0 -0.0 Z" fill="#D9D2C2"/><path d="M0 0 L52.0 52.0 L0.0 285.0 Z" fill="#F6F1E7"/><path d="M0 0 L-52.0 52.0 L0.0 285.0 Z" fill="#D9D2C2"/><path d="M0 0 L-52.0 52.0 L-285.0 0.0 Z" fill="#F6F1E7"/><path d="M0 0 L-52.0 -52.0 L-285.0 0.0 Z" fill="#D9D2C2"/><path d="M0 0 L-52.0 -52.0 L0.0 -285.0 Z" fill="#F2D79B"/><path d="M0 0 L52.0 -52.0 L0.0 -285.0 Z" fill="#C99A45"/>
    <circle r="138" fill="#F6F1E7"/>
    <circle r="138" fill="none" stroke="#C99A45" stroke-width="10"/>
    <g transform="scale(1.32)" fill="#2F5233">
      <path d="M-40 -50 C -70 -54 -84 -76 -78 -96 C -66 -76 -52 -68 -30 -66 Z"/>
      <path d="M40 -50 C 70 -54 84 -76 78 -96 C 66 -76 52 -68 30 -66 Z"/>
      <path d="M-42 -36 C -74 -40 -88 -22 -80 -8 C -66 -8 -52 -14 -40 -18 Z"/>
      <path d="M42 -36 C 74 -40 88 -22 80 -8 C 66 -8 52 -14 40 -18 Z"/>
      <path d="M-42 -58 C -18 -70 18 -70 42 -58 C 48 -26 40 14 31 38 C 24 56 13 64 0 64 C -13 64 -24 56 -31 38 C -40 14 -48 -26 -42 -58 Z"/>
      <ellipse cx="0" cy="40" rx="27" ry="18" fill="#E8C98B"/>
      <circle cx="-10" cy="40" r="4.5"/>
      <circle cx="10" cy="40" r="4.5"/>
      <circle cx="-20" cy="-16" r="6.5" fill="#F6F1E7"/>
      <circle cx="20" cy="-16" r="6.5" fill="#F6F1E7"/>
      <path d="M-14 -50 C -6 -56 6 -56 14 -50 C 8 -44 -8 -44 -14 -50 Z" fill="#F6F1E7" opacity="0.9"/>
    </g>
  </g>
</svg>''';

/// Logo: uygulama içinde başlıklarda kullanılır.
class AppLogo extends StatelessWidget {
  final double size;
  final bool mark;
  const AppLogo({super.key, this.size = 40, this.mark = false});

  @override
  Widget build(BuildContext context) =>
      SvgPicture.string(mark ? logoMarkSvg : logoSvg, width: size, height: size, semanticsLabel: 'Çiftlik Pusulam');
}
