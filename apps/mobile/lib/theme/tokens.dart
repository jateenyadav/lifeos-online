import 'package:flutter/material.dart';

/// "Neon glass" colour tokens (docs/DESIGN.md): near-black, electric lime,
/// hot rose and cyan; no violet.
@immutable
class LifeColors extends ThemeExtension<LifeColors> {
  const LifeColors({
    required this.bg,
    required this.bgElevated,
    required this.surface,
    required this.border,
    required this.surface2,
    required this.text,
    required this.muted,
    required this.primary,
    required this.primaryInk,
    required this.accent,
    required this.info,
    required this.warn,
    required this.danger,
    required this.dark,
  });

  final Color bg;
  final Color bgElevated;
  final Color surface;
  final Color border;
  final Color surface2;
  final Color text;
  final Color muted;
  final Color primary;
  final Color primaryInk;
  final Color accent;
  final Color info;
  final Color warn;
  final Color danger;
  final bool dark;

  Color get moneyIn => primary;
  Color get moneyOut => accent;

  static const darkTokens = LifeColors(
    bg: Color(0xFF07080D),
    bgElevated: Color(0xFF10121B),
    surface: Color(0xD914161F),
    border: Color(0x1FFFFFFF),
    surface2: Color(0xFF1B1E2B),
    text: Color(0xFFF4F6FB),
    muted: Color(0xFF9CA3B8),
    primary: Color(0xFFC6F135),
    primaryInk: Color(0xFF0B0F02),
    accent: Color(0xFFFF4D7D),
    info: Color(0xFF22D3EE),
    warn: Color(0xFFFFB020),
    danger: Color(0xFFFF5A5F),
    dark: true,
  );

  static const lightTokens = LifeColors(
    bg: Color(0xFFF4F5EE),
    bgElevated: Color(0xFFFCFDF8),
    surface: Color(0xE6FFFFFF),
    border: Color(0xFFE2E5D8),
    surface2: Color(0xFFEBEEE2),
    text: Color(0xFF0B0D12),
    muted: Color(0xFF555C6B),
    primary: Color(0xFF4D7C0F),
    primaryInk: Color(0xFFFFFFFF),
    accent: Color(0xFFD61F69),
    info: Color(0xFF0E7490),
    warn: Color(0xFFB45309),
    danger: Color(0xFFDC2626),
    dark: false,
  );

  /// Space accent colours (icon tiles, nav and small accents only).
  static const today = Color(0xFFC6F135);
  static const notes = Color(0xFF22D3EE);
  static const workouts = Color(0xFFFF4D7D);
  static const routines = Color(0xFFFFB020);
  static const money = Color(0xFF2EF2A6);
  static const ai = Color(0xFFFF8A3D);

  /// Categorical chart order, validated on both backgrounds.
  static const chart = [
    Color(0xFFC6F135),
    Color(0xFF22D3EE),
    Color(0xFFFF4D7D),
    Color(0xFFFFB020),
    Color(0xFF2EF2A6),
    Color(0xFFFF8A3D),
    Color(0xFF60A5FA),
    Color(0xFFF472B6),
    Color(0xFF94A3B8),
  ];

  /// Aurora behind every space (top-left, right, bottom).
  List<Color> get aurora => dark
      ? const [Color(0xFFC6F135), Color(0xFF22D3EE), Color(0xFFFF4D7D)]
      : const [Color(0xFFD9F99D), Color(0xFFA5F3FC), Color(0xFFFBCFE8)];

  @override
  LifeColors copyWith() => this;

  @override
  LifeColors lerp(ThemeExtension<LifeColors>? other, double t) =>
      other is LifeColors && t >= .5 ? other : this;
}

extension LifeThemeContext on BuildContext {
  LifeColors get lc =>
      Theme.of(this).extension<LifeColors>() ?? LifeColors.lightTokens;
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
}

const tabular = [FontFeature.tabularFigures()];
