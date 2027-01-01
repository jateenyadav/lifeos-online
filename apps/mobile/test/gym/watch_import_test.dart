import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/data/gym_db.dart';
import 'package:lifeos_mobile/gym/gym_controller.dart';
import 'package:lifeos_mobile/gym/health/gym_health.dart';
import 'package:lifeos_mobile/gym/ui/watch_import_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 12, 8, 19);
  final run = WatchWorkout(
    activity: 'RUNNING',
    start: DateTime(2026, 12, 7, 7, 5),
    end: DateTime(2026, 12, 7, 7, 37),
    kcal: 310,
    distanceM: 5200,
    source: 'com.nothing.smartcenter',
  );
  final lift = WatchWorkout(
    activity: 'STRENGTH_TRAINING',
    start: DateTime(2026, 12, 8, 18),
    end: DateTime(2026, 12, 8, 18, 45),
  );

  Future<(GymController, FakeHealthSource)> start({bool granted = true}) async {
    final health = FakeHealthSource()
      ..current = HealthConnectState.available
      ..granted = granted
      ..heart = const HeartStats(142, 171);
    health.watchWorkouts.addAll([lift, run]);
    final gym = GymController(
      storage: MemoryGymStorage(),
      native: FakeGymNative(),
      healthSource: health,
      clock: () => now,
    );
    await gym.start();
    await Future<void>.delayed(Duration.zero);
    return (gym, health);
  }

  test('names and types come from the watch activity', () {
    expect(run.name, 'Running');
    expect(run.type, 'Cardio');
    expect(lift.name, 'Strength training');
    expect(lift.type, 'Strength');
    expect(
      WatchWorkout(activity: 'YOGA', start: now, end: now).type,
      'Mobility',
    );
    expect(
      WatchWorkout(activity: 'OTHER', start: now, end: now).name,
      'Watch workout',
    );
  });

  test('adding a watch workout saves one finished session, once', () async {
    final (gym, _) = await start();
    final list = await gym.watchWorkouts();
    expect(list, hasLength(2));
    await gym.addWatchWorkout(run);
    await gym.addWatchWorkout(run);
    final sessions = gym.repos.sessionList();
    expect(sessions, hasLength(1));
    final s = sessions.single.value;
    expect(s.title, 'Running');
    expect(s.type, 'Cardio');
    expect(s.date, '2026-12-07');
    expect(s.minutes, 32);
    expect(s.kcal, 310);
    expect(s.kcalSource, 'watch');
    expect(s.avgHr, 142);
    expect(s.note, contains('5.20 km'));
    expect(s.running, isFalse);
    expect(gym.sessionFor(run), isNotNull);
    expect(gym.sessionFor(lift), isNull);
    // A workout without watch calories gets an estimate.
    await gym.addWatchWorkout(lift);
    final added = gym.sessionFor(lift)!.value;
    expect(added.kcal, isNotNull);
    expect(added.kcalSource, isNot('watch'));
    gym.dispose();
  });

  testWidgets('From my watch lists workouts and adds one', (tester) async {
    final (gym, _) =
        await tester.runAsync(() => start()) ?? (throw StateError('no gym'));
    addTearDown(gym.dispose);
    await tester.pumpWidget(MaterialApp(home: WatchImportScreen(gym: gym)));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('Strength training'), findsOneWidget);
    final add = find.byKey(
      Key('watch_add_${run.start.millisecondsSinceEpoch}'),
    );
    await tester.tap(add);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 500));
    expect(add, findsNothing);
    expect(find.text('Added'), findsOneWidget);
    expect(gym.repos.sessionList(), hasLength(1));
  });

  testWidgets('without Health Connect it asks to connect the watch', (
    tester,
  ) async {
    final (gym, _) =
        await tester.runAsync(() => start(granted: false)) ??
        (throw StateError('no gym'));
    addTearDown(gym.dispose);
    await tester.pumpWidget(MaterialApp(home: WatchImportScreen(gym: gym)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('watch_connect')), findsOneWidget);
    expect(find.text('Running'), findsNothing);
  });
}
