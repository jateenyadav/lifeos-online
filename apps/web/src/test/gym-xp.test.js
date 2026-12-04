import { expect, test } from 'vitest';
import {
  dayNumber,
  levelFor,
  titleFor,
  xpForLevel,
  xpFromRecords,
} from '../gym/xp.js';

// The four test vectors from docs/design/LOOKS.md §3.
test('no data is 0 XP, level 1, 0 of 100', () => {
  expect(xpFromRecords()).toEqual({
    xp: 0,
    level: 1,
    title: 'Rookie',
    into: 0,
    need: 100,
  });
});

test('one full day: finished session + steps goal + ate properly + note = 180 XP', () => {
  const result = xpFromRecords({
    sessions: [
      { date: '2026-12-01', endedAt: '2026-12-01T19:00:00Z' },
      // a second session the same day adds nothing more
      { date: '2026-12-01', endedAt: '2026-12-01T20:00:00Z' },
    ],
    days: [{ id: '2026-12-01', gym: true, food: true, note: 'Felt strong' }],
    health: [{ id: '2026-12-01', steps: 9000 }],
    stepGoal: 8000,
  });
  expect(result).toMatchObject({ xp: 180, level: 2, into: 80, need: 200 });
});

test('three days of only gym ticks = 150 XP, level 2, 50 of 200', () => {
  const days = ['2026-12-01', '2026-12-02', '2026-12-03'].map((id) => ({
    id,
    gym: true,
  }));
  expect(xpFromRecords({ days })).toMatchObject({
    xp: 150,
    level: 2,
    into: 50,
    need: 200,
  });
});

test('300 XP is level 3, 0 of 300', () => {
  expect(levelFor(300)).toMatchObject({
    level: 3,
    title: 'Lifter',
    into: 0,
    need: 300,
  });
});

test('an unfinished session counts as nothing; the gym tick still gives 50', () => {
  expect(
    xpFromRecords({ sessions: [{ date: '2026-12-01', endedAt: null }] }).xp,
  ).toBe(0);
  expect(
    xpFromRecords({
      sessions: [{ date: '2026-12-01', endedAt: null }],
      days: [{ id: '2026-12-01', gym: true }],
    }).xp,
  ).toBe(50);
});

test('steps count from the tick or from health steps at the goal, never below it', () => {
  expect(xpFromRecords({ days: [{ id: '2026-12-01', steps: true }] }).xp).toBe(
    40,
  );
  expect(
    xpFromRecords({
      health: [{ id: '2026-12-01', steps: 7999 }],
      stepGoal: 8000,
    }).xp,
  ).toBe(0);
  expect(xpFromRecords({ days: [{ id: '2026-12-01', note: '   ' }] }).xp).toBe(
    0,
  );
});

test('level thresholds and titles', () => {
  expect([2, 3, 4, 5].map(xpForLevel)).toEqual([100, 300, 600, 1000]);
  expect(levelFor(99).level).toBe(1);
  expect(levelFor(100).level).toBe(2);
  expect(levelFor(xpForLevel(13)).level).toBe(13);
  expect(levelFor(xpForLevel(13) - 1).level).toBe(12);
  expect(
    [1, 2, 3, 5, 6, 9, 10, 14, 15, 40].map((level) => titleFor(level)),
  ).toEqual([
    'Rookie',
    'Rookie',
    'Lifter',
    'Lifter',
    'Grinder',
    'Grinder',
    'Beast',
    'Beast',
    'Legend',
    'Legend',
  ]);
});

test('DAY N counts from the first record, then account creation, else day 1', () => {
  expect(
    dayNumber({ dates: ['2026-12-03', '2026-11-30'], today: '2026-12-04' }),
  ).toBe(5);
  expect(
    dayNumber({ createdAt: '2026-12-04T08:00:00', today: '2026-12-04' }),
  ).toBe(1);
  expect(dayNumber({ today: '2026-12-04' })).toBe(1);
});
