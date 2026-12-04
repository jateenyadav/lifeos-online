import { describe, expect, test } from 'vitest';
import {
  addDays,
  ageFrom,
  bmr,
  burnedToday,
  calorieTarget,
  e1rm,
  energyPlan,
  fromUnit,
  gymDaysInMonth,
  isPr,
  proteinRange,
  proteinTarget,
  round1,
  setE1rm,
  stepsKcal,
  tdee,
  toUnit,
  volume,
  weekStart,
  weekStreak,
  workoutKcal,
} from '../gym/formulas.js';

const set = (reps, weightKg, extra = {}) => ({
  reps,
  weightKg,
  warmup: false,
  done: true,
  ...extra,
});

describe('GYM.md §5 test vectors', () => {
  test('5.1 e1RM (Epley)', () => {
    expect(round1(e1rm(100, 5))).toBe(116.7);
    expect(e1rm(80, 1)).toBe(80);
    expect(e1rm(60, 13)).toBeNull();
    expect(e1rm(60, 0)).toBeNull();
    expect(setE1rm(set(5, 100, { warmup: true }))).toBeNull();
  });

  test('5.2 volume counts done, non-warm-up sets only', () => {
    expect(
      volume([
        set(5, 100),
        set(10, 20, { warmup: true }),
        set(8, 50, { done: false }),
        set(8, 50),
      ]),
    ).toBe(900);
  });

  test('5.3 PR: beats every earlier e1RM, or heavier for the same reps', () => {
    const earlier = [set(8, 50), set(5, 60)];
    expect(isPr(set(8, 55), earlier)).toBe(true);
    expect(isPr(set(8, 50), earlier)).toBe(false);
    expect(isPr(set(3, 60), earlier)).toBe(false);
    // Same reps, heavier weight, even though the e1RM is lower than the best.
    expect(isPr(set(15, 30), [set(15, 25), set(5, 100)])).toBe(true);
    expect(isPr(set(8, 80, { warmup: true }), earlier)).toBe(false);
    expect(isPr(set(8, 80, { done: false }), earlier)).toBe(false);
    expect(isPr(set(8, 80), [])).toBe(false);
  });

  test('5.4–5.6 age, BMR and TDEE', () => {
    expect(ageFrom(1998, 2026)).toBe(28);
    expect(
      bmr({ sex: 'male', weightKg: 75, heightCm: 175, age: 28 }),
    ).toBeCloseTo(1708.75, 6);
    expect(
      bmr({ sex: 'female', weightKg: 50, heightCm: 155, age: 28 }),
    ).toBeCloseTo(1167.75, 6);
    expect(round1(tdee(1708.75, 'moderate'))).toBe(2648.6);
    expect(bmr({ sex: 'male', weightKg: null, heightCm: 175, age: 28 })).toBe(
      null,
    );
  });

  test('5.7 calorie target with the floor, rounded to 10', () => {
    expect(
      calorieTarget({
        tdee: tdee(1708.75, 'moderate'),
        bmr: 1708.75,
        goal: 'lose',
        sex: 'male',
      }),
    ).toBe(2150);
    expect(
      calorieTarget({
        tdee: tdee(1167.75, 'low'),
        bmr: 1167.75,
        goal: 'lose',
        sex: 'female',
      }),
    ).toBe(1200);
    expect(
      calorieTarget({ tdee: 2000, bmr: 1400, goal: 'gain', sex: 'male' }),
    ).toBe(2300);
    // Unknown sex uses the 1500 floor.
    expect(
      calorieTarget({ tdee: 1500, bmr: 1100, goal: 'lose', sex: null }),
    ).toBe(1500);
  });

  test('5.8 protein target and range', () => {
    expect(proteinTarget(75)).toBe(120);
    expect(proteinRange(75)).toEqual([90, 150]);
  });

  test('5.9 workout calories: Keytel, MET and the 70 kg estimate', () => {
    const start = '2026-12-01T18:00:00.000Z';
    const end = '2026-12-01T18:30:00.000Z';
    const male = { sex: 'male', weightKg: 75, birthYear: 1998 };
    const female = { sex: 'female', weightKg: 60, birthYear: 1998 };
    const hr = { type: 'Strength', avgHr: 140, startedAt: start, endedAt: end };
    const m = workoutKcal(hr, male, { year: 2026 });
    expect(round1(m.kcal)).toBe(385.7);
    expect(m.source).toBe('hr');
    expect(round1(workoutKcal(hr, female, { year: 2026 }).kcal)).toBe(263.1);
    const met = workoutKcal({ type: 'Strength' }, male, { minutes: 45 });
    expect(round1(met.kcal)).toBe(196.9);
    expect(met.source).toBe('met');
    expect(met.estimate).toBe(false);
    const unknown = workoutKcal({ type: 'Strength' }, {}, { minutes: 45 });
    expect(round1(unknown.kcal)).toBe(183.8);
    expect(unknown.estimate).toBe(true);
    // Low heart rate falls back to MET.
    expect(workoutKcal({ ...hr, avgHr: 80 }, male, { year: 2026 }).source).toBe(
      'met',
    );
    expect(workoutKcal({ kcal: 250, kcalSource: 'watch' }, male).kcal).toBe(
      250,
    );
  });

  test('5.10–5.11 steps calories and calories burned today', () => {
    expect(stepsKcal(8000, 75)).toBe(300);
    expect(
      burnedToday({
        bmr: 1708.75,
        health: { steps: 8000 },
        sessionKcals: [200],
        weightKg: 75,
      }).total,
    ).toBeCloseTo(2208.75, 6);
    expect(
      burnedToday({
        bmr: 1708.75,
        health: { steps: 8000, activeKcal: 420 },
        sessionKcals: [200],
        weightKg: 75,
      }).total,
    ).toBeCloseTo(2128.75, 6);
  });

  test('energyPlan joins it up from a profile', () => {
    const plan = energyPlan(
      {
        sex: 'male',
        birthYear: 1998,
        heightCm: 175,
        weightKg: 75,
        activity: 'moderate',
        goal: 'lose',
      },
      2026,
    );
    expect(plan.target).toBe(2150);
    expect(plan.protein).toBe(120);
  });

  test('units: kg ↔ lb with 1 decimal', () => {
    expect(toUnit(100, 'lb')).toBe(220.5);
    expect(fromUnit(220.5, 'lb')).toBe(100);
    expect(toUnit(52.5, 'kg')).toBe(52.5);
  });
});

