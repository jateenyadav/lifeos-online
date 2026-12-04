import 'package:flutter/material.dart';
import 'look_shapes.dart';
import 'tokens.dart';

const headingFont = 'Jakarta';
const bodyFont = 'Manrope';

/// The app theme for a look and brightness. Classic is the original
/// light/dark theme, unchanged; Beast Mode and Level Up follow §1 (dark) and
/// §1b (light) of docs/design/LOOKS.md.
ThemeData buildTheme(Brightness brightness, [Look look = Look.classic]) =>
    look == Look.classic
    ? _classicTheme(brightness)
    : _lookTheme(LifeColors.of(look, brightness));

ThemeData _classicTheme(Brightness brightness) {
  final c = brightness == Brightness.dark
      ? LifeColors.darkTokens
      : LifeColors.lightTokens;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.primaryInk,
    secondary: c.info,
    onSecondary: c.primaryInk,
    tertiary: c.accent,
    onTertiary: Colors.white,
    error: c.danger,
    onError: Colors.white,
    surface: c.bg,
    onSurface: c.text,
    onSurfaceVariant: c.muted,
    surfaceContainerLowest: c.bgElevated,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surface2,
    surfaceContainerHighest: c.surface2,
    outline: c.border,
    outlineVariant: c.border,
    primaryContainer: c.primary.withValues(alpha: .16),
    onPrimaryContainer: c.text,
    secondaryContainer: c.primary.withValues(alpha: .16),
    onSecondaryContainer: c.text,
  );
  TextStyle h(double size, [FontWeight weight = FontWeight.w800]) => TextStyle(
    fontFamily: headingFont,
    fontSize: size,
    fontWeight: weight,
    color: c.text,
    letterSpacing: size >= 28 ? -1.2 : -0.5,
    height: 1.1,
  );
  TextStyle b(double size, [FontWeight weight = FontWeight.w500]) => TextStyle(
    fontFamily: bodyFont,
    fontSize: size,
    fontWeight: weight,
    color: c.text,
    height: 1.4,
  );
  final radius = BorderRadius.circular(18);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: bodyFont,
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    extensions: [c],
    splashFactory: InkSparkle.constantTurbulenceSeedSplashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    textTheme: TextTheme(
      displaySmall: h(44),
      headlineLarge: h(32),
      headlineMedium: h(24),
      headlineSmall: h(20, FontWeight.w700),
      titleLarge: h(20, FontWeight.w700),
      titleMedium: b(16, FontWeight.w700),
      titleSmall: b(14, FontWeight.w700),
      bodyLarge: b(16),
      bodyMedium: b(14),
      bodySmall: b(12).copyWith(color: c.muted),
      labelLarge: b(14, FontWeight.w700),
      labelMedium: b(12, FontWeight.w600),
      labelSmall: b(11, FontWeight.w600).copyWith(color: c.muted),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: h(20, FontWeight.w600),
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: c.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.border, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.primary.withValues(alpha: c.dark ? .18 : .14),
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) =>
            b(
              12,
              states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w600,
            ).copyWith(
              color: states.contains(WidgetState.selected) ? c.text : c.muted,
            ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? c.primary : c.muted,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: b(15).copyWith(color: c.muted),
      labelStyle: b(15).copyWith(color: c.muted),
      errorMaxLines: 3,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: c.primary, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: b(15, FontWeight.w800),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: c.text,
        side: BorderSide(color: c.border),
        textStyle: b(14, FontWeight.w700),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 44),
        foregroundColor: c.primary,
        textStyle: b(14, FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: c.primaryInk,
      elevation: 0,
      highlightElevation: 0,
      shape: const StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surface2,
      selectedColor: c.primary.withValues(alpha: .2),
      side: BorderSide(color: c.border),
      labelStyle: b(13, FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: h(20, FontWeight.w600),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.dark ? c.surface2 : c.text,
      contentTextStyle: b(14).copyWith(color: c.dark ? c.text : c.bg),
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.muted,
      titleTextStyle: b(15, FontWeight.w600),
      subtitleTextStyle: b(13).copyWith(color: c.muted),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primaryInk : c.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : c.surface2,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: c.primary.withValues(alpha: .18),
        selectedForegroundColor: c.text,
        side: BorderSide(color: c.border),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.text,
      unselectedLabelColor: c.muted,
      indicatorColor: c.primary,
      dividerColor: Colors.transparent,
      labelStyle: b(14, FontWeight.w700),
      unselectedLabelStyle: b(14, FontWeight.w600),
      tabAlignment: TabAlignment.start,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.surface2,
    ),
  );
}

