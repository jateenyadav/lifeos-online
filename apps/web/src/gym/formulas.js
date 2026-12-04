/*
 * Gym formulas, exactly as docs/GYM.md §5. The phone app uses the same ones,
 * so keep both in step (test vectors live in src/test/gym-formulas.test.js).
 * Functions return raw numbers; round only for display (round1).
 */

export const LB_PER_KG = 2.20462;

export const round1 = (value) =>
  value == null || Number.isNaN(value) ? null : Math.round(value * 10) / 10;

const num = (value) =>
  value === '' || value == null || Number.isNaN(Number(value))
    ? null
    : Number(value);

/** §5.1 Estimated 1-rep max (Epley). Only for 1..12 reps, else null. */
export function e1rm(weightKg, reps) {
  const w = num(weightKg);
  const r = num(reps);
  if (w == null || r == null || w <= 0 || r < 1 || r > 12) return null;
  return r === 1 ? w : w * (1 + r / 30);
}

/** e1RM of one logged set. Warm-up sets never count. */
export const setE1rm = (set) =>
  set && !set.warmup ? e1rm(set.weightKg, set.reps) : null;

/** A set counts for volume and records when it is done and not a warm-up. */
export const workingSet = (set) => Boolean(set?.done && !set.warmup);

/** §5.2 Volume: weightKg × reps over done, non-warm-up sets. */
export function volume(sets = []) {
  return sets.reduce(
    (sum, set) =>
      workingSet(set)
        ? sum + (num(set.weightKg) ?? 0) * (num(set.reps) ?? 0)
        : sum,
    0,
  );
}
export const sessionVolume = (session) =>
  (session?.entries ?? []).reduce((sum, entry) => sum + volume(entry.sets), 0);

/**
 * §5.3 Personal best: the set's e1RM beats every earlier e1RM for that exercise,
 * or its weight beats the heaviest earlier weight for the same rep count.
 * `earlier` = earlier working sets of the same exercise. With no earlier sets
 * there is nothing to beat, so it is not a PR (it is a first time).
 */
export function isPr(set, earlier = []) {
  if (!workingSet(set)) return false;
  const weight = num(set.weightKg);
  if (weight == null || weight <= 0) return false;
  const previous = earlier.filter(
    (other) => workingSet(other) && num(other.weightKg) > 0,
  );
  if (!previous.length) return false;
  const mine = setE1rm(set);
  if (mine != null) {
    const best = Math.max(
      ...previous.map((other) => setE1rm(other) ?? -Infinity),
    );
    if (mine > best + 1e-9) return true;
  }
  const sameReps = previous.filter(
    (other) => num(other.reps) === num(set.reps),
  );
  if (!sameReps.length) return false;
  return weight > Math.max(...sameReps.map((other) => num(other.weightKg)));
}

/** §5.4 Age. */
export const ageFrom = (birthYear, year = new Date().getFullYear()) =>
  birthYear ? year - birthYear : null;

/**
 * §5.5 BMR (Mifflin-St Jeor). Needs weight, height and age.
 * Unknown sex uses the midpoint of the two constants (−78).
 */
export function bmr({ sex, weightKg, heightCm, age }) {
  if (!weightKg || !heightCm || age == null) return null;
  const constant = sex === 'male' ? 5 : sex === 'female' ? -161 : -78;
  return 10 * weightKg + 6.25 * heightCm - 5 * age + constant;
}

export const activityFactors = {
  low: 1.2,
  light: 1.375,
  moderate: 1.55,
  high: 1.725,
};

/** §5.6 Daily energy estimate. */
export const tdee = (bmrValue, activity = 'light') =>
  bmrValue == null ? null : bmrValue * (activityFactors[activity] ?? 1.375);

/** The lowest target ever offered (§5.7 and §6). */
export const floorFor = (sex, bmrValue) =>
  Math.max(bmrValue ?? 0, sex === 'female' ? 1200 : 1500);

/** §5.7 Calorie target with the floor, rounded to the nearest 10. */
export function calorieTarget({
  tdee: energy,
  bmr: base,
  goal = 'maintain',
  sex,
}) {
  if (energy == null) return null;
  let target = energy;
  if (goal === 'gain') target = energy + 300;
  if (goal === 'lose') target = energy - Math.min(500, 0.2 * energy);
  return Math.round(Math.max(target, floorFor(sex, base)) / 10) * 10;
}

/** §5.8 Protein target, g per day (and the range shown next to it). */
export const proteinTarget = (weightKg) => (weightKg ? 1.6 * weightKg : null);
export const proteinRange = (weightKg) =>
  weightKg ? [1.2 * weightKg, 2 * weightKg] : null;

/** Everything the screens need from a profile, in one place. */
export function energyPlan(profile = {}, year = new Date().getFullYear()) {
  const age = ageFrom(profile.birthYear, year);
  const base = bmr({ ...profile, age });
  const energy = tdee(base, profile.activity ?? 'light');
  return {
    age,
    bmr: base,
    tdee: energy,
    target: calorieTarget({
      tdee: energy,
      bmr: base,
      goal: profile.goal ?? 'maintain',
      sex: profile.sex,
    }),
    floor: floorFor(profile.sex, base),
    protein: proteinTarget(profile.weightKg),
    proteinRange: proteinRange(profile.weightKg),
  };
}

