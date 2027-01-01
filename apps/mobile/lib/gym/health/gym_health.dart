import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:health/health.dart';

import '../data/models.dart';
import '../data/repos.dart';
import '../logic.dart' show withCalories;

/// The "lifeos/gym" native channel (android/.../gym/GymNative.kt).
abstract class GymNativeApi {
  /// Steps since midnight from the phone's own counter, or null.
  Future<int?> phoneSteps();
  Future<bool> hasActivityPermission();
  Future<bool> requestActivityPermission();
  Future<void> setReminder({
    required bool enabled,
    required int hour,
    required int minute,
    required String title,
    required String text,
  });

  /// A session or tick exists today: skip tonight's reminder.
  Future<void> markDone(String date);
  Future<void> vibrate([int ms = 400]);

  /// "gym" / "gym_health" when a notification or Health Connect opened the app.
  Future<String?> takeOpen();
}

class MethodChannelGymNative implements GymNativeApi {
  static const _c = MethodChannel('lifeos/gym');

  Future<T?> _call<T>(String m, [Map<String, Object?>? args]) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _c.invokeMethod<T>(m, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<int?> phoneSteps() => _call<int>('phoneSteps');
  @override
  Future<bool> hasActivityPermission() async =>
      await _call<bool>('hasActivityPermission') ?? false;
  @override
  Future<bool> requestActivityPermission() async =>
      await _call<bool>('requestActivityPermission') ?? false;
  @override
  Future<void> setReminder({
    required bool enabled,
    required int hour,
    required int minute,
    required String title,
    required String text,
  }) => _call('setReminder', {
    'enabled': enabled,
    'hour': hour,
    'minute': minute,
    'title': title,
    'text': text,
  });
  @override
  Future<void> markDone(String date) => _call('markDone', {'date': date});
  @override
  Future<void> vibrate([int ms = 400]) => _call('vibrate', {'ms': ms});
  @override
  Future<String?> takeOpen() => _call<String>('takeOpen');
}

/// For tests and other platforms.
class FakeGymNative implements GymNativeApi {
  int? steps;
  bool permission = false;
  int vibrations = 0;
  String? doneDate;
  Map<String, Object?>? reminder;
  String? open;
  @override
  Future<int?> phoneSteps() async => permission ? steps : null;
  @override
  Future<bool> hasActivityPermission() async => permission;
  @override
  Future<bool> requestActivityPermission() async => permission = true;
  @override
  Future<void> setReminder({
    required bool enabled,
    required int hour,
    required int minute,
    required String title,
    required String text,
  }) async => reminder = {
    'enabled': enabled,
    'hour': hour,
    'minute': minute,
    'text': text,
  };
  @override
  Future<void> markDone(String date) async => doneDate = date;
  @override
  Future<void> vibrate([int ms = 400]) async => vibrations++;
  @override
  Future<String?> takeOpen() async {
    final o = open;
    open = null;
    return o;
  }
}

enum HealthConnectState { unavailable, needsUpdate, available }

/// Numbers for one day from Health Connect.
class HealthReading {
  const HealthReading({
    this.steps,
    this.activeKcal,
    this.totalKcal,
    this.avgHr,
    this.restingHr,
    this.maxHr,
    this.distanceM,
    this.stepsBySource = const {},
    this.stepSource,
  });

  /// Steps for the day from the chosen source (see [pickStepSource]).
  final int? steps;
  final int? activeKcal;
  final int? totalKcal;
  final int? avgHr;
  final int? restingHr;
  final int? maxHr;
  final int? distanceM;

  /// Today's steps per app that wrote them to Health Connect (package name).
  final Map<String, int> stepsBySource;

