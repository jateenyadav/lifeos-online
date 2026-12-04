/**
 * Gym sync records (docs/GYM.md §3): the envelope and the `data` shape of every collection.
 * Objects are strict (unknown keys are refused). Weights are rounded to 1 decimal, nothing else
 * is changed, so what a client sends is what comes back.
 */
import { z } from 'zod';
import { ApiError } from '../auth.js';

export const gymLimits = {
  changesPerCall: 500,
  dataBytes: 64 * 1024,
  recordsPerCollection: 20000,
  pageSize: 1000,
  tombstoneDays: 90,
};

export const gymCollections = [
  'profile',
  'exercise',
  'template',
  'session',
  'food',
  'meal',
  'day',
  'health',
  'body',
];

/** Categories used by free-exercise-db (shared/gym/exercises.json). */
export const exerciseCategories = [
  'strength',
  'stretching',
  'plyometrics',
  'strongman',
  'powerlifting',
  'cardio',
  'olympic weightlifting',
];

const uuidV4 =
  /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
const date = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use a valid date (YYYY-MM-DD).')
  .refine((value) => {
    const parsed = new Date(`${value}T12:00:00Z`);
    return (
      !Number.isNaN(parsed.getTime()) &&
      parsed.toISOString().slice(0, 10) === value
    );
  }, 'Use a valid date (YYYY-MM-DD).');
const time = z
  .string()
  .regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Use HH:mm for the time.');
const instant = z.iso.datetime({ offset: true, local: true });
const uuid = z.string().regex(uuidV4, 'Use a lowercase UUID v4.');
/** A dataset exercise id (such as `Barbell_Squat`) or a user-made exercise's UUID. */
const exerciseId = z
  .string()
  .regex(/^[A-Za-z0-9_-]{1,80}$/, 'Use a valid exercise id.');
/** A built-in food (`in:...`) or a user-made food's UUID. */
const foodId = z.union([
  z.string().regex(/^in:[a-z0-9_]{1,80}$/, 'Use a valid food id.'),
  uuid,
]);
const name = (max) => z.string().min(1).max(max).regex(/\S/, 'Enter a name.');
const text = (max) => z.string().max(max).default('');
const int = (min, max) => z.number().int().min(min).max(max);
const num = (min, max) => z.number().min(min).max(max);
/** Weights are stored in kg with at most 1 decimal; extra decimals are rounded. */
const kg = (min, max) =>
  num(min, max).transform((value) => Math.round(value * 10) / 10);
const nullable = (schema) => schema.nullable().default(null);
const birthYear = z
  .number()
  .int()
  .min(1920)
  .refine(
    (year) => year <= new Date().getFullYear() - 10,
    'Birth year is too recent.',
  );

const set = z
  .object({
    reps: nullable(int(0, 200)),
    weightKg: nullable(kg(0, 1000)),
    durationSec: nullable(int(0, 86400)),
    distanceM: nullable(num(0, 200000)),
    warmup: z.boolean().default(false),
    done: z.boolean().default(false),
  })
  .strict();

export const gymDataSchemas = {
  profile: z
    .object({
      sex: nullable(z.enum(['male', 'female'])),
      birthYear: nullable(birthYear),
      heightCm: nullable(num(100, 250)),
      weightKg: nullable(kg(25, 300)),
      activity: z.enum(['low', 'light', 'moderate', 'high']).default('light'),
      goal: z.enum(['maintain', 'lose', 'gain']).default('maintain'),
      stepGoal: int(1000, 50000).default(8000),
      gymDaysPerWeek: int(1, 7).default(4),
      units: z.enum(['kg', 'lb']).default('kg'),
      restSeconds: int(15, 600).default(90),
      nudge: z.enum(['firm', 'gentle', 'fun']).default('firm'),
    })
    .strict(),
  exercise: z
    .object({
      name: name(80),
      category: z.enum(exerciseCategories),
      equipment: nullable(z.string().min(1).max(40)),
      primaryMuscles: z.array(z.string().min(1).max(40)).max(6).default([]),
      secondaryMuscles: z.array(z.string().min(1).max(40)).max(6).default([]),
      instructions: z.array(z.string().max(300)).max(20).default([]),
      notes: text(1000),
    })
    .strict(),
  template: z
    .object({
      name: name(60),
      items: z
        .array(
          z
            .object({
              exerciseId,
              sets: int(1, 10),
              reps: nullable(int(1, 100)),
              weightKg: nullable(kg(0, 1000)),
            })
            .strict(),
        )
        .max(30)
        .default([]),
    })
    .strict(),
  session: z
    .object({
      date,
      title: name(80),
      type: z.enum(['Strength', 'Cardio', 'Mobility', 'Other']),
      startedAt: nullable(instant),
      endedAt: nullable(instant),
      quick: z.boolean().default(false),
      note: text(2000),
      entries: z
        .array(
          z
            .object({
              exerciseId,
              note: text(500),
              sets: z.array(set).max(30).default([]),
            })
            .strict(),
        )
        .max(40)
        .default([]),
      avgHr: nullable(int(30, 230)),
      maxHr: nullable(int(30, 230)),
      kcal: nullable(int(0, 5000)),
      kcalSource: nullable(z.enum(['hr', 'met', 'watch', 'manual'])),
    })
    .strict(),
  food: z
    .object({
      name: name(80),
      serving: name(40),
      grams: nullable(num(0, 10000)),
      kcal: num(0, 5000),
      proteinG: num(0, 500),
      carbsG: num(0, 500),
      fatG: num(0, 500),
      barcode: nullable(z.string().min(1).max(32)),
    })
    .strict(),
  meal: z
    .object({
      date,
      time,
      slot: z.enum(['breakfast', 'lunch', 'snack', 'dinner']),
      foodId,
      name: name(80),
      qty: num(0.25, 20),
      // Totals for this qty: up to 20 servings of a 5000 kcal / 500 g food.
      kcal: num(0, 100000),
      proteinG: num(0, 10000),
      carbsG: num(0, 10000),
      fatG: num(0, 10000),
    })
    .strict(),
  day: z
    .object({
      gym: z.boolean().default(false),
      food: z.boolean().default(false),
      steps: z.boolean().default(false),
      note: text(2000),
    })
    .strict(),
  health: z
    .object({
      steps: int(0, 200000),
      activeKcal: nullable(int(0, 20000)),
      totalKcal: nullable(int(0, 30000)),
      avgHr: nullable(int(20, 250)),
      restingHr: nullable(int(20, 250)),
      maxHr: nullable(int(20, 250)),
      distanceM: nullable(int(0, 1000000)),
      source: z.enum(['health_connect', 'phone', 'manual']),
      syncedAt: instant,
    })
    .strict(),
  body: z
    .object({
      date,
      weightKg: kg(25, 300),
      waistCm: nullable(num(40, 200)),
    })
    .strict(),
};