export const metValues = {
  Strength: 3.5,
  Cardio: 7,
  Mobility: 2.5,
  Other: 3.5,
};

/** Minutes between startedAt and endedAt (or now for a running session). */
export function sessionMinutes(session, now = Date.now()) {
  if (!session?.startedAt) return session?.quick ? 10 : null;
  const start = Date.parse(session.startedAt);
  const end = session.endedAt ? Date.parse(session.endedAt) : now;
  if (Number.isNaN(start) || Number.isNaN(end) || end <= start) return 0;
  return (end - start) / 60000;
}

/** §5.9 Keytel heart-rate calories per minute (min 0). */
export function keytelPerMinute({ sex, hr, weightKg, age }) {
  const value =
    sex === 'male'
      ? (-55.0969 + 0.6309 * hr + 0.1988 * weightKg + 0.2017 * age) / 4.184
      : (-20.4022 + 0.4472 * hr - 0.1263 * weightKg + 0.074 * age) / 4.184;
  return Math.max(0, value);
}

/**
 * §5.9 Workout calories → { kcal, source, estimate }.
 * Watch or hand-typed calories win; then heart rate (Keytel); then MET.
 */
export function workoutKcal(
  session,
  profile = {},
  { minutes, year = new Date().getFullYear() } = {},
) {
  if (
    session?.kcal != null &&
    (session.kcalSource === 'watch' || session.kcalSource === 'manual')
  )
    return { kcal: session.kcal, source: session.kcalSource, estimate: false };
  const mins = minutes ?? sessionMinutes(session);
  if (mins == null) return { kcal: null, source: null, estimate: false };
  const age = ageFrom(profile.birthYear, year);
  if (session?.avgHr >= 90 && profile.sex && profile.weightKg && age != null)
    return {
      kcal:
        keytelPerMinute({
          sex: profile.sex,
          hr: session.avgHr,
          weightKg: profile.weightKg,
          age,
        }) * mins,
      source: 'hr',
      estimate: false,
    };
  const kg = profile.weightKg || 70;
  const type = session?.type ?? 'Strength';
  const met = metValues[type] ?? 3.5;
  return {
    kcal: met * kg * (mins / 60),
    source: 'met',
    estimate: !profile.weightKg,
  };
}

/** §5.10 Steps calories, used only when the watch gave no active calories. */
export const stepsKcal = (steps, weightKg) =>
  (steps || 0) * (weightKg || 70) * 0.0005;

/** §5.11 Calories burned today: BMR + active. */
export function burnedToday({
  bmr: base,
  health,
  sessionKcals = [],
  weightKg,
}) {
  const active =
    health?.activeKcal != null
      ? health.activeKcal
      : stepsKcal(health?.steps, weightKg) +
        sessionKcals.reduce((sum, value) => sum + (value || 0), 0);
  return { total: (base ?? 0) + active, active, hasBmr: base != null };
}

/* ---------- Dates, weeks and the streak (§7.2) ---------- */

const pad = (n) => String(n).padStart(2, '0');
export const dayKey = (date = new Date()) =>
  `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
export const fromKey = (key) => new Date(`${key}T12:00:00`);
export function addDays(key, days) {
  const date = fromKey(key);
  date.setDate(date.getDate() + days);
  return dayKey(date);
}
/** Monday of the week that holds this day. */
export function weekStart(key) {
  const date = fromKey(key);
  const offset = (date.getDay() + 6) % 7;
  date.setDate(date.getDate() - offset);
  return dayKey(date);
}

/**
 * Week streak: consecutive Mon–Sun weeks with gym days ≥ goal.
 * The current week adds 1 once it reaches the goal, and never breaks the streak while it runs.
 */
export function weekStreak(gymDays, goal = 4, today = dayKey()) {
  const days = gymDays instanceof Set ? gymDays : new Set(gymDays);
  const count = (monday) => {
    let total = 0;
    for (let i = 0; i < 7; i++) if (days.has(addDays(monday, i))) total++;
    return total;
  };
  const current = weekStart(today);
  let streak = count(current) >= goal ? 1 : 0;
  let monday = addDays(current, -7);
  for (let guard = 0; guard < 520 && count(monday) >= goal; guard++) {
    streak++;
    monday = addDays(monday, -7);
  }
  return streak;
}

export const gymDaysInMonth = (gymDays, month) =>
  [...gymDays].filter((key) => key.startsWith(month)).length;

/* ---------- Units ---------- */

export const toUnit = (kg, units = 'kg') =>
  kg == null ? null : units === 'lb' ? round1(kg * LB_PER_KG) : round1(kg);
export const fromUnit = (value, units = 'kg') => {
  const n = num(value);
  if (n == null) return null;
  return round1(units === 'lb' ? n / LB_PER_KG : n);
};
