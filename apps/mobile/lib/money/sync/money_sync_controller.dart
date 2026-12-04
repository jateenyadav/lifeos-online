import 'dart:async';

import 'package:flutter/widgets.dart';

import 'money_sync.dart';

/// When Money sync runs (docs/MONEY_SYNC.md §5): on open and resume, every
/// 90 s while open, when the app goes to the background and 3 s after a
/// change in the Money tables. Only while signed in (this lives inside the
/// signed-in home screen) and switched on.
class MoneySyncController extends ChangeNotifier with WidgetsBindingObserver {
  MoneySyncController({
    required this.sync,
    this.accountId,
    this.localChanges,
    this.afterPull,
    this.every = const Duration(seconds: 90),
    this.debounce = const Duration(seconds: 3),
    this.observeLifecycle = true,
  }) {
    sync.addListener(notifyListeners);
  }

  final MoneySync sync;
  final String? accountId;

  /// Fires when a synced SpendSense table changes.
  final Stream<void>? localChanges;

  /// Runs after a sync that changed Money rows (Drive sync with push, so
  /// the SpendSense app gets the web edits quickly).
  final Future<void> Function()? afterPull;
  final Duration every;
  final Duration debounce;
  final bool observeLifecycle;

  Timer? _periodic;
  Timer? _debounced;
  StreamSubscription<void>? _sub;
  bool _started = false;
  bool _disposed = false;

  bool get enabled => sync.enabled;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await sync.load(accountId: accountId);
    if (_disposed) return;
    if (observeLifecycle) WidgetsBinding.instance.addObserver(this);
    _sub = localChanges?.listen((_) => _schedule());
    _startTimer();
    unawaited(run());
  }

  void _startTimer() {
    _periodic?.cancel();
    _periodic = Timer.periodic(every, (_) => run());
  }

  void _schedule() {
    if (!sync.enabled || _disposed) return;
    _debounced?.cancel();
    _debounced = Timer(debounce, () => run(localOnly: true));
  }

  /// One sync when switched on; then the Drive sync if rows changed.
  Future<void> run({bool localOnly = false}) async {
    if (_disposed || !sync.enabled) return;
    final changed = await sync.sync(localOnly: localOnly);
    if (changed > 0 && afterPull != null && !_disposed) {
      try {
        await afterPull!();
      } catch (_) {}
    }
  }

  /// Turning on links the phone and uploads everything (first sync).
  Future<void> setEnabled(bool on) async {
    await sync.setEnabled(on);
    if (on) unawaited(run());
  }

  Future<void> setPhotos(bool on) async {
    await sync.setPhotos(on);
    if (on) unawaited(run());
  }

  /// Throws [ApiException] when the server could not delete its copy.
  Future<void> stopAndDelete() => sync.stopAndDelete();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startTimer();
      unawaited(run());
    } else if (state == AppLifecycleState.paused) {
      _periodic?.cancel();
      _debounced?.cancel();
      unawaited(run(localOnly: true));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _periodic?.cancel();
    _debounced?.cancel();
    _sub?.cancel();
    if (observeLifecycle) WidgetsBinding.instance.removeObserver(this);
    sync.removeListener(notifyListeners);
    sync.dispose();
    super.dispose();
  }
}
