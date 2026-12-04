/*
 * XP and levels (docs/design/LOOKS.md §3). Computed from the gym records every time:
 * never stored, never synced, never goes down. Nothing is taken away for a missed day,
 * and nothing here looks at calories, weight or eating less.
 */
import { dayKey } from './formulas.js';

export const XP = { session: 100, gym: 50, steps: 40, food: 30, note: 10 };

/** Total XP needed to reach `level` (L2 = 100, L3 = 300, L4 = 600, …). */
export const xpForLevel = (level) => 50 * level * (level - 1);

export function titleFor(level) {
  if (level >= 15) return 'Legend';
  if (level >= 10) return 'Beast';
  if (level >= 6) return 'Grinder';
  if (level >= 3) return 'Lifter';
  return 'Rookie';
}

/** { level, title, into, need } for a total. `into / need` is the bar. */
export function levelFor(xp) {
  const total = Math.max(0, Math.floor(Number(xp) || 0));
  // Solve 50·L·(L−1) ≤ xp for the largest L, then fix any float rounding.
  let level = Math.max(1, Math.floor((1 + Math.sqrt(1 + total / 12.5)) / 2));
  while (xpForLevel(level + 1) <= total) level++;
  while (level > 1 && xpForLevel(level) > total) level--;
  const into = total - xpForLevel(level);
  const need = xpForLevel(level + 1) - xpForLevel(level);
  return { xp: total, level, title: titleFor(level), into, need };
}

/**
 * XP from plain record lists:
 * sessions [{ date, endedAt }], days [{ id: date, gym, steps, food, note }],
 * health [{ id: date, steps }], stepGoal.
 */
export function xpFromRecords({
  sessions = [],
  days = [],
  health = [],
  stepGoal = 8000,
} = {}) {
  const byDate = new Map();
  const at = (date) => {
    if (!byDate.has(date))
      byDate.set(date, {
        finished: false,
        gym: false,
        steps: false,
        food: false,
        note: false,
      });
    return byDate.get(date);
  };
  for (const session of sessions)
    if (session?.date && session.endedAt) at(session.date).finished = true;
  for (const day of days) {
    if (!day?.id) continue;
    const entry = at(day.id);
    if (day.gym) entry.gym = true;
    if (day.steps) entry.steps = true;
    if (day.food) entry.food = true;
    if (String(day.note ?? '').trim()) entry.note = true;
  }
  for (const row of health)
    if (row?.id && row.steps != null && stepGoal > 0 && row.steps >= stepGoal)
      at(row.id).steps = true;
  let xp = 0;
  for (const entry of byDate.values()) {
    if (entry.finished) xp += XP.session;
    else if (entry.gym) xp += XP.gym;
    if (entry.steps) xp += XP.steps;
    if (entry.food) xp += XP.food;
    if (entry.note) xp += XP.note;
  }
  return levelFor(xp);
}

/** Same, read from a gym store. */
export const xpOf = (store, profile) =>
  xpFromRecords({
    sessions: store.list('session'),
    days: store.list('day'),
    health: store.list('health'),
    stepGoal: profile?.stepGoal,
  });

const daysBetween = (from, to) =>
  Math.round(
    (new Date(`${to}T12:00:00`) - new Date(`${from}T12:00:00`)) / 86400000,
  );

/**
 * "DAY N": N counts from the first gym record (day 1 is that day), or from the
 * account's creation when there are no records yet.
 */
export function dayNumber({ dates = [], createdAt, today = dayKey() } = {}) {
  const valid = dates.filter(
    (date) => typeof date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(date),
  );
  let first = valid.length ? valid.reduce((a, b) => (a < b ? a : b)) : null;
  if (!first && createdAt) {
    const made = new Date(createdAt);
    if (!Number.isNaN(made.getTime())) first = dayKey(made);
  }
  if (!first || first > today) return 1;
  return daysBetween(first, today) + 1;
}

export const gymDayNumber = (store, user, today = dayKey()) =>
  dayNumber({
    dates: [
      ...store.list('session').map((s) => s.date),
      ...store.list('day').map((d) => d.id),
      ...store.list('meal').map((m) => m.date),
      ...store.list('health').map((h) => h.id),
    ],
    createdAt: user?.createdAt,
    today,
  });
