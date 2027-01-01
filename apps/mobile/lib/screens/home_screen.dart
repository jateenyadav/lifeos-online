import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_controller.dart';
import '../gym/gym_controller.dart';
import '../gym/ui/gym_space.dart';
import '../home_widgets/home_widgets.dart';
import '../money/money_space.dart';
import '../money/money_tabs.dart';
import '../money/sync/money_photos.dart';
import '../money/sync/money_sync.dart';
import '../money/sync/money_sync_api.dart';
import '../money/sync/money_sync_card.dart';
import '../money/sync/money_sync_controller.dart';
import '../money/sync/money_sync_state.dart';
import '../spendsense/core/format.dart' show startOfMonth;
import '../spendsense/providers.dart';
import '../spendsense/services/drive_backup.dart' show DriveBackupService;
import '../theme/theme_controller.dart';
import '../theme/tokens.dart';
import '../widgets/glass_nav.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import '../workspaces/habits_space.dart';
import '../workspaces/notes_space.dart';
import '../workspaces/personal_ai_space.dart';
import '../workspaces/shared.dart';
import '../workspaces/today_space.dart';
import '../workspaces/workspace_controller.dart';
import 'delete_account_dialog.dart';
import 'more_space.dart';

const navLabels = ['Today', 'Money', 'Notes', 'Habits', 'Gym', 'More'];
const moneyTab = 1;
const gymTab = 4;
const moreTab = 5;

