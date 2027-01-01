import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../spendsense/services/drive_backup.dart';
import 'data/catalog.dart';
import 'data/gym_db.dart';
import 'data/gym_store.dart';
import 'data/models.dart';
import 'data/repos.dart';
import 'food/off_client.dart';
import 'health/gym_health.dart';
import 'logic.dart';
import 'sync/gym_backup.dart';
import 'sync/gym_sync.dart';

/// How the app wires the Gym space. main() switches on the real phone
/// layers; tests keep the in-memory defaults.
class GymEnv {
  static GymStorage Function() openStorage = MemoryGymStorage.new;
  static HealthSource Function() healthSource = FakeHealthSource.new;
  static GymNativeApi Function() native = FakeGymNative.new;
  static Future<GymCatalog> Function() loadCatalog = GymCatalog.load;

  /// How often watch data is re-read while the app is open (null = never;
  /// tests). Nothing X writes to Health Connect every few minutes.
  static Duration? liveRefresh;

  /// Pictures saved for offline use live here for a year.
  static BaseCacheManager images = CacheManager(
    Config(
      'lifeos_gym_images',
      stalePeriod: const Duration(days: 365),
      maxNrOfCacheObjects: 3000,
    ),
  );

  /// Real phone layers (drift file, Health Connect, native channel).
  static void useDevice() {
    openStorage = () => DriftGymStorage(GymDatabase.openDefault());
    healthSource = HealthConnectSource.new;
    native = MethodChannelGymNative.new;
    liveRefresh = const Duration(minutes: 1);
  }
}

/// Rest timer after a ticked set (profile.restSeconds), with a buzz.
class RestTimer extends ChangeNotifier {
  RestTimer(this._buzz);
  final Future<void> Function() _buzz;
  DateTime? endsAt;
  int total = 0;
  Timer? _t;

