import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/data/gym_db.dart';
import 'package:lifeos_mobile/gym/data/gym_store.dart';
import 'package:lifeos_mobile/gym/data/models.dart';
import 'package:lifeos_mobile/gym/data/repos.dart';
import 'package:lifeos_mobile/gym/logic.dart';

void main() {
  group('§6 food safety', () {
    const bmr = 1500.0;
    final evening = DateTime(2026, 12, 4, 21, 30);
    final noon = DateTime(2026, 12, 4, 12);
    const low = Totals(kcal: 900, count: 2);

    test('calm line for a past day or today after 21:00', () {
      expect(
        lowIntakeNote(date: '2026-12-03', now: noon, eaten: low, bmr: bmr),
        lowIntakeLine,
      );
      expect(
        lowIntakeNote(date: '2026-12-04', now: evening, eaten: low, bmr: bmr),
        lowIntakeLine,
      );
    });
    test('no line before 21:00 today, with no meals, or when enough', () {
      expect(
        lowIntakeNote(date: '2026-12-04', now: noon, eaten: low, bmr: bmr),
        isNull,
      );
      expect(
        lowIntakeNote(
          date: '2026-12-03',
          now: noon,
          eaten: const Totals(),
          bmr: bmr,
        ),
        isNull,
      );
      expect(
        lowIntakeNote(
          date: '2026-12-03',
          now: noon,
          eaten: const Totals(kcal: 1600, count: 3),
          bmr: bmr,
        ),
        isNull,
      );
      expect(
        lowIntakeNote(date: '2026-12-03', now: noon, eaten: low, bmr: null),
        isNull,
      );
    });
    test('over target is neutral', () {
      expect(
        overTargetNote(eaten: const Totals(kcal: 2500, count: 4), target: 2200),
        overTargetLine,
      );
      expect(
        overTargetNote(eaten: const Totals(kcal: 2000, count: 4), target: 2200),
        isNull,
      );
      expect(overTargetLine.toLowerCase(), isNot(contains('over budget')));
    });
    test('target never below the floor, goal labels are kind', () {
      final t = targetsFor(
        const Profile(
          sex: 'female',
          birthYear: 1998,
          heightCm: 150,
          weightKg: 45,
          activity: 'low',
          goal: 'lose',
        ),
        now: DateTime(2026, 6),
      );
      expect(t.kcal, greaterThanOrEqualTo(1200));
      expect(t.kcal!, greaterThanOrEqualTo(t.bmr!.floor() - 5));
      expect(goalLabels['lose'], 'Lose slowly');
      expect(goalLabels.values.join(' ').toLowerCase(), isNot(contains('cut')));
    });
    test('copy never uses banned words', () {
      final lines = [
        lowIntakeLine,
        overTargetLine,
        for (final tone in ['firm', 'gentle', 'fun'])
          for (var d = 0; d < 10; d++) ...[
            nudgeLine(tone, DateTime(2026, 1, 1 + d), doneToday: false),
            nudgeLine(tone, DateTime(2026, 1, 1 + d), doneToday: true),
          ],
      ];
      for (final l in lines) {
        for (final b in bannedPhrases) {
          expect(l.toLowerCase(), isNot(contains(b)), reason: l);
        }
      }
    });
    test('targets need a full profile', () {
      expect(targetsFor(const Profile(weightKg: 70)).complete, isFalse);
      expect(
        targetsFor(const Profile(weightKg: 70)).proteinG,
        closeTo(112, 1e-9),
      );
    });
  });

  group('§7.2 week streak', () {
    Set<String> days(List<String> d) => d.toSet();
    // 2026-12-07 is a Monday.
    test('counts consecutive full weeks', () {
      final g = days([
        '2026-11-23', '2026-11-25', // week of 23 Nov: 2
        '2026-11-30', '2026-12-02', // week of 30 Nov: 2
      ]);
      expect(weekStreak(g, 2, DateTime(2026, 12, 8)), 2);
    });
    test('the current week never breaks the streak until it ends', () {
      final g = days(['2026-11-30', '2026-12-01', '2026-12-02']);
      // Tuesday of the next week, nothing yet this week.
      expect(weekStreak(g, 3, DateTime(2026, 12, 8)), 1);
      // Once this week reaches the goal it counts too.
      final g2 = {...g, '2026-12-07', '2026-12-08', '2026-12-09'};
      expect(weekStreak(g2, 3, DateTime(2026, 12, 9)), 2);
    });
    test('a short past week breaks it', () {
      final g = days(['2026-11-23', '2026-11-24', '2026-12-01']);
      expect(weekStreak(g, 2, DateTime(2026, 12, 8)), 0);
    });
    test('gym days this month', () {
      expect(
        gymDaysInMonth(
          days(['2026-11-30', '2026-12-01', '2026-12-04']),
          DateTime(2026, 12),
        ),
        2,
      );
    });
  });

  group('sessions', () {
    late GymRepos repos;
    setUp(() async {
      final store = GymStore(MemoryGymStorage());
      await store.load();
      repos = GymRepos(store);
    });

    test('quick session ticks the day', () async {
      final now = DateTime(2026, 12, 4, 18);
      await repos.sessions.save(quickSession(now));
      expect(repos.gymDone('2026-12-04'), isTrue);
      expect(quickSession(now).quick, isTrue);
      expect(
        quickSession(now).entries.map((e) => e.exerciseId),
        quickExerciseIds,
      );
    });

    test('same as last time and calories on finish', () async {
      await repos.sessions.save(
        const GymSession(
          date: '2026-12-01',
          startedAt: '2026-12-01T10:00:00.000Z',
          endedAt: '2026-12-01T10:45:00.000Z',
          entries: [
            SessionEntry(
              exerciseId: 'Barbell_Squat',
              sets: [
                GymSet(reps: 5, weightKg: 100, done: true),
                GymSet(reps: 5, weightKg: 100),
              ],
            ),
          ],
        ),
      );
      final last = lastTimeSets(repos, 'Barbell_Squat')!;
      expect(last.length, 1);
      expect(last.single.weightKg, 100);
      expect(last.single.done, isFalse);
      final s = withCalories(
        repos.sessionList().first.value,
        const Profile(weightKg: 75),
      );
      expect(s.kcal, 197);
      expect(s.kcalSource, 'met');
    });
  });

  test('weight display in lb', () {
    expect(showWeight(100, const Profile(units: 'lb')), '220.5 lb');
    expect(toKg(220.5, const Profile(units: 'lb')), 100);
    expect(showWeight(80, const Profile()), '80 kg');
  });
}