const _lifeItems = [
  NavItem(
    Icons.wb_sunny_outlined,
    Icons.wb_sunny_rounded,
    'Today',
    LifeColors.today,
  ),
  NavItem(
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet_rounded,
    'Money',
    LifeColors.money,
  ),
  NavItem(
    Icons.edit_note_outlined,
    Icons.edit_note_rounded,
    'Notes',
    LifeColors.notes,
  ),
  NavItem(
    Icons.favorite_border_rounded,
    Icons.favorite_rounded,
    'Habits',
    LifeColors.workouts,
  ),
  NavItem(
    Icons.fitness_center_outlined,
    Icons.fitness_center_rounded,
    'Gym',
    LifeColors.gym,
  ),
  NavItem(
    Icons.grid_view_outlined,
    Icons.grid_view_rounded,
    'More',
    LifeColors.routines,
  ),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller, this.theme});
  final AuthController controller;
  final ThemeController? theme;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final WorkspaceController _store;
  late final ThemeController _theme =
      widget.theme ?? ThemeController(MemoryPreferenceStore());
  final _moneyNav = MoneyNav();
  final _moneyVisible = ValueNotifier<bool>(false);
  int _selected = 0;

  /// The LifeOS tab to go back to from Money.
  int _lastLife = 0;
  bool _moneyStarted = false;
  bool _aiAvailable = false;
  late final GymController _gym;
  MoneySyncController? _moneySync;

  AuthController get auth => widget.controller;

  @override
  void initState() {
    super.initState();
    _store = WorkspaceController(auth);
    _store.load();
    _gym = _makeGym();
    _gym.start();
    _gym.openRequest.addListener(_gymOpen);
    _gym.moneyShare.addListener(_moneyShared);
    _gym.widgetOpen.addListener(_widgetOpen);
    _moneySync = _makeMoneySync();
    _moneySync?.start();
    WidgetsBinding.instance.addObserver(this);
    _loadAiStatus();
    WidgetsBinding.instance.addPostFrameCallback((_) => _claimBack());
  }

  /// The Gym space: local database, server sync, Drive backup (Money's
  /// Google sign-in), Health Connect.
  GymController _makeGym() {
    DriveBackupService? drive;
    try {
      drive = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(driveBackupProvider);
    } catch (_) {}
    return GymController(
      accountId: auth.account?.id,
      transport: (body) => auth.gymRequest('/sync', method: 'POST', body: body),
      driveService: drive,
    );
  }

  /// Money sync with the LifeOS server (docs/MONEY_SYNC.md §5). Null when
  /// the app runs without its state database (tests, quick-add).
  MoneySyncController? _makeMoneySync() {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final db = container.read(dbProvider);
      final state = container.read(moneySyncStateProvider);
      DriveBackupService? drive;
      try {
        drive = container.read(driveBackupProvider);
      } catch (_) {}
      return MoneySyncController(
        sync: MoneySync(
          db: db,
          state: state,
          api: HttpMoneySyncApi(auth),
          photos: MoneyPhotos.device(),
        ),
        accountId: auth.account?.id,
        localChanges: db
            .tableUpdates(TableUpdateQuery.onAllTables(db.uidTables))
            .map((_) {}),
        afterPull: drive == null ? null : () => drive!.syncNow(push: true),
      );
    } catch (_) {
      return null;
    }
  }

  /// A Gym reminder tap / Health Connect link opens the Gym space.
  void _gymOpen() {
    if (_gym.openRequest.value != null && _selected != gymTab) {
      _select(gymTab);
    }
  }

  /// "Share → LifeOS" with a payment screenshot: open Money, which starts
  /// SpendSense (first visit) and shows its screenshot reader.
  void _moneyShared() {
    if (mounted && _selected != moneyTab) _select(moneyTab);
  }

  /// A home-screen widget was tapped: open what it asked for.
  void _widgetOpen() {
    final action = WidgetAction.parse(_gym.widgetOpen.value);
    if (action == null || !mounted) return;
    _gym.widgetOpen.value = null;
    // Close anything pushed on top (an editor, the AI screen) first.
    Navigator.of(context).popUntil((route) => route.isFirst);
    switch (action) {
      case WidgetAction.today:
        _select(0);
      case WidgetAction.habits:
        _select(3);
      case WidgetAction.money:
        _openMoney();
      case WidgetAction.payment:
        _openMoney('/txn/new');
      case WidgetAction.scan:
        _openMoney('/import/screenshot');
      case WidgetAction.gym:
      case WidgetAction.gymStart:
        _select(gymTab);
      case WidgetAction.note:
        _select(0);
        openEditor(context, _store, 'notes');
      case WidgetAction.usual:
        _select(0);
        openEditor(context, _store, 'routines');
      case WidgetAction.workout:
        _openWorkout();
    }
  }

  /// Gym → Workout: start a workout, pick exercises, or add one from the
  /// watch.
  void _openWorkout() {
    _gym.openRequest.value = GymSpace.workoutOpen;
    _select(gymTab);
  }

  /// Home always handles Android back itself ([_back]). Flutter skips this
  /// signal when Home appears before the app is fully started (and the Money
  /// space must not turn it off), so say it explicitly.
  void _claimBack() {
    if (mounted) SystemNavigator.setFrameworkHandlesBack(true);
  }

  Future<void> _loadAiStatus() async {
    try {
      final status = await auth.aiRequest('/status');
      final lifeos = status['lifeos'];
      if (mounted) {
        setState(
          () => _aiAvailable = lifeos is Map && lifeos['available'] == true,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _aiAvailable = false);
    }
  }

  void _select(int index) {
    _claimBack();
    // Tapping Money again goes back to Money's first screen.
    if (index == moneyTab && _selected == moneyTab) {
      for (var i = 0; i < 20 && _moneyNav.canPop; i++) {
        _moneyNav.pop();
      }
      _moneyNav.go(0, first: true);
      return;
    }
    if (index == _selected) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (index != moneyTab) _lastLife = index;
      _selected = index;
      if (index == moneyTab) _moneyStarted = true;
    });
    _moneyVisible.value = index == moneyTab;
  }

  /// Opens Money and then one of its screens (from More / Today).
  void _openMoney([String? route]) {
    _select(moneyTab);
    if (route == null) return;
    // The Money router exists after its first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _moneyNav.router?.push(route);
      });
    });
  }

  void _openAi() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: PersonalAiSpace(auth: auth),
          ),
        ),
      ),
    ),
  );

  void _refresh() {
    if (mounted && !auth.busy && !_store.loading && !_store.saving) {
      _store.load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      _claimBack();
    }
  }

  @override
  void dispose() {
    _store.dispose();
    _gym.openRequest.removeListener(_gymOpen);
    _gym.moneyShare.removeListener(_moneyShared);
    _gym.widgetOpen.removeListener(_widgetOpen);
    _gym.dispose();
    _moneySync?.dispose();
    _moneyNav.dispose();
    _moneyVisible.dispose();
    WidgetsBinding.instance.removeObserver(this);
    // Back to the sign-in screen: let Android handle back again.
    SystemNavigator.setFrameworkHandlesBack(false);
    super.dispose();
  }

  /// Back: close the open Money screen, then leave Money, then go to Today,
  /// then leave the app.
  void _back() {
    if (_selected == moneyTab && _moneyNav.canPop) {
      _moneyNav.pop();
    } else if (_selected == moneyTab) {
      _select(_lastLife);
    } else if (_selected != 0) {
      _select(0);
    } else {
      SystemNavigator.pop();
    }
  }

  void _today(TodayAction action) {
    switch (action) {
      case TodayAction.note:
        openEditor(context, _store, 'notes');
      case TodayAction.routine:
        openEditor(context, _store, 'routines');
      case TodayAction.workout:
        _openWorkout();
      case TodayAction.payment:
        _openMoney('/txn/new');
      case TodayAction.ai:
        _openAi();
      case TodayAction.money:
        _openMoney();
      case TodayAction.notes:
        _select(2);
      case TodayAction.habits:
        _select(3);
      case TodayAction.gym:
        _select(gymTab);
    }
  }

  Future<void> _deleteAccount() async {
    if (auth.busy) return;
    if (_store.saving) {
      snack(context, 'Wait for your current save to finish.');
      return;
    }
    final account = auth.account;
    if (account == null) return;
    final password = await showDialog<String>(
      context: context,
      builder: (_) => DeleteAccountDialog(account: account),
    );
    if (!mounted || password == null || auth.account?.id != account.id) return;
    await auth.deleteAccount(
      password: account.provider == 'google' ? null : password,
    );
  }

  Widget? _fab() => switch (_selected) {
    2 => FloatingActionButton.extended(
      key: const Key('fab_note'),
      onPressed: () => openEditor(context, _store, 'notes'),
      icon: const Icon(Icons.add),
      label: const Text('Note'),
    ),
    3 => FloatingActionButton.extended(
      key: const Key('fab_habit'),
      onPressed: () => openEditor(context, _store, 'routines'),
      icon: const Icon(Icons.add),
      label: const Text('Routine'),
    ),
    _ => null,
  };

  Widget _lifePage() {
    final account = auth.account!;
    if (_selected == gymTab) {
      return KeyedSubtree(
        key: const ValueKey('page-gym'),
        child: GymSpace(gym: _gym),
      );
    }
    final content = _selected == moreTab
        ? MoreSpace(
            account: account,
            theme: _theme,
            aiAvailable: _aiAvailable,
            busy: auth.busy,
            onOpenAi: _openAi,
            onOpenMoney: _openMoney,
            onSignOut: auth.logout,
            onDeleteAccount: _deleteAccount,
            moneySync: _moneySync == null
                ? null
                : MoneySyncCard(controller: _moneySync!),
          )
        : _store.loading
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 90),
            child: Center(child: CircularProgressIndicator()),
          )
        : !_store.loaded
        ? const SpaceEmpty(
            title: 'Your saved spaces could not load.',
            detail:
                'Use Retry loading. Your saved entries have not been changed.',
          )
        : switch (_selected) {
            0 => AnimatedBuilder(
              animation: _theme,
              builder: (context, _) => Consumer(
                builder: (context, ref, _) => TodaySpace(
                  store: _store,
                  money: _moneySnapshot(ref),
                  gym: _gym,
                  name: account.name,
                  onAction: _today,
                  aiAvailable: _aiAvailable,
                  lumiEnabled: _theme.lumiEnabled,
                  avatarPair: _theme.avatarPair,
                ),
              ),
            ),
            2 => NotesSpace(store: _store),
            _ => HabitsSpace(store: _store),
          };
    return SingleChildScrollView(
      key: ValueKey('page-$_selected'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (auth.error != null || _store.error != null)
                Banner2(
                  text: auth.error ?? _store.error!,
                  tone: context.lc.danger,
                  icon: Icons.error_outline,
                  action: _store.loading ? null : 'Retry loading',
                  onAction: _store.saving ? null : _store.load,
                ),
              if (_store.notice != null)
                Banner2(
                  text: _store.notice!,
                  tone: context.lc.primary,
                  icon: Icons.check_circle_outline,
                ),
              content,
            ],
          ),
        ),
      ),
    );
  }

  /// This month's spending from the Money space, for Today.
  MoneySnapshot? _moneySnapshot(WidgetRef ref) {
    final month = ref.watch(monthDataProvider(startOfMonth(DateTime.now())));
    final review = ref.watch(reviewCountProvider).valueOrNull ?? 0;
    final data = month.valueOrNull;
    if (data == null) return null;
    return MoneySnapshot(
      spentPaise: data.totals.expensePaise - data.totals.refundPaise,
      reviewCount: review,
    );
  }

  /// One bottom bar everywhere, Money included (Money's own sections are
  /// tabs at the top of the Money space, [MoneyTabs]).
  Widget _nav() => GlassNavBar(
    key: const Key('main_nav'),
    items: _lifeItems,
    selected: _selected,
    onTap: auth.busy ? null : _select,
  );

  @override
  Widget build(BuildContext context) {
    final reduce = context.reduceMotion;
    final classic = context.lc.classic;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navSpace = GlassNavBar.height + (classic ? 16 : 0) + bottomInset;
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Beast Mode / Level Up switch pages quickly (<= 220 ms).
    final enter = classic ? Motion.enter : const Duration(milliseconds: 200);
    final exit = classic ? Motion.exit : const Duration(milliseconds: 140);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        floatingActionButton: _selected == moneyTab
            ? null
            : Padding(
                padding: EdgeInsets.only(bottom: GlassNavBar.height),
                child: _fab(),
              ),
        bottomNavigationBar: context.lc.classic
            ? Padding(
                padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + bottomInset),
                child: _nav(),
              )
            // Beast Mode / Level Up: a flat bar along the bottom edge.
            : ColoredBox(
                color: !context.lc.dark
                    ? context.lc.surface
                    : context.lc.arcade
                    ? Colors.black
                    : context.lc.bg,
                child: Padding(
                  padding: EdgeInsets.only(bottom: bottomInset),
                  child: _nav(),
                ),
              ),
        body: AuroraBackground(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Keeps the phone's home-screen widgets up to date.
              HomeWidgetsPublisher(store: _store, gym: _gym),
              // LifeOS spaces.
              Offstage(
                offstage: _selected == moneyTab,
                child: TickerMode(
                  enabled: _selected != moneyTab,
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        if (auth.busy)
                          const LinearProgressIndicator(minHeight: 3),
                        Expanded(
                          child: AnimatedBuilder(
                            animation: Listenable.merge([_store, auth]),
                            builder: (context, _) => AnimatedSwitcher(
                              duration: reduce ? Duration.zero : enter,
                              reverseDuration: reduce ? Duration.zero : exit,
                              transitionBuilder: (child, a) => FadeTransition(
                                opacity: a,
                                child: ScaleTransition(
                                  scale: Tween(begin: .97, end: 1.0).animate(a),
                                  child: child,
                                ),
                              ),
                              child: _selected == moneyTab
                                  ? const SizedBox.shrink()
                                  : _lifePage(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Money (SpendSense), started on first visit and kept alive.
              if (_moneyStarted)
                Offstage(
                  offstage: _selected != moneyTab,
                  child: TickerMode(
                    enabled: _selected == moneyTab,
                    child: Padding(
                      // The keyboard covers the nav bar: give Money the whole
                      // space above the keyboard (else forms lose a nav bar's
                      // height and fields scroll out of sight).
                      padding: EdgeInsets.only(
                        bottom: keyboardUp ? 0 : navSpace,
                      ),
                      // Read the screen info from inside the Scaffold body,
                      // where the keyboard is already made room for. The
                      // outer context still carries the keyboard height, and
                      // SpendSense's screens would subtract it a second time
                      // (forms went blank under their first fields).
                      child: Builder(
                        builder: (body) => AnimatedBuilder(
                          animation: _moneyNav,
                          builder: (context, money) {
                            // The tabs show on Money's five main screens, not
                            // over a form or detail screen.
                            final tabs = _moneyNav.ready && !_moneyNav.canPop;
                            final screen = MediaQuery.of(body);
                            // Money keeps its full backdrop; its screens start
                            // below the tabs, which float over the top.
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                MediaQuery(
                                  data: screen.copyWith(
                                    padding: screen.padding.copyWith(
                                      bottom: 0,
                                      top:
                                          screen.padding.top +
                                          (tabs ? MoneyTabs.height : 0),
                                    ),
                                    viewPadding: screen.viewPadding.copyWith(
                                      bottom: 0,
                                    ),
                                  ),
                                  child: money!,
                                ),
                                if (tabs)
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: SafeArea(
                                      bottom: false,
                                      child: MoneyTabs(nav: _moneyNav),
                                    ),
                                  ),
                              ],
                            );
                          },
                          child: AnimatedBuilder(
                            animation: _theme,
                            builder: (context, _) => MoneySpace(
                              nav: _moneyNav,
                              visible: _moneyVisible,
                              themeMode: _theme.effectiveMode,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
