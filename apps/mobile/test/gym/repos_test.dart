import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/data/gym_db.dart';
import 'package:lifeos_mobile/gym/data/gym_store.dart';
import 'package:lifeos_mobile/gym/data/models.dart';
import 'package:lifeos_mobile/gym/data/repos.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('records survive a reload of the drift database', () async {
    final db = GymDatabase(NativeDatabase.memory());
    final storage = DriftGymStorage(db);
    final store = GymStore(storage);
    await store.load();
    final repos = GymRepos(store);
    await repos.saveProfile(const Profile(weightKg: 70.04, units: 'lb'));
    final id = await repos.sessions.save(
      const GymSession(
        date: '2026-12-01',
        title: 'Push day',
        entries: [
          SessionEntry(
            exerciseId: 'Barbell_Squat',
            sets: [GymSet(reps: 5, weightKg: 100, done: true)],
          ),
        ],
      ),
    );
    await repos.saveDay('2026-12-01', const GymDay(note: 'Felt good'));
    await storage.setMeta('k', 'v');
    await store.flush();

    final again = GymStore(storage);
    await again.load();
    final r2 = GymRepos(again);
    expect(r2.profile.weightKg, 70.0);
    expect(r2.profile.units, 'lb');
    expect(r2.sessions.get(id)!.entries.single.sets.single.weightKg, 100);
    expect(r2.day('2026-12-01').note, 'Felt good');
    expect(r2.gymDone('2026-12-01'), isTrue);
    expect(again.record(Col.session, id)!.dirty, Dirty.pending);
    expect(await storage.meta('k'), 'v');

    await r2.sessions.delete(id);
    await again.flush();
    final third = GymStore(storage);
    await third.load();
    expect(GymRepos(third).sessions.get(id), isNull);
    expect(third.record(Col.session, id)!.deleted, isTrue);
    await db.close();
  });

  test('toJson writes only schema keys, in range', () {
    final p = const Profile(stepGoal: 99, restSeconds: 9999).toJson();
    expect(p.keys.toSet(), {
      'sex',
      'birthYear',
      'heightCm',
      'weightKg',
      'activity',
      'goal',
      'stepGoal',
      'gymDaysPerWeek',
      'units',
      'restSeconds',
      'nudge',
    });
    expect(p['stepGoal'], 1000);
    expect(p['restSeconds'], 600);
    final s = const GymSession(date: '2026-12-01', title: '  ').toJson();
    expect(s['title'], 'Workout');
    expect(s.keys.length, 12);
    final m = Meal.of(
      const Food(
        id: 'in:x',
        name: 'Dal',
        serving: '1 bowl',
        kcal: 150,
        proteinG: 9,
      ),
      date: '2026-12-01',
      time: '13:00',
      slot: 'lunch',
      qty: 1.5,
    );
    expect(m.kcal, 225);
    expect(m.withQty(3).proteinG, 27);
    expect(m.toJson().keys.length, 10);
    final h = HealthDay.fromJson({
      'steps': 999999,
      'avgHr': 5,
      'source': 'phone',
      'syncedAt': '2026-12-01T10:00:00Z',
    });
    expect(h.steps, 200000);
    expect(h.avgHr, 20);
  });

  test('clearAll empties the store', () async {
    final store = GymStore(MemoryGymStorage());
    await store.load();
    await store.put(Col.day, 'd', const GymDay().toJson());
    await store.clearAll();
    expect(store.count, 0);
  });
}