  /// The app [steps] came from; null = Health Connect's merged total.
  final String? stepSource;
}

/// Apps that write watch / band data (matched as substrings of the package).
const _watchApps = [
  'nothing', // Nothing X (com.nothing.smartcenter) for CMF watches
  'cmf',
  'huami', 'zepp', 'amazfit', // Amazfit / Zepp
  'mi.health', 'xiaomi', 'wearable', // Mi Fitness
  'huawei', 'garmin', 'fitbit', 'noise', 'boat', 'fireboltt', 'oneplus',
  'samsung.android.wear', 'polar', 'coros', 'suunto', 'whoop',
];

/// Which app's steps to use. Health Connect's merged total adds the phone's
/// own steps (Google Fit) for any minute the watch did not record, so it
/// reads higher than the watch. A watch app's own records match the watch.
/// [preferred] = the source picked in Gym settings, if it has data today.
String? pickStepSource(Map<String, int> bySource, String? preferred) {
  if (preferred != null && bySource.containsKey(preferred)) return preferred;
  String? best;
  for (final e in bySource.entries) {
    final pkg = e.key.toLowerCase();
    if (!_watchApps.any(pkg.contains)) continue;
    if (best == null || e.value > bySource[best]!) best = e.key;
  }
  return best;
}

/// A readable name for a Health Connect source package.
String stepSourceName(String pkg) {
  final p = pkg.toLowerCase();
  if (p == 'com.nothing.smartcenter' || p.contains('nothing')) {
    return 'Nothing X (watch)';
  }
  if (p.contains('cmf')) return 'CMF Watch';
  if (p == 'com.google.android.apps.fitness') return 'Google Fit (phone)';
  if (p.contains('shealth')) return 'Samsung Health';
  if (p == 'com.lifeos.lifeos_mobile') return 'LifeOS';
  if (p.contains('huami') || p.contains('zepp')) return 'Zepp / Amazfit';
  if (p.contains('mi.health')) return 'Mi Fitness';
  return pkg;
}

/// One exercise session the watch app wrote to Health Connect.
class WatchWorkout {
  const WatchWorkout({
    required this.activity,
    required this.start,
    required this.end,
    this.kcal,
    this.distanceM,
    this.source = '',
  });

  /// Health Connect activity name, for example `RUNNING`.
  final String activity;
  final DateTime start;
  final DateTime end;
  final int? kcal;
  final int? distanceM;

  /// The app that wrote it (package name).
  final String source;

  int get minutes => end.difference(start).inMinutes;

  /// "Strength training" from `STRENGTH_TRAINING`.
  String get name {
    final words = activity.toLowerCase().replaceAll('_', ' ').trim();
    if (words.isEmpty || words == 'other') return 'Watch workout';
    return words[0].toUpperCase() + words.substring(1);
  }

  /// The Gym session type it belongs to.
  String get type {
    final a = activity.toUpperCase();
    const strength = ['STRENGTH', 'WEIGHT', 'CALISTHENICS', 'CROSS', 'BOXING'];
    const mobility = ['YOGA', 'PILATES', 'STRETCH', 'FLEXIBILITY', 'TAI_CHI'];
    const cardio = [
      'WALK',
      'RUN',
      'BIK',
      'CYCL',
      'SWIM',
      'HIK',
      'ELLIPTICAL',
      'ROW',
      'STAIR',
      'JUMP',
      'DANC',
      'CARDIO',
      'HIGH_INTENSITY',
      'SKAT',
      'SKI',
      'TENNIS',
      'BADMINTON',
      'FOOTBALL',
      'SOCCER',
      'BASKETBALL',
      'CRICKET',
    ];
    if (strength.any(a.contains)) return 'Strength';
    if (mobility.any(a.contains)) return 'Mobility';
    if (cardio.any(a.contains)) return 'Cardio';
    return 'Other';
  }
}

class HeartStats {
  const HeartStats(this.avg, this.max);
  final int avg;
  final int max;
}

/// Read-only Health Connect access (docs/GYM.md §8).
abstract class HealthSource {
  Future<HealthConnectState> state();
  Future<bool> hasPermissions();

  /// Shows the Health Connect permission screen (read only).
  Future<bool> requestPermissions();
  Future<void> install();

  /// [stepSource]: the package picked in settings (null = automatic).
  Future<HealthReading> readDay(DateTime day, {String? stepSource});
  Future<HeartStats?> heartRate(DateTime from, DateTime to);

  /// Calories of a watch exercise session that overlaps [from]..[to].
  Future<double?> workoutKcal(DateTime from, DateTime to);

