import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/host_app.dart';
import 'core/theme.dart';
import 'domain/ocr/account_list_parser.dart';
import 'features/accounts/account_import_screen.dart';
import 'features/accounts/account_detail_screen.dart';
import 'features/accounts/account_form_screen.dart';
import 'features/accounts/accounts_screen.dart';
import 'features/analytics/analytics_screen.dart';
import 'features/analytics/spending_screen.dart';
import 'features/home/home_screen.dart';
import 'features/import/screenshot_import_screen.dart';
import 'features/khata/contact_screen.dart';
import 'features/cards/card_widgets.dart';
import 'features/khata/khata_bulk_import_screen.dart';
import 'features/khata/khata_import_screen.dart';
import 'features/khata/khata_screen.dart';
import 'features/lock/lock_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/quick_add/quick_add_screen.dart';
import 'features/settings/budgets_screen.dart';
import 'features/settings/categories_screen.dart';
import 'features/settings/drive_backup_screen.dart';
import 'features/settings/merchants_screen.dart';
import 'features/settings/permissions_screen.dart';
import 'features/settings/review_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/shell.dart';
import 'features/transactions/txn_detail_screen.dart';
import 'features/reimburse/reimburse_screen.dart';
import 'features/transactions/txn_form_screen.dart';
import 'features/transactions/transactions_screen.dart';
import 'data/repos/settings_repo.dart';
import 'providers.dart';
import 'services/app_lock.dart';
import 'services/drive_backup.dart';

/// Builds the bar around the five main tabs. LifeOS passes its own.
typedef ShellBuilder = Widget Function(BuildContext context, StatefulNavigationShell shell);