/// Beast Mode / Level Up theme (docs/design/LOOKS.md §1, light §1b).
ThemeData _lookTheme(LifeColors c) {
  final arcade = c.arcade;
  final brightness = c.dark ? Brightness.dark : Brightness.light;
  final light = !c.dark;
  final display = c.displayFont;
  final body = c.bodyFont;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.primaryInk,
    secondary: c.info,
    onSecondary: light ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
    tertiary: c.hot,
    onTertiary: const Color(0xFF000000),
    error: c.danger,
    onError: light ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
    surface: c.bg,
    onSurface: c.text,
    onSurfaceVariant: c.muted,
    surfaceContainerLowest: c.bgElevated,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surface2,
    surfaceContainerHighest: c.surface2,
    outline: arcade || light ? c.muted : c.border,
    outlineVariant: c.border,
    primaryContainer: c.primary.withValues(alpha: .18),
    onPrimaryContainer: c.text,
    // Light: tonal buttons become solid accent blocks with black ink.
    secondaryContainer: light ? c.primary : c.primary.withValues(alpha: .18),
    onSecondaryContainer: light ? c.primaryInk : c.text,
  );
  // Display face: Anton (Beast) or Press Start 2P (Level Up, small sizes).
  TextStyle h(double size, {double? height, double spacing = 0}) => TextStyle(
    fontFamily: display,
    fontSize: size,
    fontWeight: FontWeight.w400,
    color: c.heading,
    letterSpacing: spacing,
    height: height ?? (arcade ? 1.45 : 1.05),
    shadows: c.headingShadows(size),
  );
  TextStyle b(double size, [FontWeight weight = FontWeight.w500]) => TextStyle(
    fontFamily: body,
    fontSize: size,
    fontWeight: arcade ? FontWeight.w400 : weight,
    color: c.text,
    height: arcade ? 1.1 : 1.4,
  );
  final r = BorderRadius.circular(c.smallRadius);
  final textTheme = arcade
      ? TextTheme(
          displaySmall: h(22),
          headlineLarge: h(18),
          headlineMedium: h(14),
          headlineSmall: h(12),
          titleLarge: h(12),
          titleMedium: b(23),
          titleSmall: b(21),
          bodyLarge: b(22),
          bodyMedium: b(20),
          bodySmall: b(18).copyWith(color: c.muted),
          labelLarge: _plain(h(10, height: 1.4)).copyWith(color: c.text),
          labelMedium: b(19),
          labelSmall: b(17).copyWith(color: c.muted),
        )
      : TextTheme(
          displaySmall: h(48, height: .95, spacing: .5),
          headlineLarge: h(38, height: 1, spacing: .5),
          headlineMedium: h(28, spacing: .4),
          headlineSmall: h(22, spacing: .3),
          titleLarge: h(22, spacing: .3),
          titleMedium: b(16, FontWeight.w700),
          titleSmall: b(14, FontWeight.w700),
          bodyLarge: b(16),
          bodyMedium: b(14),
          bodySmall: b(12).copyWith(color: c.muted),
          labelLarge: b(14, FontWeight.w900).copyWith(letterSpacing: .84),
          labelMedium: b(12, FontWeight.w700),
          labelSmall: b(11, FontWeight.w700).copyWith(color: c.muted),
        );
  final buttonText = arcade
      ? _plain(h(10, height: 1.4))
      : b(15, FontWeight.w900).copyWith(letterSpacing: .9);
  WidgetStateProperty<OutlinedBorder> filledShape(Color? frameBevel) =>
      WidgetStateProperty.resolveWith(
        (s) => arcade
            ? PixelBorder(pressed: s.contains(WidgetState.pressed))
            : SkewBorder(side: c.fillEdge),
      );
  final link = c.link;
  // Beast light: inputs and outlines in black ink; Level Up light: white
  // inputs in a black pixel border (§1b).
  final inputEdge = arcade
      ? BorderSide(color: const Color(0xFF000000), width: light ? 3 : 1)
      : light
      ? const BorderSide(color: Color(0xFF0B0B0B), width: 1.5)
      : const BorderSide(color: Color(0xFF2C2C2C));
  final outlineEdge = light ? const Color(0xFF0B0B0B) : const Color(0xFF333333);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: body,
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    extensions: [c],
    splashFactory: arcade ? NoSplash.splashFactory : InkRipple.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    textTheme: textTheme,
    iconTheme: IconThemeData(color: c.text),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: link,
      selectionColor: (arcade || light ? link : c.primary).withValues(
        alpha: .35,
      ),
      selectionHandleColor: link,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: arcade ? h(12) : h(22, spacing: .3),
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(c.radius),
        side: BorderSide(color: c.border),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: arcade
          ? (light ? const Color(0xFFC9BFFF) : const Color(0xFF3A2A78))
          : c.border,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: arcade || light ? c.well : c.surface2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: b(arcade ? 20 : 15).copyWith(color: c.muted),
      labelStyle: b(arcade ? 20 : 15).copyWith(color: c.muted),
      errorMaxLines: 3,
      border: OutlineInputBorder(borderRadius: r, borderSide: inputEdge),
      enabledBorder: OutlineInputBorder(borderRadius: r, borderSide: inputEdge),
      focusedBorder: OutlineInputBorder(
        borderRadius: r,
        borderSide: BorderSide(color: link, width: light ? 3 : 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
        textStyle: WidgetStatePropertyAll(buttonText),
        shape: filledShape(null),
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.surface2 : c.primary,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.muted : c.primaryInk,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: c.text,
        backgroundColor: arcade ? c.surface : Colors.transparent,
        side: BorderSide(
          color: arcade ? Colors.transparent : outlineEdge,
          width: arcade || !light ? 1 : 1.5,
        ),
        textStyle: arcade ? _plain(h(9, height: 1.4)) : b(14, FontWeight.w700),
        shape: arcade
            ? const PixelBorder(bevel: 0)
            : RoundedRectangleBorder(borderRadius: r),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 44),
        foregroundColor: link,
        textStyle: arcade ? b(21) : b(14, FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: r),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: r),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: c.primaryInk,
      elevation: 0,
      highlightElevation: 0,
      extendedTextStyle: buttonText,
      shape: arcade ? const PixelBorder() : SkewBorder(side: c.fillEdge),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surface2,
      selectedColor: c.primary.withValues(alpha: .2),
      side: BorderSide(color: c.border),
      labelStyle: arcade ? b(19) : b(13, FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: r),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.muted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(c.radius)),
        side: arcade
            ? const BorderSide(color: Color(0xFF000000), width: 3)
            : BorderSide.none,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: arcade
          ? const PixelBorder(bevel: 0, frame: 4)
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      titleTextStyle: arcade ? h(12) : h(24, spacing: .3),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surface2,
      shape: RoundedRectangleBorder(borderRadius: r),
      textStyle: arcade ? b(20) : b(14, FontWeight.w600),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: light
          ? c.text
          : arcade
          ? const Color(0xFF000000)
          : c.surface2,
      contentTextStyle: (arcade ? b(20) : b(14)).copyWith(
        color: light ? c.bg : c.text,
      ),
      actionTextColor: light ? c.primary : link,
      shape: RoundedRectangleBorder(
        borderRadius: r,
        side: BorderSide(
          color: light ? c.primary : (arcade ? c.info : c.primary),
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.muted,
      titleTextStyle: arcade ? b(21) : b(15, FontWeight.w700),
      subtitleTextStyle: (arcade ? b(18) : b(13)).copyWith(color: c.muted),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primaryInk : c.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? (arcade ? LifeColors.pixelGreen : c.primary)
            : c.surface2,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : c.muted,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(arcade ? 0 : 2),
      ),
      side: BorderSide(color: c.muted, width: 2),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? (arcade ? LifeColors.pixelGreen : c.primary)
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(Color(0xFF000000)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: c.primary,
        selectedForegroundColor: c.primaryInk,
        // Light: unselected segments in ink (lime text would not read).
        foregroundColor: light ? c.text : null,
        side: BorderSide(color: arcade ? c.muted : outlineEdge),
        shape: RoundedRectangleBorder(borderRadius: r),
        textStyle: arcade ? b(19) : b(13, FontWeight.w700),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: arcade ? b(20) : b(14, FontWeight.w600),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.text,
      unselectedLabelColor: c.muted,
      indicatorColor: light
          ? (arcade ? LifeColors.pixelPink : c.text)
          : (arcade ? LifeColors.pixelYellow : c.primary),
      dividerColor: Colors.transparent,
      labelStyle: arcade ? _plain(h(9)) : b(14, FontWeight.w900),
      unselectedLabelStyle: arcade ? _plain(h(9)) : b(14, FontWeight.w700),
      tabAlignment: TabAlignment.start,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: link,
      linearTrackColor: c.surface2,
    ),
  );
}

/// A display style without the light heading shadow (buttons, labels).
TextStyle _plain(TextStyle s) => s.shadows == null
    ? s
    : TextStyle(
        fontFamily: s.fontFamily,
        fontSize: s.fontSize,
        fontWeight: s.fontWeight,
        color: s.color,
        letterSpacing: s.letterSpacing,
        height: s.height,
      );
