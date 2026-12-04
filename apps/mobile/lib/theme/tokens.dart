import 'package:flutter/material.dart';

/// The three looks (docs/design/LOOKS.md). Every look has a light and a dark
/// version and follows the Light / Dark / System choice.
enum Look {
  beast('beast', 'Beast Mode'),
  arcade('arcade', 'Level Up'),
  classic('classic', 'Classic');

  const Look(this.id, this.label);
  final String id;
  final String label;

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

  /// Beast Mode light (LOOKS.md §1b): concrete, white, black ink; lime and
  /// orange stay fills with black text.
  static const beastLightTokens = LifeColors(
    bg: Color(0xFFF2F2EC),
    bgElevated: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFD6D6CC),
    surface2: Color(0xFFE9E9E2),
    text: Color(0xFF0B0B0B),
    muted: Color(0xFF55554F),
    primary: lime,
    primaryInk: Color(0xFF0B0B0B),
    accent: hotOrange,
    info: Color(0xFF0B0B0B),
    warn: Color(0xFF8A5A00),
    danger: Color(0xFFC62828),
    dark: false,
    look: Look.beast,
  );

  /// Level Up light, "daylight arcade" (LOOKS.md §1b).
  static const arcadeLightTokens = LifeColors(
    bg: Color(0xFFF1ECFF),
    bgElevated: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFF000000),
    surface2: Color(0xFFE4DCFF),
    text: Color(0xFF1A1040),
    muted: Color(0xFF4A3F7A),
    primary: pixelPink,
    primaryInk: Color(0xFF000000),
    accent: pixelPink,
    info: cyanInk,
    warn: yellowInk,
    danger: Color(0xFFC62828),
    dark: false,
    look: Look.arcade,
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

  /// Darker inks for the loud accents as text on light grounds (§1b).
  static const olive = Color(0xFF4A5C00);
  static const hotInk = Color(0xFFB83200);
  static const cyanInk = Color(0xFF006E7F);
  static const greenInk = Color(0xFF1F6B12);
  static const yellowInk = Color(0xFF7A5600);
  static const pinkInk = Color(0xFFB0005A);

  /// Tokens for a look and brightness.
  static LifeColors of(Look look, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (look) {
      Look.beast => dark ? beastTokens : beastLightTokens,
      Look.arcade => dark ? arcadeTokens : arcadeLightTokens,
      Look.classic => dark ? darkTokens : lightTokens,
    };
  }

  /// Beast Mode / Level Up in light mode.
  bool get loudLight => !classic && !dark;

  /// A loud accent used as text, an icon or a thin line: unchanged on dark
  /// grounds and in Classic, the darker ink of §1b on light ones.
  Color ink(Color color) {
    if (classic || dark) return color;
    final v = color.toARGB32();
    if (v == lime.toARGB32()) return olive;
    if (v == hotOrange.toARGB32()) return hotInk;
    if (v == pixelCyan.toARGB32()) return cyanInk;
    if (v == pixelGreen.toARGB32()) return greenInk;
    if (v == pixelYellow.toARGB32()) return yellowInk;
    if (v == pixelPink.toARGB32()) return pinkInk;
    if (v == 0xFFF4F4F4 || v == 0xFFFFFFFF) return text;
    return color;
  }

  /// Links, focus and the accent as text (Beast lime / olive, Level Up cyan).
  Color get link => switch (look) {
    Look.beast => ink(lime),
    Look.arcade => info,
    Look.classic => primary,
  };

  /// Beast Mode light: the 2 px black outline that makes lime fills read on
  /// a light ground (Go card, primary buttons, active tabs).
  BorderSide get fillEdge => beast && !dark
      ? const BorderSide(color: Color(0xFF0B0B0B), width: 2)
      : BorderSide.none;

  /// Inset ground (inputs, steppers): black in Level Up dark, white in light.
  Color get well => arcade
      ? (dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF))
      : surface2;

  /// Level Up light headings: a hard pink pixel shadow (like the dark logo).
  List<Shadow>? headingShadows(double size) {
    if (!arcade || dark) return null;
    // One pixel of the font (size / 8), in half-pixel steps: 1.5 px on
    // small headings, about 3 px on the big ones.
    final d = ((size / 8) * 2).round().clamp(3, 8) / 2;
    return [Shadow(color: pixelPink, offset: Offset(d, d))];
  }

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

  /// Heading colour (Level Up headings are yellow; ink with a pink shadow
  /// in light).
  Color get heading => arcade && dark ? pixelYellow : text;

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
  Color tone(Color color) => _tone(color, dark);

  /// [tone] for icons on the black tiles both loud looks keep in light mode.
  Color toneOnBlack(Color color) => _tone(color, true);

  Color _tone(Color color, bool dark) {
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
        return dark ? const Color(0xFFF4F4F4) : const Color(0xFF0B0B0B);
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