GoRouter buildRouter({String initialLocation = '/home', ShellBuilder? shellBuilder}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => shellBuilder?.call(context, shell) ?? AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/transactions', builder: (_, _) => const TransactionsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/accounts', builder: (_, _) => const AccountsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/khata', builder: (_, _) => const KhataScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/analytics', builder: (_, _) => const AnalyticsScreen())],
          ),
        ],
      ),
      GoRoute(path: '/quick-add', builder: (_, _) => const QuickAddScreen()),
      GoRoute(
        path: '/txn/new',
        builder: (_, s) => TxnFormScreen(initialAccountId: int.tryParse(s.uri.queryParameters['account'] ?? '')),
      ),
      GoRoute(
        path: '/txn/:id',
        builder: (_, s) => TxnDetailScreen(id: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/txn/:id/edit',
        builder: (_, s) => TxnFormScreen(editId: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(path: '/accounts/new', builder: (_, _) => const AccountFormScreen()),
      GoRoute(
        path: '/accounts/import',
        builder: (_, st) =>
            AccountImportScreen(initial: st.extra is List<FoundAccount> ? st.extra as List<FoundAccount> : null),
      ),
      GoRoute(
        path: '/accounts/:id',
        builder: (_, s) => AccountDetailScreen(id: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/accounts/:id/edit',
        builder: (_, s) => AccountFormScreen(editId: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(path: '/khata/import-all', builder: (_, _) => const KhataBulkImportScreen()),
      GoRoute(path: '/khata/left', builder: (_, _) => const LeftPaymentsScreen()),
      GoRoute(path: '/reimbursements', builder: (_, _) => const ReimbursementsScreen()),
      GoRoute(
        path: '/khata/:id',
        builder: (_, s) => ContactScreen(id: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/khata/:id/import',
        builder: (_, s) => KhataImportScreen(contactId: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/import/screenshot',
        builder: (_, state) =>
            ScreenshotImportScreen(initialPaths: state.extra is List<String> ? state.extra as List<String> : null),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/settings/permissions', builder: (_, _) => const PermissionsScreen()),
      GoRoute(path: '/settings/categories', builder: (_, _) => const CategoriesScreen()),
      GoRoute(path: '/settings/merchants', builder: (_, _) => const MerchantsScreen()),
      GoRoute(path: '/settings/budgets', builder: (_, _) => const BudgetsScreen()),
      GoRoute(path: '/settings/drive', builder: (_, _) => const DriveBackupScreen()),
      GoRoute(path: '/review', builder: (_, _) => const ReviewScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/spending', builder: (_, _) => const SpendingScreen()),
      GoRoute(
        path: '/spending/category/:id',
        builder: (_, s) => CategorySpendScreen(categoryId: categoryFromRouteId(s.pathParameters['id'])),
      ),
      GoRoute(path: '/subscriptions', builder: (_, _) => const SubscriptionsScreen()),
    ],
  );
}

class SpendSenseApp extends ConsumerStatefulWidget {
  final String initialLocation;

  /// Show the first-run Google sign-in screen on a brand-new install.
  final bool showWelcome;

  /// Set when running inside another app (LifeOS): its own tab bar and theme.
  final ShellBuilder? shellBuilder;
  final ThemeData? theme;
  final ThemeData? darkTheme;
  final ThemeMode? themeMode;

  /// Called with the router once it exists (LifeOS uses it for the back button).
  final void Function(GoRouter router)? onRouter;

  /// False while the host shows another tab: the fingerprint prompt waits.
  final ValueListenable<bool>? visible;

  /// A host app that owns the back button returns true here so this app
  /// never tells Android "back is not handled" (that would close the host).
  final NotificationListenerCallback<NavigationNotification>? onNavigationNotification;
  const SpendSenseApp({
    super.key,
    this.initialLocation = '/home',
    this.showWelcome = true,
    this.shellBuilder,
    this.theme,
    this.darkTheme,
    this.themeMode,
    this.onRouter,
    this.visible,
    this.onNavigationNotification,
  });

  @override
  ConsumerState<SpendSenseApp> createState() => _SpendSenseAppState();
}

class _SpendSenseAppState extends ConsumerState<SpendSenseApp> with WidgetsBindingObserver {
  late final GoRouter _router = buildRouter(initialLocation: widget.initialLocation, shellBuilder: widget.shellBuilder);
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<void>? _sharedSub;
  Timer? _syncTimer;

  // App lock: null = settings not read yet (cover the screen, show nothing).
  bool? _locked;
  bool _authing = false;
  DateTime? _awaySince;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.onRouter?.call(_router);
    widget.visible?.addListener(_visibleChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(eventPumpProvider).start();
      _sharedSub = ref.read(nativeBridgeProvider).sharedImagesAvailable.listen((_) => _openShared());
      _openShared();
      _syncThenBackup();
      _startSyncTimer();
      _maybeWelcome();
      // Balances follow the latest "Avl Bal" from the bank's SMS.
      unawaited(ref.read(balanceRepoProvider).autoMatchAll().catchError((_) => 0));
    });
  }

  /// Brand-new install: offer Google sign-in, which restores the last backup.
  Future<void> _maybeWelcome() async {
    if (!widget.showWelcome) return;
    try {
      if (await shouldShowWelcome(ref) && mounted) _router.go('/welcome');
    } catch (_) {
      // Never block the app on the welcome check.
    }
  }

  /// "Share → SpendSense" with payment screenshots opens the reader directly.
  Future<void> _openShared() async {
    final paths = await ref.read(nativeBridgeProvider).takeSharedImages();
    if (paths.isEmpty || !mounted) return;
    unawaited(_router.push('/import/screenshot', extra: paths));
  }

  @override
  void dispose() {
    _sharedSub?.cancel();
    _syncTimer?.cancel();
    widget.visible?.removeListener(_visibleChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// While the app is open, check every 90 s for what the other app saved.
  void _startSyncTimer() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 90), (_) => _sync());
  }

  /// Pull first (so a daily backup never hides the other app's newer data),
  /// then the scheduled backup.
  Future<void> _syncThenBackup() async {
    final r = await _sync();
    if (r?.action == SyncAction.conflict) return;
    await _autoBackup();
  }

  /// Drive sync with the other app / phone. Never shows Google UI.
  Future<SyncResult?> _sync({bool push = false}) async {
    try {
      final r = await ref.read(driveBackupProvider).syncNow(push: push);
      if (!mounted) return r;
      ref.read(syncStateProvider.notifier).state = r;
      if (r.action == SyncAction.pulled) {
        final db = ref.read(dbProvider);
        db.markTablesUpdated(db.allTables);
        ref.invalidate(settingsProvider);
        _messenger.currentState?.showSnackBar(
          SnackBar(content: Text('Synced with ${r.remote?.appLabel ?? 'Drive'} ✓')),
        );
      }
      return r;
    } catch (_) {
      return null;
    }
  }

  bool _lockEnabled() => ref.read(settingsProvider).valueOrNull?[SettingKeys.appLock] == 'true';

  int _lockAfter() =>
      int.tryParse(ref.read(settingsProvider).valueOrNull?[SettingKeys.appLockAfterSec] ?? '') ??
      AppLockPolicy.defaultAfterSec;

  bool get _visible => widget.visible?.value ?? true;

  void _visibleChanged() {
    if (_visible && _locked == true) _unlock();
  }

  Future<void> _unlock() async {
    if (_authing || !_visible) return;
    setState(() => _authing = true);
    final ok = await ref.read(deviceAuthProvider).authenticate('Unlock ${HostApp.current.name}');
    if (!mounted) return;
    setState(() {
      _authing = false;
      if (ok) _locked = false;
    });
  }

  void _lockNow() {
    setState(() => _locked = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The fingerprint prompt itself pauses the app on some phones: ignore that.
    if (!_authing) {
      if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
        _awaySince ??= DateTime.now();
      } else if (state == AppLifecycleState.resumed) {
        final away = _awaySince;
        _awaySince = null;
        if (_locked == false &&
            AppLockPolicy.shouldLock(
              enabled: _lockEnabled(),
              awaySince: away,
              now: DateTime.now(),
              afterSec: _lockAfter(),
            )) {
          _lockNow();
        }
      }
    }
    if (state == AppLifecycleState.resumed) {
      // The Quick Settings tile's QuickAddActivity writes through a separate
      // engine/connection; force every live query to re-read.
      final db = ref.read(dbProvider);
      db.markTablesUpdated(db.allTables);
      ref.read(eventPumpProvider).pump();
      ref.invalidate(permissionStatusProvider);
      _openShared();
      _syncThenBackup();
      _startSyncTimer();
    } else if (state == AppLifecycleState.paused) {
      _syncTimer?.cancel();
      ref.read(eventPumpProvider).syncNativeConfig();
      // Upload this phone's changes so the other app picks them up.
      _sync(push: true);
    }
  }

  /// Silent Google Drive backup when one is due (daily/weekly). Never shows
  /// UI; results/errors are visible in Settings → Google Drive backup.
  Future<void> _autoBackup() async {
    try {
      await ref.read(driveBackupProvider).runIfDue();
    } catch (_) {
      // Recorded by the service; nothing to show here.
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: HostApp.current.name,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      onNavigationNotification: widget.onNavigationNotification,
      theme: widget.theme ?? AppTheme.light(),
      darkTheme: widget.darkTheme ?? AppTheme.dark(),
      themeMode: widget.themeMode ?? ref.watch(themeModeProvider),
      routerConfig: _router,
      builder: (context, child) {
        final settings = ref.watch(settingsProvider);
        if (_locked == null) {
          if (settings.hasValue) {
            // First read of the settings decides whether we start locked.
            final on = settings.value![SettingKeys.appLock] == 'true';
            _locked = on;
            if (on) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
          } else if (settings.hasError) {
            _locked = false;
          }
        }
        return Stack(
          children: [
            // While locked the app is not drawn and screen readers cannot read it.
            if (child != null) Offstage(offstage: _locked != false, child: child),
            if (_locked != false)
              Positioned.fill(
                child: _locked == null
                    ? ColoredBox(color: Theme.of(context).scaffoldBackgroundColor)
                    : LockScreen(onUnlock: _unlock, busy: _authing),
              ),
          ],
        );
      },
    );
  }
}