describe('§7.2 week streak', () => {
  // 2026-12-02 is a Wednesday; its week starts Monday 2026-11-30.
  const today = '2026-12-02';
  const monday = weekStart(today);
  const week = (offset, days) =>
    days.map((d) => addDays(monday, offset * 7 + d));

  test('weeks run Monday to Sunday', () => {
    expect(monday).toBe('2026-11-30');
    expect(weekStart('2026-12-06')).toBe('2026-11-30');
    expect(weekStart('2026-12-07')).toBe('2026-12-07');
  });

  test('the current week never breaks the streak while it runs', () => {
    const days = [...week(-1, [0, 2]), ...week(-2, [1, 4])];
    expect(weekStreak(days, 2, today)).toBe(2);
  });

  test('the current week adds one once it reaches the goal', () => {
    const days = [...week(0, [0, 1]), ...week(-1, [0, 2]), ...week(-2, [1, 4])];
    expect(weekStreak(days, 2, today)).toBe(3);
  });

  test('a short past week ends the streak', () => {
    const days = [...week(-1, [0, 2]), ...week(-2, [1]), ...week(-3, [0, 1])];
    expect(weekStreak(days, 2, today)).toBe(1);
    expect(weekStreak([], 2, today)).toBe(0);
  });

  test('gym days this month', () => {
    expect(
      gymDaysInMonth(
        new Set(['2026-12-01', '2026-12-02', '2026-11-30']),
        '2026-12',
      ),
    ).toBe(2);
  });
});
