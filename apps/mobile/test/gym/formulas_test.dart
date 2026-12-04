import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/formulas.dart';

/// Test vectors from docs/GYM.md §5 (the website runs the same ones).
void main() {
  group('§5.1 e1RM (Epley)', () {
    test('100 kg × 5 → 116.7', () => expect(round1(e1rm(100, 5)!), 116.7));
    test('80 × 1 → 80', () => expect(e1rm(80, 1), 80));
    test('60 × 13 → none', () => expect(e1rm(60, 13), isNull));
    test('0 reps → none', () => expect(e1rm(60, 0), isNull));
    test('warm-up sets never count', () {
      expect(
        bestE1rm(const [SetLike(reps: 5, weightKg: 200, warmup: true)]),
        isNull,
      );
    });
  });

  test('§5.2 volume counts done, non-warm-up sets only', () {
    expect(
      volume(const [
        SetLike(reps: 10, weightKg: 50),
        SetLike(reps: 5, weightKg: 100),
        SetLike(reps: 10, weightKg: 20, warmup: true),
        SetLike(reps: 10, weightKg: 60, done: false),
      ]),
      1000,
    );
  });

  group('§5.3 personal best', () {
    const earlier = [SetLike(reps: 5, weightKg: 100)];
    test('beats every earlier e1RM', () {
      expect(
        isPersonalBest(const SetLike(reps: 6, weightKg: 100), earlier),
        isTrue,
      );
      expect(
        isPersonalBest(const SetLike(reps: 5, weightKg: 100), earlier),
        isFalse,
      );
      expect(
        isPersonalBest(const SetLike(reps: 3, weightKg: 100), earlier),
        isFalse,
      );
    });
    test('no estimate: heaviest weight for that rep count', () {
      const high = [SetLike(reps: 15, weightKg: 40)];
      expect(
        isPersonalBest(const SetLike(reps: 15, weightKg: 42.5), high),
        isTrue,
      );
      expect(
        isPersonalBest(const SetLike(reps: 15, weightKg: 40), high),
        isFalse,
      );
    });
    test('first time and warm-ups are never PRs', () {
      expect(
        isPersonalBest(const SetLike(reps: 5, weightKg: 100), const []),
        isFalse,
      );
      expect(
        isPersonalBest(
          const SetLike(reps: 5, weightKg: 300, warmup: true),
          earlier,
        ),
        isFalse,
      );
    });
  });

  test('§5.4 age', () => expect(age(1998, now: DateTime(2026, 3)), 28));

  group('§5.5 BMR', () {
    test('male 75 kg, 175 cm, 28 → 1708.75', () {
      expect(bmr(kg: 75, cm: 175, age: 28, male: true), closeTo(1708.75, 1e-9));
    });
    test('female 50 kg, 155 cm, 28 → 1167.75', () {
      expect(
        bmr(kg: 50, cm: 155, age: 28, male: false),
        closeTo(1167.75, 1e-9),
      );
    });
    test('sex not set uses the midpoint −78', () {
      expect(bmr(kg: 75, cm: 175, age: 28, male: null), closeTo(1625.75, 1e-9));
    });
  });

  test('§5.6 TDEE male moderate → 2648.6', () {
    expect(round1(tdee(1708.75, 'moderate')), 2648.6);
    expect(tdee(1000, 'low'), closeTo(1200, 1e-9));
    expect(tdee(1000, 'light'), closeTo(1375, 1e-9));
    expect(tdee(1000, 'high'), closeTo(1725, 1e-9));
  });

  group('§5.7 calorie target', () {
    test('male moderate lose → 2150', () {
      final b = bmr(kg: 75, cm: 175, age: 28, male: true);
      expect(
        calorieTarget(
          bmr: b,
          tdee: tdee(b, 'moderate'),
          goal: 'lose',
          male: true,
        ),
        2150,
      );
    });
    test('female 50/155/28 low lose → floor 1200', () {
      final b = bmr(kg: 50, cm: 155, age: 28, male: false);
      final t = tdee(b, 'low');
      expect(round1(t - 0.2 * t), 1121.0);
      expect(calorieTarget(bmr: b, tdee: t, goal: 'lose', male: false), 1200);
    });
    test('maintain = TDEE, gain = TDEE + 300, unknown sex floors at 1500', () {
      expect(
        calorieTarget(bmr: 1700, tdee: 2648.6, goal: 'maintain', male: true),
        2650,
      );
      expect(
        calorieTarget(bmr: 1700, tdee: 2648.6, goal: 'gain', male: true),
        2950,
      );
      expect(
        calorieTarget(bmr: 1100, tdee: 1300, goal: 'lose', male: null),
        1500,
      );
    });
    test('never below BMR', () {
      expect(
        calorieTarget(bmr: 1900, tdee: 2000, goal: 'lose', male: true),
        1900,
      );
    });
  });

  test('§5.8 protein 75 kg → 120 g (range 90..150)', () {
    expect(proteinTarget(75), closeTo(120, 1e-9));
    final (lo, hi) = proteinRange(75);
    expect(lo, closeTo(90, 1e-9));
    expect(hi, closeTo(150, 1e-9));
  });

  group('§5.9 workout calories', () {
    test('Keytel male HR 140, 75 kg, 28 y, 30 min → 385.7', () {
      final r = workoutKcal(
        type: 'Strength',
        minutes: 30,
        avgHr: 140,
        kg: 75,
        age: 28,
        male: true,
      );
      expect(round1(r.kcal), 385.7);
      expect(r.source, 'hr');
    });
    test('Keytel female HR 140, 60 kg, 28 y, 30 min → 263.1', () {
      final r = workoutKcal(
        type: 'Strength',
        minutes: 30,
        avgHr: 140,
        kg: 60,
        age: 28,
        male: false,
      );
      expect(round1(r.kcal), 263.1);
    });
    test('MET Strength, 75 kg, 45 min → 196.9', () {
      final r = workoutKcal(type: 'Strength', minutes: 45, kg: 75);
      expect(round1(r.kcal), 196.9);
      expect(r.source, 'met');
      expect(r.estimate, isFalse);
    });
    test('HR below 90 or missing profile → MET', () {
      expect(
        workoutKcal(
          type: 'Cardio',
          minutes: 60,
          avgHr: 80,
          kg: 70,
          age: 30,
          male: true,
        ).source,
        'met',
      );
      expect(
        workoutKcal(type: 'Cardio', minutes: 60, avgHr: 140, kg: 70).source,
        'met',
      );
    });
    test('MET values (Strength is always 3.5)', () {
      expect(
        workoutKcal(type: 'Cardio', minutes: 60, kg: 70).kcal,
        closeTo(490, 1e-9),
      );
      expect(
        workoutKcal(type: 'Mobility', minutes: 60, kg: 70).kcal,
        closeTo(175, 1e-9),
      );
      expect(
        workoutKcal(type: 'Strength', minutes: 60, kg: 70).kcal,
        closeTo(245, 1e-9),
      );
      expect(
        workoutKcal(type: 'Other', minutes: 60, kg: 70).kcal,
        closeTo(245, 1e-9),
      );
    });
    test('unknown weight → 70 kg estimate', () {
      final r = workoutKcal(type: 'Strength', minutes: 60);
      expect(r.kcal, closeTo(245, 1e-9));
      expect(r.estimate, isTrue);
    });
    test('watch calories win', () {
      final r = workoutKcal(
        type: 'Strength',
        minutes: 30,
        avgHr: 140,
        kg: 75,
        age: 28,
        male: true,
        watchKcal: 321,
      );
      expect(r.source, 'watch');
      expect(r.rounded, 321);
    });
    test('Keytel never below zero', () {
      expect(
        keytelPerMinute(hr: 90, kg: 200, age: 10, male: false),
        greaterThanOrEqualTo(0),
      );
    });
  });

  test('§5.10 steps 8000, 75 kg → 300', () {
    expect(stepsKcal(8000, 75), closeTo(300, 1e-9));
  });

  group('§5.11 burned today', () {
    test('watch active kcal wins', () {
      expect(
        activeKcal(
          watchActiveKcal: 420,
          steps: 8000,
          kg: 75,
          sessionKcal: [200],
        ),
        420,
      );
    });
    test('else steps + sessions', () {
      final a = activeKcal(steps: 8000, kg: 75, sessionKcal: [197]);
      expect(a, closeTo(497, 1e-9));
      expect(burnedToday(bmr: 1708.75, active: a), closeTo(2205.75, 1e-9));
    });
  });
}
