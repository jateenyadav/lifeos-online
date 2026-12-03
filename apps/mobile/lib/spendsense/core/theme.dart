import 'package:flutter/material.dart';

import '../widgets/glass.dart';

/// Brand colours. SpendSense uses [AppPalette.spendSense]; an app that
/// hosts these screens (LifeOS) can set [AppTheme.palette] to its own.
class AppPalette {
  final Color violet, indigo, sky, mint, pink, gold;
  final Color income, expense, transfer;

  /// Primary on dark backgrounds.
  final Color primaryDark;
  final List<Color> heroGradient;

  /// Page background gradient (top, bottom) for light and dark.
  final List<Color> groundLight, groundDark;

  /// Sheet / dialog surfaces.
  final Color surfaceLight, surfaceDark;
  final String fontFamily;
  const AppPalette({
    required this.violet,
    required this.indigo,
    required this.sky,
    required this.mint,
    required this.pink,
    required this.gold,
    required this.income,
    required this.expense,
    required this.transfer,
    required this.primaryDark,
    required this.heroGradient,
    required this.groundLight,
    required this.groundDark,
    required this.surfaceLight,
    required this.surfaceDark,
    this.fontFamily = 'Jakarta',
  });

  static const spendSense = AppPalette(
    violet: Color(0xFF7C3AED),
    indigo: Color(0xFF4F46E5),
    sky: Color(0xFF38BDF8),
    mint: Color(0xFF10B981),
    pink: Color(0xFFF472B6),
    gold: Color(0xFFFBBF24),
    income: Color(0xFF16A34A),
    expense: Color(0xFFE11D48),
    transfer: Color(0xFF6366F1),
    primaryDark: Color(0xFFB79CFF),
    heroGradient: [Color(0xFF6D28D9), Color(0xFF4F46E5), Color(0xFF0EA5E9)],
    groundLight: [Color(0xFFF3EEFF), Color(0xFFEAF6FF)],
    groundDark: [Color(0xFF0E0B24), Color(0xFF0A1022)],
    surfaceLight: Color(0xFFFBFAFF),
    surfaceDark: Color(0xFF1B1738),
  );
}

class AppTheme {
  /// Set once before runApp to restyle (LifeOS).
  static AppPalette palette = AppPalette.spendSense;

  // Brand palette
  static Color get violet => palette.violet;
  static Color get indigo => palette.indigo;
  static Color get sky => palette.sky;
  static Color get mint => palette.mint;
  static Color get pink => palette.pink;
  static Color get gold => palette.gold;

  static Color get seed => violet;
  static Color get income => palette.income;
  static Color get expense => palette.expense;
  static Color get transfer => palette.transfer;

  static List<Color> get heroGradient => palette.heroGradient;
  static String get fontFamily => palette.fontFamily;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: b,
    ).copyWith(primary: dark ? palette.primaryDark : violet, secondary: mint);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b, fontFamily: fontFamily);
    final glassFill = dark ? Colors.white.withValues(alpha: 0.07) : Colors.white.withValues(alpha: 0.62);
    final glassBorder = dark ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.9);
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: dark ? palette.surfaceDark : palette.surfaceLight,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: BackdropPageTransitionsBuilder(),
          TargetPlatform.iOS: BackdropPageTransitionsBuilder(CupertinoPageTransitionsBuilder()),
          TargetPlatform.macOS: BackdropPageTransitionsBuilder(),
          TargetPlatform.linux: BackdropPageTransitionsBuilder(),
          TargetPlatform.windows: BackdropPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: glassBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? palette.surfaceDark : palette.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? palette.surfaceDark : palette.surfaceLight,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: glassFill,
        side: BorderSide(color: glassBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: scheme.primary.withValues(alpha: dark ? 0.28 : 0.16),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelTextStyle: WidgetStatePropertyAll(
          base.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 11.5),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: TextStyle(fontWeight: FontWeight.w700, fontFamily: fontFamily),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.5)),
          textStyle: TextStyle(fontWeight: FontWeight.w700, fontFamily: fontFamily),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: glassFill,
          selectedBackgroundColor: scheme.primary.withValues(alpha: dark ? 0.35 : 0.18),
          side: BorderSide(color: glassBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16)),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
        titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
