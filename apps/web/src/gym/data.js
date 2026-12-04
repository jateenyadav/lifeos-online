/*
 * Read-side helpers for the Gym screens: profile defaults, per-day views,
 * exercise history, food totals, the §6 food rules and the §7.1 nudge lines.
 */
import {
  addDays,
  dayKey,
  energyPlan,
  isPr,
  round1,
  sessionVolume,
  setE1rm,
  workingSet,
  workoutKcal,
} from './formulas.js';

export const profileDefaults = {
  sex: null,
  birthYear: null,
  heightCm: null,
  weightKg: null,
  activity: 'light',
  goal: 'maintain',
  stepGoal: 8000,
  gymDaysPerWeek: 4,
  units: 'kg',
  restSeconds: 90,
  nudge: 'firm',
};
export const profileOf = (store) => {
  const row = store.get('profile', 'me') ?? {};
  const out = { ...profileDefaults };
  for (const key of Object.keys(profileDefaults))
    if (row[key] !== undefined) out[key] = row[key];
  return out;
};

export const slots = [
  { id: 'breakfast', label: 'Breakfast' },
  { id: 'lunch', label: 'Lunch' },
  { id: 'snack', label: 'Snack' },
  { id: 'dinner', label: 'Dinner' },
];
export const sessionTypes = ['Strength', 'Cardio', 'Mobility', 'Other'];

export const emptySet = (values = {}) => ({
  reps: null,
  weightKg: null,
  durationSec: null,
  distanceM: null,
  warmup: false,
  done: false,
  ...values,
});

const byStart = (a, b) =>
  b.date.localeCompare(a.date) ||
  String(b.startedAt ?? '').localeCompare(String(a.startedAt ?? ''));
export const sessionsOf = (store) => [...store.list('session')].sort(byStart);

/** Dates with gym done: a session that day, or the hand tick. */
export function gymDaySet(store) {
  const days = new Set(store.list('session').map((s) => s.date));
  for (const day of store.list('day')) if (day.gym) days.add(day.id);
  return days;
}
export function dayInfo(store, date, profile = profileOf(store)) {
  const day = store.get('day', date);
  const health = store.get('health', date);
  const sessions = store.list('session').filter((s) => s.date === date);
  const meals = store.list('meal').filter((m) => m.date === date);
  return {
    date,
    day,
    health,
    sessions,
    meals,
    gym: Boolean(day?.gym) || sessions.length > 0,
    steps: Boolean(
      day?.steps || (health?.steps != null && health.steps >= profile.stepGoal),
    ),
    food: Boolean(day?.food),
    note: day?.note ?? '',
  };
}

export const dayRecord = (store, date) => ({
  gym: false,
  food: false,
  steps: false,
  note: '',
  ...(store.get('day', date) ?? {}),
});

/** Earlier working sets of one exercise, before a session (by date, then start). */
export function earlierSets(store, exerciseId, session) {
  const sets = [];
  for (const other of store.list('session')) {
    if (other.id === session?.id) continue;
    const before =
      !session ||
      other.date < session.date ||
      (other.date === session.date &&
        String(other.startedAt ?? '') < String(session.startedAt ?? ''));
    if (!before) continue;
    for (const entry of other.entries ?? [])
      if (entry.exerciseId === exerciseId)
        sets.push(...(entry.sets ?? []).filter(workingSet));
  }
  return sets;
}

/** PR flags for every set of an entry: earlier sessions plus earlier sets in this one. */
export function prFlags(store, session, entryIndex) {
  const entry = session.entries[entryIndex];
  const history = earlierSets(store, entry.exerciseId, session);
  // Earlier entries of the same exercise in this session also count.
  session.entries.slice(0, entryIndex).forEach((other) => {
    if (other.exerciseId === entry.exerciseId)
      history.push(...other.sets.filter(workingSet));
  });
  const flags = [];
  entry.sets.forEach((set) => {
    flags.push(isPr(set, history));
    if (workingSet(set)) history.push(set);
  });
  return flags;
}

/** The most recent earlier entry of this exercise, for "same as last time". */
export function lastEntry(store, exerciseId, session) {
  const sorted = sessionsOf(store);
  for (const other of sorted) {
    if (other.id === session?.id) continue;
    if (session && other.date > session.date) continue;
    const entry = (other.entries ?? []).find(
      (e) => e.exerciseId === exerciseId && e.sets?.length,
    );
    if (entry) return { session: other, entry };
  }
  return null;
}

/** Per-session best for one exercise: [{ date, e1rm, weight, volume }], oldest first. */
export function exerciseHistory(store, exerciseId) {
  const rows = [];
  for (const session of store.list('session')) {
    const sets = (session.entries ?? [])
      .filter((e) => e.exerciseId === exerciseId)
      .flatMap((e) => e.sets ?? [])
      .filter(workingSet);
    if (!sets.length) continue;
    const e1rms = sets.map(setE1rm).filter((v) => v != null);
    const weights = sets.map((s) => s.weightKg).filter((v) => v > 0);
    rows.push({
      date: session.date,
      sessionId: session.id,
      e1rm: e1rms.length ? Math.max(...e1rms) : null,
      weight: weights.length ? Math.max(...weights) : null,
      sets: sets.length,
      volume: sets.reduce((s, x) => s + (x.weightKg ?? 0) * (x.reps ?? 0), 0),
    });
  }
  return rows.sort((a, b) => a.date.localeCompare(b.date));
}

