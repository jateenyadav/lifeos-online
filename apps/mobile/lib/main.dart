import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth/auth_api.dart';
import 'auth/auth_controller.dart';
import 'auth/google_identity.dart';
import 'auth/token_store.dart';
import 'gym/gym_controller.dart';
import 'home_widgets/home_widgets.dart';
import 'config.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'theme/tokens.dart';
import 'money/money_palette.dart';
import 'money/sync/money_sync_state.dart';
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
  // Money sync bookkeeping (never part of a backup, docs/MONEY_SYNC.md §5).
  final moneySyncState = MoneySyncState.openDefault();
  await AppConfig.loadNativeGoogleSettings();
  final theme = ThemeController(SecurePreferenceStore());
  await theme.load();
  final controller = AuthController(
    api: AuthApi(baseUrl: AppConfig.apiBaseUrl),
    tokenStore: SecureTokenStore(),
    google: NativeGoogleIdentity(),
  );
  controller.restoreSession();
  // Signed out: the home-screen widgets stop showing this account's data.
  var signedIn = false;
  controller.addListener(() {
    final now = controller.account != null;
    if (signedIn && !now) homeWidgetsChannel.clear();
    signedIn = now;
  });
  runApp(
    ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(db),
        moneySyncStateProvider.overrideWithValue(moneySyncState),
      ],
      child: LifeOsApp(controller: controller, theme: theme),
    ),
  );
}

/// Status-bar icons only (the navigation bar is left to the system).
SystemUiOverlayStyle statusBarFor(Brightness ground) => SystemUiOverlayStyle(
  statusBarColor: const Color(0x00000000),
  statusBarIconBrightness: ground == Brightness.dark
      ? Brightness.light
      : Brightness.dark,
  // iOS: the bar's own brightness (light bar = dark icons).
  statusBarBrightness: ground,
);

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
  static final _themes = <(Look, Brightness), ThemeData>{};

  /// One light and one dark theme per look, each built once.
  static ThemeData _lookTheme(Look look, Brightness brightness) =>
      _themes[(look, brightness)] ??= buildTheme(brightness, look);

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
        theme: _lookTheme(_theme.look, Brightness.light),
        darkTheme: _lookTheme(_theme.look, Brightness.dark),
        themeMode: _theme.effectiveMode,
        // Status-bar icons that read on the ground: dark on light, light on
        // dark (pushed screens with an app bar set their own).
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: statusBarFor(Theme.of(context).brightness),
          child: child ?? const SizedBox.shrink(),
        ),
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
