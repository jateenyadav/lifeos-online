import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/data/gym_db.dart';
import 'package:lifeos_mobile/gym/data/gym_store.dart';
import 'package:lifeos_mobile/gym/data/models.dart';
import 'package:lifeos_mobile/gym/data/repos.dart';
import 'package:lifeos_mobile/gym/xp.dart';

/// docs/design/LOOKS.md §3 test vectors.
void main() {
  Future<GymRepos> repos() async {
    final store = GymStore(MemoryGymStorage());
    await store.load();
    return GymRepos(store);
  }

  void expectLevel(XpLevel x, int xp, int level, int into, int span) {
    expect(x.xp, xp);
    expect(x.level, level);
    expect(x.into, into);
    expect(x.span, span);
  }

  test('no data: 0 XP, level 1, 0/100', () async {
    final x = xpOf(await repos());
    expectLevel(x, 0, 1, 0, 100);
    expect(x.title, 'Rookie');
    expect(x.progress, 0);
  });

  test('one full day: finished session + steps + ate properly + note '
      '= 180 XP, level 2, 80/200', () async {
    final r = await repos();
    await r.sessions.save(
      const GymSession(
        date: '2026-12-01',
        startedAt: '2026-12-01T07:00:00.000Z',
        endedAt: '2026-12-01T07:45:00.000Z',
      ),
    );
    await r.health.save(
      const HealthDay(steps: 8000, syncedAt: '2026-12-01T20:00:00.000Z'),
      id: '2026-12-01',
    );
    await r.saveDay(
      '2026-12-01',
      const GymDay(food: true, note: 'Felt strong'),
    );
    expectLevel(xpOf(r), 180, 2, 80, 200);
  });

  test('three days of only gym ticks = 150 XP, level 2, 50/200', () async {
    final r = await repos();
    for (final d in ['2026-12-01', '2026-12-02', '2026-12-03']) {
      await r.saveDay(d, const GymDay(gym: true));
    }
    expectLevel(xpOf(r), 150, 2, 50, 200);
  });

  test('300 XP is level 3, 0/300', () {
    expectLevel(const XpLevel(300), 300, 3, 0, 300);
    expect(const XpLevel(300).title, 'Lifter');
  });

  test('level thresholds and titles', () {
    expect(
      [for (var l = 1; l <= 5; l++) xpToReach(l)],
      [0, 100, 300, 600, 1000],
    );
    expect(const XpLevel(99).level, 1);
    expect(const XpLevel(100).level, 2);
    expect(const XpLevel(4500).level, 10);
    expect(const XpLevel(4500).title, 'Beast');
    expect(titleFor(2), 'Rookie');
    expect(titleFor(6), 'Grinder');
    expect(titleFor(9), 'Grinder');
    expect(titleFor(14), 'Beast');
    expect(titleFor(15), 'Legend');
  });

  test('a running session is not finished; the steps tick counts; '
      'blank notes and eating more never change XP', () async {
    final r = await repos();
    await r.sessions.save(
      const GymSession(
        date: '2026-12-02',
        startedAt: '2026-12-02T07:00:00.000Z',
      ),
    );
    await r.saveDay('2026-12-02', const GymDay(steps: true, note: '   '));
    expect(xpOf(r).xp, 40);
    await r.meals.save(
      Meal.fromJson({
        'date': '2026-12-02',
        'slot': 'lunch',
        'name': 'Big lunch',
        'kcal': 2500,
      }),
    );
    expect(xpOf(r).xp, 40);
  });

  test('DAY N counts from the first gym record (day 1 with none)', () async {
    final r = await repos();
    final now = DateTime(2026, 12, 4, 9);
    expect(dayNumber(r, now), 1);
    await r.saveDay('2026-12-04', const GymDay(gym: true));
    expect(dayNumber(r, now), 1);
    await r.health.save(
      const HealthDay(steps: 10, syncedAt: '2026-11-01T20:00:00.000Z'),
      id: '2026-11-01',
    );
    expect(dayNumber(r, now), 34);
  });
}
