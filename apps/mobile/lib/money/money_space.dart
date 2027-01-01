import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../spendsense/app.dart';
import '../spendsense/core/theme.dart';

/// The Money space: the whole SpendSense app (Google sign-in + restore,
/// fingerprint lock, Drive backup and sync, SMS / notification capture,
/// Khata, cards, analytics) running inside LifeOS.
///
/// SpendSense's own bottom bar is replaced: LifeOS's floating nav shows the
/// five money sections while this space is open ([MoneyNav]).
class MoneySpace extends StatelessWidget {
  const MoneySpace({
    super.key,
    required this.nav,
    required this.visible,
    this.themeMode,
  });
  final MoneyNav nav;
  final ValueListenable<bool> visible;
  final ThemeMode? themeMode;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // Dark status-bar icons on the light ground, light ones on dark.
    value: Theme.of(context).brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark,
    child: _app(),
  );

  /// SpendSense's theme with status-bar icons that read on its ground.
  static ThemeData _theme(ThemeData t, SystemUiOverlayStyle bar) =>
      t.copyWith(appBarTheme: t.appBarTheme.copyWith(systemOverlayStyle: bar));

  Widget _app() => SpendSenseApp(
    theme: _theme(AppTheme.light(), SystemUiOverlayStyle.dark),
    darkTheme: _theme(AppTheme.dark(), SystemUiOverlayStyle.light),
    themeMode: themeMode,
    visible: visible,
    onRouter: nav.attachRouter,
    // LifeOS's HomeScreen owns the back button (closes Money screens first).
    onNavigationNotification: (_) => true,
    shellBuilder: (context, shell) {
      nav.attachShell(shell);
      return shell;
    },
  );
}

/// Bridge between SpendSense's router and LifeOS's nav bar / back button.
class MoneyNav extends ChangeNotifier {
  GoRouter? router;
  StatefulNavigationShell? _shell;
  int _index = 0;

  int get index => _index;
  bool get ready => _shell != null;

  static const sections = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Payments'),
    (Icons.account_balance_outlined, Icons.account_balance_rounded, 'Accounts'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Khata'),
    (Icons.insights_outlined, Icons.insights_rounded, 'Insights'),
  ];

  bool _scheduled = false;

  /// Router and shell report changes while building: tell listeners after
  /// the frame, once.
  void _notifyLater() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      notifyListeners();
    });
  }

  void attachRouter(GoRouter r) {
    router = r;
    r.routerDelegate.addListener(_notifyLater);
  }

  void attachShell(StatefulNavigationShell shell) {
    final changed = _shell == null || shell.currentIndex != _index;
    _shell = shell;
    _index = shell.currentIndex;
    if (changed) _notifyLater();
  }

  /// Tapping the current section again goes back to its first screen.
  void go(int i, {bool first = false}) {
    final shell = _shell;
    if (shell == null) return;
    shell.goBranch(i, initialLocation: first || i == shell.currentIndex);
  }

  /// A screen (or sheet) is open above the five sections.
  bool get canPop => router?.canPop() ?? false;

  void pop() => router?.pop();

  @override
  void dispose() {
    router?.routerDelegate.removeListener(_notifyLater);
    super.dispose();
  }
}