  /// Exercise sessions the watch recorded between [from] and [to].
  Future<List<WatchWorkout>> workouts(DateTime from, DateTime to);
}

class HealthConnectSource implements HealthSource {
  final Health _h = Health();
  bool _configured = false;

  static const types = [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.TOTAL_CALORIES_BURNED,
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    HealthDataType.DISTANCE_DELTA,
    HealthDataType.WORKOUT,
  ];
  static final _read = [for (final _ in types) HealthDataAccess.READ];

  Future<void> _init() async {
    if (_configured) return;
    await _h.configure();
    _configured = true;
  }

  @override
  Future<HealthConnectState> state() async {
    if (!Platform.isAndroid) return HealthConnectState.unavailable;
    try {
      await _init();
      return switch (await _h.getHealthConnectSdkStatus()) {
        HealthConnectSdkStatus.sdkAvailable => HealthConnectState.available,
        HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
          HealthConnectState.needsUpdate,
        _ => HealthConnectState.unavailable,
      };
    } catch (_) {
      return HealthConnectState.unavailable;
    }
  }

  @override
  Future<bool> hasPermissions() async {
    if (await state() != HealthConnectState.available) return false;
    try {
      return await _h.hasPermissions(types, permissions: _read) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    if (await state() != HealthConnectState.available) return false;
    try {
      return await _h.requestAuthorization(types, permissions: _read);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> install() async {
    try {
      await _init();
      await _h.installHealthConnect();
    } catch (_) {}
  }

  double _sum(List<HealthDataPoint> pts, HealthDataType t) {
    var s = 0.0;
    for (final p in pts.where((p) => p.type == t)) {
      final v = p.value;
      if (v is NumericHealthValue) s += v.numericValue.toDouble();
    }
    return s;
  }

  @override
  Future<HealthReading> readDay(DateTime day, {String? stepSource}) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final now = DateTime.now();
    final until = end.isAfter(now) ? now : end;
    List<HealthDataPoint> all = const [];
    try {
      all = _h.removeDuplicates(
        await _h.getHealthDataFromTypes(
          types: const [
            HealthDataType.STEPS,
            HealthDataType.ACTIVE_ENERGY_BURNED,
            HealthDataType.TOTAL_CALORIES_BURNED,
            HealthDataType.HEART_RATE,
            HealthDataType.RESTING_HEART_RATE,
            HealthDataType.DISTANCE_DELTA,
          ],
          startTime: start,
          endTime: until,
        ),
      );
    } catch (_) {}
    // Steps per app. One app's own records never overlap each other.
    final bySource = <String, double>{};
    for (final p in all.where((p) => p.type == HealthDataType.STEPS)) {
      final v = p.value;
      if (v is NumericHealthValue) {
        bySource[p.sourceName] =
            (bySource[p.sourceName] ?? 0) + v.numericValue.toDouble();
      }
    }
    final counts = {for (final e in bySource.entries) e.key: e.value.round()};
    final chosen = pickStepSource(counts, stepSource);
    int? steps = chosen == null ? null : counts[chosen];
    if (chosen == null) {
      // No watch app: Health Connect's merged total (its own priority list).
      try {
        steps = await _h.getTotalStepsInInterval(start, until);
      } catch (_) {}
    }
    // Calories, distance and heart rate from the same app when it has them.
    final pts = chosen == null
        ? all
        : [
            for (final p in all)
              if (p.sourceName == chosen ||
                  !all.any((q) => q.type == p.type && q.sourceName == chosen))
                p,
          ];
    bool has(HealthDataType t) => pts.any((p) => p.type == t);
    final hr = _numbers(pts, HealthDataType.HEART_RATE);
    final rest = _numbers(pts, HealthDataType.RESTING_HEART_RATE);
    return HealthReading(
      steps: steps,
      activeKcal: has(HealthDataType.ACTIVE_ENERGY_BURNED)
          ? _sum(pts, HealthDataType.ACTIVE_ENERGY_BURNED).round()
          : null,
      totalKcal: has(HealthDataType.TOTAL_CALORIES_BURNED)
          ? _sum(pts, HealthDataType.TOTAL_CALORIES_BURNED).round()
          : null,
      avgHr: hr.isEmpty
          ? null
          : (hr.reduce((a, b) => a + b) / hr.length).round(),
      maxHr: hr.isEmpty ? null : hr.reduce(math.max).round(),
      restingHr: rest.isEmpty ? null : rest.last.round(),
      distanceM: has(HealthDataType.DISTANCE_DELTA)
          ? _sum(pts, HealthDataType.DISTANCE_DELTA).round()
          : null,
      stepsBySource: counts,
      stepSource: chosen,
    );
  }

  List<double> _numbers(List<HealthDataPoint> pts, HealthDataType t) => [
    for (final p in pts.where((p) => p.type == t))
      if (p.value is NumericHealthValue)
        (p.value as NumericHealthValue).numericValue.toDouble(),
  ];

  @override
  Future<HeartStats?> heartRate(DateTime from, DateTime to) async {
    try {
      final pts = await _h.getHealthDataFromTypes(
        types: const [HealthDataType.HEART_RATE],
        startTime: from,
        endTime: to,
      );
      final v = _numbers(pts, HealthDataType.HEART_RATE);
      if (v.isEmpty) return null;
      return HeartStats(
        (v.reduce((a, b) => a + b) / v.length).round(),
        v.reduce(math.max).round(),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<double?> workoutKcal(DateTime from, DateTime to) async {
    try {
      final pts = await _h.getHealthDataFromTypes(
        types: const [HealthDataType.WORKOUT],
        startTime: from.subtract(const Duration(hours: 1)),
        endTime: to.add(const Duration(hours: 1)),
      );
      double? best;
      for (final p in pts) {
        if (p.dateTo.isBefore(from) || p.dateFrom.isAfter(to)) continue;
        final v = p.value;
        if (v is WorkoutHealthValue && (v.totalEnergyBurned ?? 0) > 0) {
          best = math.max(best ?? 0, v.totalEnergyBurned!.toDouble());
        }
      }
      return best;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<WatchWorkout>> workouts(DateTime from, DateTime to) async {
    try {
      final pts = await _h.getHealthDataFromTypes(
        types: const [HealthDataType.WORKOUT],
        startTime: from,
        endTime: to,
      );
      final seen = <String>{};
      final out = <WatchWorkout>[];
      for (final p in pts) {
        final v = p.value;
        if (v is! WorkoutHealthValue) continue;
        if (!p.dateTo.isAfter(p.dateFrom)) continue;
        if (!seen.add('${p.dateFrom.millisecondsSinceEpoch}')) continue;
        final kcal = v.totalEnergyBurned;
        final dist = v.totalDistance;
        out.add(
          WatchWorkout(
            activity: v.workoutActivityType.name,
            start: p.dateFrom.toLocal(),
            end: p.dateTo.toLocal(),
            kcal: kcal != null && kcal > 0 ? kcal : null,
            distanceM: dist != null && dist > 0 ? dist : null,
            source: p.sourceId,
          ),
        );
      }
      out.sort((a, b) => b.start.compareTo(a.start));
      return out;
    } catch (_) {
      return const [];
    }
  }
}

/// For tests and phones without Health Connect.
class FakeHealthSource implements HealthSource {
  HealthConnectState current = HealthConnectState.unavailable;
  bool granted = false;
  final Map<String, HealthReading> days = {};
  HeartStats? heart;
  double? watchKcal;
  int requests = 0;
  @override
  Future<HealthConnectState> state() async => current;
  @override
  Future<bool> hasPermissions() async => granted;
  @override
  Future<bool> requestPermissions() async {
    requests++;
    return granted = current == HealthConnectState.available;
  }

  @override
  Future<void> install() async {}
  String? lastStepSource;
  @override
  Future<HealthReading> readDay(DateTime day, {String? stepSource}) async {
    lastStepSource = stepSource;
    return days[dateKey(day)] ?? const HealthReading();
  }

  @override
  Future<HeartStats?> heartRate(DateTime from, DateTime to) async => heart;
  @override
  Future<double?> workoutKcal(DateTime from, DateTime to) async => watchKcal;

  final List<WatchWorkout> watchWorkouts = [];
  @override
  Future<List<WatchWorkout>> workouts(DateTime from, DateTime to) async => [
    for (final w in watchWorkouts)
      if (!w.start.isBefore(from) && !w.start.isAfter(to)) w,
  ];
}

/// Writes daily `health` records (last 7 days) and fills session heart
/// rates. Health Connect first; the phone's own counter for today's steps
/// when Health Connect has none.
class GymHealth {
  GymHealth(
    this.repos,
    this.source,
    this.native, {
    DateTime Function()? clock,
    this.preferredSource,
  }) : _clock = clock ?? DateTime.now;

  /// The step source picked in Gym settings (null = automatic).
  final Future<String?> Function()? preferredSource;

  /// Today's steps per Health Connect app, and the one in use.
  Map<String, int> todaySources = const {};
  String? todaySource;
  final GymRepos repos;
  final HealthSource source;
  final GymNativeApi native;
  final DateTime Function() _clock;
  bool _running = false;

  Future<void> refresh({int days = 7}) async {
    if (_running) return;
    _running = true;
    try {
      final now = _clock();
      final granted = await source.hasPermissions();
      final phone = await native.phoneSteps();
      final stepGoal = repos.profile.stepGoal;
      final preferred = await preferredSource?.call();
      for (var i = days - 1; i >= 0; i--) {
        final day = DateTime(now.year, now.month, now.day - i);
        final key = dateKey(day);
        final r = granted
            ? await source.readDay(day, stepSource: preferred)
            : const HealthReading();
        if (i == 0) {
          todaySources = r.stepsBySource;
          todaySource = r.stepSource;
        }
        final hasHc = (r.steps ?? 0) > 0 || r.activeKcal != null;
        HealthDay? next;
        if (hasHc) {
          next = HealthDay(
            steps: r.steps ?? 0,
            activeKcal: r.activeKcal,
            totalKcal: r.totalKcal,
            avgHr: r.avgHr,
            restingHr: r.restingHr,
            maxHr: r.maxHr,
            distanceM: r.distanceM,
            source: 'health_connect',
            syncedAt: now.toUtc().toIso8601String(),
          );
          // Watch data wins. The phone's own counter is only used on days
          // Health Connect has nothing (it counts phone steps, not watch).
        } else if (i == 0 && phone != null) {
          next = HealthDay(
            steps: phone,
            source: 'phone',
            syncedAt: now.toUtc().toIso8601String(),
          );
        }
        if (next == null) continue;
        final old = repos.healthOn(key);
        if (old == null || !old.sameAs(next)) {
          // Never replace a bigger count with a smaller one from the phone.
          if (old != null && next.source == 'phone' && old.steps > next.steps) {
            continue;
          }
          await repos.health.save(next, id: key);
        }
        if (next.steps >= stepGoal && !repos.day(key).steps) {
          await repos.saveDay(key, repos.day(key).copyWith(steps: true));
        }
      }
      if (granted) {
        await fillSessionHeartRates(since: now.subtract(Duration(days: days)));
      }
    } finally {
      _running = false;
    }
  }

  /// avgHr / maxHr from Health Connect samples during finished sessions.
  Future<void> fillSessionHeartRates({required DateTime since}) async {
    for (final s in repos.sessionList()) {
      final v = s.value;
      final start = v.start, end = v.end;
      if (start == null || end == null || v.avgHr != null) continue;
      if (end.isBefore(since)) continue;
      final hr = await source.heartRate(start, end);
      if (hr == null) continue;
      var next = v.copyWith(
        avgHr: hr.avg.clamp(30, 230),
        maxHr: hr.max.clamp(30, 230),
      );
      // Heart rate gives a better calorie estimate than MET (§5.9).
      if (v.kcalSource != 'watch' && v.kcalSource != 'manual') {
        next = withCalories(next.copyWith(kcalSource: null), repos.profile);
      }
      await repos.sessions.save(next, id: s.id);
    }
  }
}