const idSchemas = {
  profile: z.literal('me', { error: 'The profile id is "me".' }),
  day: date,
  health: date,
};

const envelope = z
  .object({
    col: z.enum(gymCollections),
    id: z.string().min(1).max(64),
    updatedAt: z.number().int().min(0).max(Number.MAX_SAFE_INTEGER),
    deleted: z.boolean().default(false),
    data: z.record(z.string(), z.unknown()).default({}),
  })
  .strict();

export const syncBodySchema = z
  .object({
    cursor: z.number().int().min(0).max(Number.MAX_SAFE_INTEGER).default(0),
    changes: z
      .array(z.unknown())
      .max(
        gymLimits.changesPerCall,
        `Send at most ${gymLimits.changesPerCall} changes per call.`,
      )
      .default([]),
  })
  .strict();

/** A 400 that names the change it is about: `{ error, index }`. */
export function changeError(index, message) {
  return Object.assign(new ApiError(400, message), { details: { index } });
}

const describe = (error, prefix) => {
  const issue = error.issues[0];
  const path = [prefix, ...(issue?.path ?? [])]
    .filter((part) => part !== '')
    .map((part, i) =>
      typeof part === 'number' ? `[${part}]` : i ? `.${part}` : part,
    )
    .join('');
  const message = issue?.message ?? 'Invalid value.';
  return path ? `${path}: ${message}` : message;
};

/**
 * Validates one change and returns it cleaned: `{ col, id, updatedAt, deleted, data }`.
 * Tombstones skip the data schema and are stored with `data: {}`.
 * Throws a 400 with `index` on the first problem.
 */
export function parseChange(raw, index) {
  const head = envelope.safeParse(raw);
  if (!head.success) throw changeError(index, describe(head.error, ''));
  const { col, id, updatedAt, deleted } = head.data;
  const idCheck = (idSchemas[col] ?? uuid).safeParse(id);
  if (!idCheck.success) throw changeError(index, describe(idCheck.error, 'id'));
  if (deleted) return { col, id, updatedAt, deleted: true, data: {} };
  const parsed = gymDataSchemas[col].safeParse(head.data.data);
  if (!parsed.success) throw changeError(index, describe(parsed.error, 'data'));
  if (
    Buffer.byteLength(JSON.stringify(parsed.data), 'utf8') > gymLimits.dataBytes
  )
    throw changeError(index, 'data: This record is larger than 64 KB.');
  return { col, id, updatedAt, deleted: false, data: parsed.data };
}

/**
 * Shared by both stores: after finding which incoming changes create a new record, refuse the
 * whole call when a collection would pass the per-user limit. `countFor(col)` may be async and
 * is called once per collection that gets new records.
 */
export async function checkRecordLimit(changes, isNew, countFor) {
  const added = new Map();
  const counts = new Map();
  for (const [index, change] of changes.entries()) {
    if (!isNew(change)) continue;
    if (!counts.has(change.col))
      counts.set(change.col, await countFor(change.col));
    const keys = added.get(change.col) ?? new Set();
    keys.add(change.id);
    added.set(change.col, keys);
    if (counts.get(change.col) + keys.size > gymLimits.recordsPerCollection)
      throw changeError(
        index,
        `You can keep at most ${gymLimits.recordsPerCollection} ${change.col} records.`,
      );
  }
}
