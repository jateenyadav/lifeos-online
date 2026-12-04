import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/data/gym_db.dart';
import 'package:lifeos_mobile/gym/data/gym_store.dart';
import 'package:lifeos_mobile/gym/data/repos.dart';
import 'package:lifeos_mobile/gym/health/gym_health.dart';

void main() {
  group('step source', () {
    const sources = {
      'com.google.android.apps.fitness': 11020,
      'com.nothing.smartcenter': 8214,
    };

    test('automatic picks the watch app, not the bigger phone total', () {
      expect(pickStepSource(sources, null), 'com.nothing.smartcenter');
    });

    test('a source picked in settings wins when it has data', () {
      expect(
        pickStepSource(sources, 'com.google.android.apps.fitness'),
        'com.google.android.apps.fitness',
      );
      expect(pickStepSource(sources, 'gone.app'), 'com.nothing.smartcenter');
    });

    test('no watch app: null (Health Connect total)', () {
      expect(
        pickStepSource({'com.google.android.apps.fitness': 500}, null),
        isNull,
      );
    });

    test('readable names', () {
      expect(stepSourceName('com.nothing.smartcenter'), 'Nothing X (watch)');
      expect(
        stepSourceName('com.google.android.apps.fitness'),
        'Google Fit (phone)',
      );
    });
  });

  group('GymHealth.refresh', () {
    final now = DateTime(2026, 12, 4, 18);

    Future<(GymRepos, FakeHealthSource, FakeGymNative, GymHealth)> setup({
      String? preferred,
    }) async {
      final store = GymStore(MemoryGymStorage());
      await store.load();
      final repos = GymRepos(store);
      final source = FakeHealthSource()
        ..current = HealthConnectState.available
        ..granted = true;
      final native = FakeGymNative()
        ..permission = true
        ..steps = 15000;
      final health = GymHealth(
        repos,
        source,
        native,
        clock: () => now,
        preferredSource: () async => preferred,
      );
      return (repos, source, native, health);
    }

    test('watch steps are kept even when the phone counted more', () async {
      final (repos, source, _, health) = await setup();
      source.days['2026-12-04'] = const HealthReading(
        steps: 8214,
        stepsBySource: {'com.nothing.smartcenter': 8214},
        stepSource: 'com.nothing.smartcenter',
      );
      await health.refresh(days: 1);
      final day = repos.healthOn('2026-12-04')!;
      expect(day.steps, 8214);
      expect(day.source, 'health_connect');
      expect(health.todaySource, 'com.nothing.smartcenter');
    });

    test(
      'the phone counter fills in only when the watch has nothing',
      () async {
        final (repos, _, _, health) = await setup();
        await health.refresh(days: 1);
        expect(repos.healthOn('2026-12-04')!.source, 'phone');
      },
    );

    test('the picked source is passed to Health Connect', () async {
      final (_, source, _, health) = await setup(preferred: 'com.x.watch');
      await health.refresh(days: 1);
      expect(source.lastStepSource, 'com.x.watch');
    });
  });
}
