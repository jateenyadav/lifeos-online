import 'package:flutter/material.dart';

/// The three looks (docs/design/LOOKS.md). Beast Mode and Level Up are
/// dark-only; Classic is the original light/dark "neon glass" look.
enum Look {
  beast('beast', 'Beast Mode'),
  arcade('arcade', 'Level Up'),
  classic('classic', 'Classic');

  const Look(this.id, this.label);
  final String id;
  final String label;

  bool get darkOnly => this != Look.classic;

  static Look fromId(String? id) => switch (id) {
    'arcade' => Look.arcade,
    'classic' => Look.classic,
    _ => Look.beast,
  };
}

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
    this.look = Look.classic,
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

  /// Which look these tokens belong to.
  final Look look;

  bool get beast => look == Look.beast;
  bool get arcade => look == Look.arcade;
  bool get classic => look == Look.classic;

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

  /// Beast Mode: black, acid lime, hot orange.
  static const beastTokens = LifeColors(
    bg: Color(0xFF0B0B0B),
    bgElevated: Color(0xFF151515),
    surface: Color(0xFF151515),
    border: Color(0xFF262626),
    surface2: Color(0xFF1B1B1B),
    text: Color(0xFFF4F4F4),
    muted: Color(0xFF8A8A8A),
    primary: lime,
    primaryInk: Color(0xFF0B0B0B),
    accent: hotOrange,
    info: Color(0xFFF4F4F4),
    warn: Color(0xFFFFB020),
    danger: Color(0xFFFF5A5F),
    dark: true,
    look: Look.beast,
  );

  /// Level Up: night purple, pixel yellow / pink / cyan / green.
  static const arcadeTokens = LifeColors(
    bg: Color(0xFF140C2B),
    bgElevated: Color(0xFF1A1040),
    surface: Color(0xFF2B1D5C),
    border: Color(0xFF000000),
    surface2: Color(0xFF1A1040),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFFC9BFFF),
    primary: pixelPink,
    primaryInk: Color(0xFF000000),
    accent: pixelPink,
    info: pixelCyan,
    warn: pixelYellow,
    danger: Color(0xFFFF6B6B),
    dark: true,
    look: Look.arcade,
  );

  static const lime = Color(0xFFD4FF00);
  static const hotOrange = Color(0xFFFF3D00);
  static const pixelYellow = Color(0xFFFFE14D);
  static const pixelPink = Color(0xFFFF2E88);
  static const pixelCyan = Color(0xFF5EF0FF);
  static const pixelGreen = Color(0xFF7DFF6B);

  /// Tokens for a look and brightness (Beast / Level Up are dark-only).
  static LifeColors of(Look look, Brightness brightness) => switch (look) {
    Look.beast => beastTokens,
    Look.arcade => arcadeTokens,
    Look.classic => brightness == Brightness.dark ? darkTokens : lightTokens,
  };

  /// Hot accent: records, streaks, celebrations.
  Color get hot => switch (look) {
    Look.beast => hotOrange,
    Look.arcade => pixelYellow,
    Look.classic => accent,
  };

  /// XP / progress colour.
  Color get xp => switch (look) {
    Look.beast => lime,
    Look.arcade => pixelGreen,
    Look.classic => primary,
  };

  /// Heading colour (Level Up headings are yellow).
  Color get heading => arcade ? pixelYellow : text;

  /// Card corner radius per look.
  double get radius => switch (look) {
    Look.beast => 6,
    Look.arcade => 0,
    Look.classic => 24,
  };

  /// Small-control corner radius per look.
  double get smallRadius => switch (look) {
    Look.beast => 4,
    Look.arcade => 0,
    Look.classic => 16,
  };

  /// Display / heading font family.
  String get displayFont => switch (look) {
    Look.beast => 'Anton',
    Look.arcade => 'PressStart2P',
    Look.classic => 'Jakarta',
  };

  /// Body font family.
  String get bodyFont => switch (look) {
    Look.beast => 'Archivo',
    Look.arcade => 'VT323',
    Look.classic => 'Manrope',
  };

  /// A fixed font size in this look: Level Up's VT323 runs small, so plain
  /// sizes grow by half there (headings use the text theme instead).
  double fs(double size) => arcade ? size * 1.5 : size;

  /// Upper-case for the loud looks (headings, buttons); Classic unchanged.
  String caps(String s) => classic ? s : s.toUpperCase();

  /// Maps a Classic space accent to this look's palette, so screens can keep
  /// passing [LifeColors.gym] etc. and still match the look.
  Color tone(Color color) {
    if (classic) return color;
    final v = color.toARGB32();
    if (beast) {
      if (v == gym.toARGB32()) return lime;
      if (v == money.toARGB32() ||
          v == workouts.toARGB32() ||
          v == ai.toARGB32()) {
        return hotOrange;
      }
      if (v == today.toARGB32() ||
          v == notes.toARGB32() ||
          v == routines.toARGB32()) {
        return const Color(0xFFF4F4F4);
      }
      return color;
    }
    if (v == gym.toARGB32() || v == notes.toARGB32()) return pixelCyan;
    if (v == today.toARGB32() || v == routines.toARGB32()) return pixelYellow;
    if (v == money.toARGB32()) return pixelGreen;
    if (v == workouts.toARGB32() || v == ai.toARGB32()) return pixelPink;
    return color;
  }

  /// Hard "pixel" frame (Level Up): four stacked offsets, no blur.
  static List<BoxShadow> pixelFrame([
    double w = 3,
    Color color = const Color(0xFF000000),
  ]) => [
    BoxShadow(color: color, offset: Offset(0, -w)),
    BoxShadow(color: color, offset: Offset(0, w)),
    BoxShadow(color: color, offset: Offset(-w, 0)),
    BoxShadow(color: color, offset: Offset(w, 0)),
  ];

  /// Space accent colours (icon tiles, nav and small accents only).
  static const today = Color(0xFFC6F135);
  static const notes = Color(0xFF22D3EE);
  static const workouts = Color(0xFFFF4D7D);
  static const routines = Color(0xFFFFB020);
  static const money = Color(0xFF2EF2A6);
  static const ai = Color(0xFFFF8A3D);
  static const gym = Color(0xFF60A5FA);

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
  List<Color> get aurora => !classic
      ? [primary, info, accent]
      : dark
      ? const [Color(0xFFC6F135), Color(0xFF22D3EE), Color(0xFFFF4D7D)]
      : const [Color(0xFFD9F99D), Color(0xFFA5F3FC), Color(0xFFFBCFE8)];

  @override
  LifeColors copyWith({Color? text, Color? muted, Color? border}) => LifeColors(
    bg: bg,
    bgElevated: bgElevated,
    surface: surface,
    border: border ?? this.border,
    surface2: surface2,
    text: text ?? this.text,
    muted: muted ?? this.muted,
    primary: primary,
    primaryInk: primaryInk,
    accent: accent,
    info: info,
    warn: warn,
    danger: danger,
    dark: dark,
    look: look,
  );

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