  int get left {
    final e = endsAt;
    if (e == null) return 0;
    final s = (e.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    return s < 0 ? 0 : s;
  }

  bool get active => endsAt != null;

  void start(int seconds) {
    total = seconds;
    endsAt = DateTime.now().add(Duration(seconds: seconds));
    _t?.cancel();
    _t = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (left <= 0) {
        stop();
        _buzz();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void add(int seconds) {
    if (endsAt == null) return;
    endsAt = endsAt!.add(Duration(seconds: seconds));
    total += seconds;
    notifyListeners();
  }

  void stop() {
    _t?.cancel();
    _t = null;
    endsAt = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }
}

/// Everything the Gym screens use: records, sync, Drive backup, health
/// data, reminders and the rest timer.
class GymController extends ChangeNotifier with WidgetsBindingObserver {
  GymController({
    GymStorage? storage,
    GymTransport? transport,
    this.driveService,
    HealthSource? healthSource,
    GymNativeApi? native,
    this.accountId,
    DateTime Function()? clock,
    OpenFoodFactsClient? foodFacts,
    this.backupIterations = 150000,
    this.syncDelay = const Duration(seconds: 4),
    this.catalog,
  }) : clock = clock ?? DateTime.now,
       native = native ?? GymEnv.native(),
       healthSource = healthSource ?? GymEnv.healthSource(),
       foodFacts = foodFacts ?? OpenFoodFactsClient() {
    store = GymStore(
      storage ?? GymEnv.openStorage(),
      clock: () => this.clock().millisecondsSinceEpoch,
    );
    repos = GymRepos(store);
    sync = transport == null
        ? null
        : GymSync(store, transport, clock: this.clock);
    backup = driveService == null
        ? null
        : GymBackup(store, driveService!, iterations: backupIterations);
    health = GymHealth(
      repos,
      this.healthSource,
      this.native,
      clock: this.clock,
      preferredSource: () => store.meta(_stepSourceKey),
    );
    rest = RestTimer(() => this.native.vibrate());
    store.addListener(_changed);
    sync?.addListener(notifyListeners);
    store.onLocalChange = _scheduleSync;
  }

  final DateTime Function() clock;
  final GymNativeApi native;
  final HealthSource healthSource;
  final OpenFoodFactsClient foodFacts;
  final DriveBackupService? driveService;
  final String? accountId;
  final int backupIterations;
  final Duration syncDelay;
  GymCatalog? catalog;
  late final GymStore store;
  late final GymRepos repos;
  late final GymSync? sync;
  late final GymBackup? backup;
  late final GymHealth health;
  late final RestTimer rest;

  bool started = false;
  bool _disposed = false;
  Timer? _syncTimer;
  Timer? _liveTimer;
  HealthConnectState hcState = HealthConnectState.unavailable;
  bool hcGranted = false;
  bool phoneStepsAllowed = false;
  bool reminderOn = true;
  String reminderTime = '19:00';

  /// PR celebrations already shown ("session/entry/set").
  final Set<String> celebrated = {};

  /// Set by a reminder tap / Health Connect privacy link: open this.
  final ValueNotifier<String?> openRequest = ValueNotifier(null);

  /// Bumped when a payment screenshot was shared to LifeOS: Home opens
  /// Money, whose screenshot reader takes the shared images.
  final ValueNotifier<int> moneyShare = ValueNotifier(0);

  /// A home-screen widget tap (`widget:ACTION`), handled by HomeScreen,
  /// which sets it back to null.
  final ValueNotifier<String?> widgetOpen = ValueNotifier(null);

  static const _accountKey = 'account_id';

  /// MainActivity's open request for "Share → LifeOS" with a payment.
  static const moneyShareOpen = 'money_share';
  static const _reminderOnKey = 'reminder_on';
  static const _reminderTimeKey = 'reminder_time';
  static const _stepSourceKey = 'step_source';

  /// Today's steps per Health Connect app and the one shown.
  Map<String, int> get stepSources => health.todaySources;
  String? get stepSource => health.todaySource;
  String? pickedStepSource;

  /// null = automatic (the watch app).
  Future<void> setStepSource(String? pkg) async {
    pickedStepSource = pkg;
    await store.setMeta(_stepSourceKey, pkg);
    _notify();
    await refresh();
  }

  void _startLive() {
    final every = GymEnv.liveRefresh;
    _liveTimer?.cancel();
    if (every == null) return;
    _liveTimer = Timer.periodic(every, (_) async {
      try {
        await health.refresh(days: 1);
      } catch (_) {}
      _notify();
    });
  }

  Profile get profile => repos.profile;
  Targets get targets => targetsFor(profile, now: clock());
  String get today => dateKey(clock());

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String? _doneMarked;
  void _changed() {
    final t = today;
    if (_doneMarked != t && repos.gymDone(t)) {
      _doneMarked = t;
      native.markDone(t);
    }
    _notify();
  }

  /// Loads local data, then syncs and reads health data in the background.
  Future<void> start() async {
    if (started) return;
    started = true;
    WidgetsBinding.instance.addObserver(this);
    await store.load();
    final owner = await store.meta(_accountKey);
    if (accountId != null && owner != null && owner != accountId) {
      // Another LifeOS account used this phone: its gym data stays on the
      // server and in its Drive; start empty for this one.
      await store.clearAll();
    }
    if (accountId != null) await store.setMeta(_accountKey, accountId);
    reminderOn = await store.meta(_reminderOnKey) != 'false';
    reminderTime = await store.meta(_reminderTimeKey) ?? '19:00';
    await sync?.loadState();
    _notify();
    unawaited(_loadCatalog());
    unawaited(_scheduleReminder());
    unawaited(_checkOpen());
    unawaited(refresh());
    pickedStepSource = await store.meta(_stepSourceKey);
    _startLive();
  }

  Future<void> _loadCatalog() async {
    if (catalog != null) return;
    try {
      catalog = await GymEnv.loadCatalog();
      _notify();
    } catch (_) {}
  }

  Future<void> _checkOpen() async {
    final o = await native.takeOpen();
    if (o == moneyShareOpen) {
      moneyShare.value++;
    } else if (o != null && o.startsWith('widget:')) {
      widgetOpen.value = o;
    } else if (o != null) {
      openRequest.value = o;
    }
  }

  /// Health data (last 7 days) then two-way sync. Pull-to-refresh.
  Future<void> refresh() async {
    try {
      hcState = await healthSource.state();
      hcGranted = await healthSource.hasPermissions();
      phoneStepsAllowed = await native.hasActivityPermission();
      await health.refresh();
    } catch (_) {}
    _notify();
    await sync?.sync();
  }

  void _scheduleSync() {
    if (sync == null) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(syncDelay, () => sync?.sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_checkOpen());
      unawaited(refresh());
      _startLive();
    } else if (state == AppLifecycleState.paused) {
      _syncTimer?.cancel();
      _liveTimer?.cancel();
      unawaited(_onPause());
    }
  }

  Future<void> _onPause() async {
    await store.flush();
    if (store.hasDirty) await sync?.sync();
    await backup?.backupIfChanged();
  }

  // ---------------------------------------------------------------- days

  Future<void> setGymTick(String date, bool on) =>
      repos.saveDay(date, repos.day(date).copyWith(gym: on));

  Future<void> setFoodTick(String date, bool on) =>
      repos.saveDay(date, repos.day(date).copyWith(food: on));

  Future<void> setDayNote(String date, String note) =>
      repos.saveDay(date, repos.day(date).copyWith(note: note));

  // ---------------------------------------------------------------- sessions

  Future<String> startSession({GymTemplate? template, bool quick = false}) {
    final now = clock();
    final s = quick
        ? quickSession(now)
        : template != null
        ? fromTemplate(template, now)
        : GymSession(
            date: dateKey(now),
            title: _defaultTitle(now),
            startedAt: now.toUtc().toIso8601String(),
          );
    return repos.sessions.save(s);
  }

  String _defaultTitle(DateTime now) => now.hour < 12
      ? 'Morning workout'
      : now.hour < 17
      ? 'Afternoon workout'
      : 'Evening workout';

  Future<void> saveSession(String id, GymSession s) =>
      repos.sessions.save(s, id: id);

  Future<void> deleteSession(String id) => repos.sessions.delete(id);

  /// Ends a session: heart rate and calories (watch, heart rate or MET).
  Future<GymSession> finishSession(String id) async {
    var s = repos.sessions.get(id);
    if (s == null) throw StateError('No session');
    final now = clock();
    s = s.copyWith(endedAt: s.endedAt ?? now.toUtc().toIso8601String());
    double? watch;
    if (hcGranted && s.start != null && s.end != null) {
      final hr = await healthSource.heartRate(s.start!, s.end!);
      if (hr != null) {
        s = s.copyWith(
          avgHr: hr.avg.clamp(30, 230),
          maxHr: hr.max.clamp(30, 230),
        );
      }
      watch = await healthSource.workoutKcal(s.start!, s.end!);
    }
    s = withCalories(s, profile, watchKcal: watch, now: now);
    await repos.sessions.save(s, id: id);
    rest.stop();
    return s;
  }

  // ---------------------------------------------------------------- watch

  /// Workouts the watch recorded in the last [days] days, newest first.
  Future<List<WatchWorkout>> watchWorkouts({int days = 14}) async {
    final now = clock();
    final from = DateTime(now.year, now.month, now.day - (days - 1));
    return healthSource.workouts(from, now);
  }

  /// The Gym session already made from [w], if any (same start time).
  Entry<GymSession>? sessionFor(WatchWorkout w) {
    for (final s in repos.sessions.all()) {
      final start = s.value.start;
      if (start != null && start.difference(w.start).inSeconds.abs() < 60) {
        return s;
      }
    }
    return null;
  }

  /// Saves a watch workout as a finished Gym session (calories, heart rate).
  Future<String> addWatchWorkout(WatchWorkout w) async {
    final old = sessionFor(w);
    if (old != null) return old.id;
    var s = GymSession(
      date: dateKey(w.start),
      title: w.name,
      type: w.type,
      startedAt: w.start.toUtc().toIso8601String(),
      endedAt: w.end.toUtc().toIso8601String(),
      note: [
        'From your watch',
        if (w.distanceM != null)
          '${(w.distanceM! / 1000).toStringAsFixed(2)} km',
      ].join(' · '),
      kcal: w.kcal,
      kcalSource: w.kcal == null ? null : 'watch',
    );
    final hr = await healthSource.heartRate(w.start, w.end);
    if (hr != null) {
      s = s.copyWith(
        avgHr: hr.avg.clamp(30, 230),
        maxHr: hr.max.clamp(30, 230),
      );
    }
    s = withCalories(s, profile, now: clock());
    return repos.sessions.save(s);
  }

  // ---------------------------------------------------------------- food

  Future<String> logFood(
    Food food, {
    required String date,
    required String slot,
    double qty = 1,
  }) => repos.meals.save(
    Meal.of(food, date: date, time: hhmm(clock()), slot: slot, qty: qty),
  );

  /// Copies yesterday's meals to [date] (same slots and times).
  Future<int> copyDay(String from, String to) async {
    final meals = repos.mealsOn(from);
    for (final m in meals) {
      await repos.meals.save(m.value.moved(date: to));
    }
    return meals.length;
  }

  // ---------------------------------------------------------------- profile

  Future<void> saveProfile(Profile p) => repos.saveProfile(p);

  Future<void> setReminder({bool? on, String? time}) async {
    if (on != null) reminderOn = on;
    if (time != null) reminderTime = time;
    await store.setMeta(_reminderOnKey, '$reminderOn');
    await store.setMeta(_reminderTimeKey, reminderTime);
    await _scheduleReminder();
    _notify();
  }

  Future<void> _scheduleReminder() async {
    final parts = reminderTime.split(':');
    await native.setReminder(
      enabled: reminderOn,
      hour: int.tryParse(parts.first) ?? 19,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
      title: 'Gym',
      text: profile.nudge == 'gentle'
          ? 'Ten easy minutes still count today.'
          : profile.nudge == 'fun'
          ? 'Ten minutes of squats, then bragging rights.'
          : 'Clothes on. Ten minutes.',
    );
    if (repos.gymDone(today)) await native.markDone(today);
  }

  // ---------------------------------------------------------------- health

  Future<bool> connectHealth() async {
    hcState = await healthSource.state();
    if (hcState != HealthConnectState.available) {
      _notify();
      return false;
    }
    hcGranted = await healthSource.requestPermissions();
    _notify();
    if (hcGranted) await refresh();
    return hcGranted;
  }

  Future<bool> allowPhoneSteps() async {
    phoneStepsAllowed = await native.requestActivityPermission();
    _notify();
    if (phoneStepsAllowed) await refresh();
    return phoneStepsAllowed;
  }

  // ---------------------------------------------------------------- pictures

  /// Downloads both pictures of every exercise the user has logged.
  Future<int> savePicturesOffline() async {
    final cat = catalog;
    if (cat == null) return 0;
    final ids = {
      for (final s in repos.sessions.all())
        for (final e in s.value.entries) e.exerciseId,
      for (final t in repos.templates.all())
        for (final i in t.value.items) i.exerciseId,
    };
    var n = 0;
    for (final id in ids) {
      for (final url in cat.exercise(id, repos).images) {
        try {
          await GymEnv.images.downloadFile(url);
          n++;
        } catch (_) {}
      }
    }
    return n;
  }

  @override
  void dispose() {
    _disposed = true;
    _syncTimer?.cancel();
    _liveTimer?.cancel();
    if (started) WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_changed);
    rest.dispose();
    sync?.dispose();
    openRequest.dispose();
    widgetOpen.dispose();
    moneyShare.dispose();
    store.dispose();
    unawaited(store.flush().then((_) => store.storage.close()));
    super.dispose();
  }
}
