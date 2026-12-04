import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth/auth_api.dart';
import 'auth/auth_controller.dart';
import 'auth/google_identity.dart';
import 'auth/token_store.dart';
import 'gym/gym_controller.dart';
import 'config.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'theme/tokens.dart';
import 'money/money_palette.dart';
import 'spendsense/app.dart';
import 'spendsense/core/host_app.dart';
import 'spendsense/core/theme.dart';
import 'spendsense/data/db/database.dart';
import 'spendsense/providers.dart';
import 'spendsense/services/drive_backup.dart';

/// Wires the SpendSense code in lib/spendsense to LifeOS.
void configureMoney() {
  HostApp.current = HostApp.lifeOs;
  AppTheme.palette = lifeOsMoneyPalette;
  // One Google plugin set-up for LifeOS sign-in and Drive backup.
  GoogleDriveAuth.initializer = GoogleSignInOnce.ensure;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureMoney();
  // Gym: drift file, Health Connect and the "lifeos/gym" native channel.
  GymEnv.useDevice();
  final db = AppDatabase.openDefault();
  // Quick Settings tile opens just the quick-add screen.
  if (PlatformDispatcher.instance.defaultRouteName == '/quick-add') {
    runApp(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const SpendSenseApp(
          initialLocation: '/quick-add',
          showWelcome: false,
        ),
      ),
    );
    return;
  }
  await AppConfig.loadNativeGoogleSettings();
  final theme = ThemeController(SecurePreferenceStore());
  await theme.load();
  final controller = AuthController(
    api: AuthApi(baseUrl: AppConfig.apiBaseUrl),
    tokenStore: SecureTokenStore(),
    google: NativeGoogleIdentity(),
  );
  controller.restoreSession();
  runApp(
    ProviderScope(
      overrides: [dbProvider.overrideWithValue(db)],
      child: LifeOsApp(controller: controller, theme: theme),
    ),
  );
}

class LifeOsApp extends StatefulWidget {
  const LifeOsApp({super.key, required this.controller, this.theme});
  final AuthController controller;
  final ThemeController? theme;
  @override
  State<LifeOsApp> createState() => _LifeOsAppState();
}

class _LifeOsAppState extends State<LifeOsApp> {
  late final ThemeController _theme =
      widget.theme ?? ThemeController(MemoryPreferenceStore());
  static final _light = buildTheme(Brightness.light);
  static final _dark = buildTheme(Brightness.dark);
  static final _looks = <Look, ThemeData>{};

  /// Beast Mode / Level Up: one dark theme each, built once.
  static ThemeData _lookTheme(Look look) =>
      _looks[look] ??= buildTheme(Brightness.dark, look);

  /// The look on screen. A look change swaps the theme at once: the looks
  /// use different fonts and shapes, which do not blend.
  Look? _shownLook;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _theme,
    builder: (context, _) {
      final lookChanged = _shownLook != null && _shownLook != _theme.look;
      _shownLook = _theme.look;
      return MaterialApp(
        title: 'LifeOS',
        debugShowCheckedModeBanner: false,
        themeAnimationDuration: lookChanged
            ? Duration.zero
            : kThemeAnimationDuration,
        theme: _theme.look.darkOnly ? _lookTheme(_theme.look) : _light,
        darkTheme: _theme.look.darkOnly ? _lookTheme(_theme.look) : _dark,
        themeMode: _theme.effectiveMode,
        home: AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) => widget.controller.account == null
              ? LoginScreen(controller: widget.controller)
              : HomeScreen(
                  key: ValueKey(widget.controller.account!.id),
                  controller: widget.controller,
                  theme: _theme,
                ),
        ),
      );
    },
  );
}
