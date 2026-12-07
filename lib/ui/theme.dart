import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Renkler prototiple aynı: koyu yeşil, krem zemin, toprak tonları.
class C {
  static const green = Color(0xFF2F5233);
  static const green2 = Color(0xFF3E6B47);
  static const greenDark = Color(0xFF24402A);
  static const leaf = Color(0xFF8FB38A);
  static const leafBg = Color(0xFFE7F0E2);
  static const leafBorder = Color(0xFFB9D3AE);
  static const mint = Color(0xFFC9D9BF);
  static const cream = Color(0xFFF6F1E7);
  static const sand = Color(0xFFEFE9DA);
  static const paper = Color(0xFFFBF8F1);
  static const card = Colors.white;
  static const border = Color(0xFFEAE3D3);
  static const line = Color(0xFFF2EDE1);
  static const inputBorder = Color(0xFFD9D0BC);
  static const ink = Color(0xFF2B2A26);
  static const ink2 = Color(0xFF4A463C);
  static const muted = Color(0xFF6E685A);
  static const warnBg = Color(0xFFFCEFD8);
  static const warnBorder = Color(0xFFE8C98B);
  static const warnInk = Color(0xFF6B5433);
  static const amber = Color(0xFF9A6B1E);
  static const gold = Color(0xFFE8C98B);
  static const redBg = Color(0xFFF6E2E2);
  static const red = Color(0xFF9C3D3D);
  static const redStrong = Color(0xFFB03A2E);
  static const blue = Color(0xFF2A5E73);
  static const blueBg = Color(0xFFE3EEF3);
  static const brown = Color(0xFF8A5A24);
  static const brownBg = Color(0xFFF6EADB);
  static const rust = Color(0xFF7A3B2E);
  static const rustBg = Color(0xFFF3E4CF);
  static const olive = Color(0xFF5E7A1E);
  static const oliveBg = Color(0xFFEEF2DC);
  static const straw = Color(0xFFFBF1D9);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.green, primary: C.green, surface: C.cream);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final text = base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink);
  return base.copyWith(
    scaffoldBackgroundColor: C.cream,
    textTheme: text.copyWith(
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 15),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 16),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.green,
      foregroundColor: C.cream,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: C.cream),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: C.green,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: C.ink),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: C.ink2),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.cream : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.green : null),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.green),
    listTileTheme: const ListTileThemeData(iconColor: C.green),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: const TextStyle(color: C.muted, fontWeight: FontWeight.w600),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.inputBorder, width: 1.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.inputBorder, width: 1.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.green, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.red, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.green,
        foregroundColor: C.cream,
        minimumSize: const Size(64, 54),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.green,
        minimumSize: const Size(64, 50),
        side: const BorderSide(color: C.green, width: 1.5),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: C.green,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.greenDark,
      contentTextStyle: const TextStyle(fontSize: 14.5, color: C.cream, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
  );
}