/** Stored kcal for a session, or the §5.9 estimate. */
export function sessionKcal(session, profile) {
  if (session.kcal != null && session.kcalSource)
    return { kcal: session.kcal, source: session.kcalSource, estimate: false };
  return workoutKcal(session, profile);
}

export function burnedOn(store, date, profile, plan = energyPlan(profile)) {
  const info = dayInfo(store, date, profile);
  const sessionKcals = info.sessions.map(
    (s) => sessionKcal(s, profile).kcal ?? 0,
  );
  const active =
    info.health?.activeKcal != null
      ? info.health.activeKcal
      : (info.health?.steps ?? 0) * (profile.weightKg || 70) * 0.0005 +
        sessionKcals.reduce((a, b) => a + b, 0);
  return {
    total: plan.bmr != null ? plan.bmr + active : null,
    active,
  };
}

export function totals(meals) {
  const sum = { kcal: 0, proteinG: 0, carbsG: 0, fatG: 0 };
  for (const meal of meals)
    for (const key of Object.keys(sum)) sum[key] += Number(meal[key]) || 0;
  return sum;
}

/** A meal record for `qty` servings of a food. Totals are copied at log time (§3.6). */
export function mealFrom(food, { qty = 1, date, slot, time }) {
  const q = Math.min(20, Math.max(0.25, qty));
  return {
    date,
    time,
    slot,
    foodId: food.id,
    name: food.name.slice(0, 80),
    qty: q,
    kcal: Math.round(food.kcal * q),
    proteinG: round1(food.proteinG * q),
    carbsG: round1(food.carbsG * q),
    fatG: round1(food.fatG * q),
  };
}
/** Same meal, new quantity: scale from the per-serving values it was logged with. */
export function rescaleMeal(meal, qty) {
  const q = Math.min(20, Math.max(0.25, qty));
  const per = (key) => (meal.qty ? (Number(meal[key]) || 0) / meal.qty : 0);
  return {
    ...meal,
    qty: q,
    kcal: Math.round(per('kcal') * q),
    proteinG: round1(per('proteinG') * q),
    carbsG: round1(per('carbsG') * q),
    fatG: round1(per('fatG') * q),
  };
}

export const CALM_LINE =
  'You ate less than your body uses at rest today. Have a proper meal.';
export const OVER_LINE = "That's okay. Next meal, back to normal.";

/**
 * §6: the calm line shows for a past day (or today after 21:00) when at least one meal
 * is logged and eaten kcal is below BMR. Returns null otherwise. Never praise low intake.
 */
export function lowIntakeLine({ date, today, hour, eaten, mealCount, bmr }) {
  if (!mealCount || bmr == null) return null;
  const counts = date < today || (date === today && hour >= 21);
  return counts && eaten < bmr ? CALM_LINE : null;
}
export const overTargetLine = (eaten, target) =>
  target != null && eaten > target ? OVER_LINE : null;

export const nudges = {
  firm: {
    todo: [
      'No deals today. Clothes on. Ten minutes.',
      'Show up first. Decide later.',
      'Ten minutes counts. Start the timer.',
      "You don't need to feel like it. You need your shoes.",
    ],
    done: [
      'Done. Same again next time.',
      'That is how it is built. One session at a time.',
    ],
  },
  gentle: {
    todo: [
      'A short session still counts. Ten minutes is enough today.',
      'Move a little, in whatever way feels right today.',
      'Whenever you are ready, the Quick session is one tap away.',
    ],
    done: [
      'You showed up today. That matters.',
      'Nice work. Rest well tonight.',
    ],
  },
  fun: {
    todo: [
      'Your muscles sent a calendar invite. Accept it?',
      'Plot twist: you go to the gym today.',
      'The dumbbells miss you. Just saying.',
    ],
    done: ['Gym: ticked. Main character energy.', 'Look at you, showing up.'],
  },
};
/** One line per day (stable through the day), in the chosen tone. */
export function nudgeLine(tone = 'firm', done = false, date = dayKey()) {
  const lines = (nudges[tone] ?? nudges.firm)[done ? 'done' : 'todo'];
  let hash = 0;
  for (const ch of date) hash = (hash * 31 + ch.charCodeAt(0)) >>> 0;
  return lines[hash % lines.length];
}

export const sessionTotals = (session, profile) => ({
  volume: sessionVolume(session),
  kcal: sessionKcal(session, profile),
});

export const lastNDays = (count, today = dayKey()) =>
  Array.from({ length: count }, (_, i) => addDays(today, i - count + 1));

/** "kg" or "lb" label */
export const unitLabel = (units) => (units === 'lb' ? 'lb' : 'kg');

export const nowTime = (date = new Date()) =>
  `${String(date.getHours()).padStart(2, '0')}:${String(date.getMinutes()).padStart(2, '0')}`;

export const shortDay = (key) =>
  new Date(`${key}T12:00:00`).toLocaleDateString('en-IN', {
    day: 'numeric',
    month: 'short',
  });
export const longDay = (key) =>
  new Date(`${key}T12:00:00`).toLocaleDateString('en-IN', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  });
