/**
 * Gym sessions with sets, meals and body weight. These are Gym sync records (docs/GYM.md), so
 * they are checked by the same rules and reach the phone and the website with their next sync.
 */
import { randomUUID } from 'node:crypto';
import { z } from 'zod';
import { parseChange } from '../../gym/schemas.js';
import { localToMs, timeMs } from '../../money/tz.js';
import { exerciseNames, findExercise, findFood } from '../gym-library.js';
import { compact, date, range, time, ToolError } from '../input.js';

const round1 = (value) => Math.round(value * 10) / 10;
const MINUTE = 60000;
/** Used when the user does not say how long the session took. */
const SET_MINUTES = 3;

const needGym = (gym) => {
  if (!gym) throw new ToolError('Gym is not available on this server yet.');
};
/** Saves records through the same per-user queue as phone and website syncs. */
export async function saveGym({ gym, gymSerial, userId, now }, records) {
  const updatedAt = now.getTime();
  const changes = records.map((record, index) =>
    parseChange({ updatedAt, ...record }, index),
  );
  await gymSerial(userId, () => gym.apply(userId, changes));
}
const ownRecords = async ({ gym, userId }, col) =>
  (await gym.list(userId, col)).map(({ id, data }) => ({ id, ...data }));
/** A day that already happened; today when left out. */
function pastDay(day, today) {
  if (day && day > today) throw new ToolError('This day has not come yet.');
  return day ?? today;
}

const minutesOf = (session) =>
  session.startedAt && session.endedAt
    ? Math.max(
        0,
        Math.round(
          (Date.parse(session.endedAt) - Date.parse(session.startedAt)) /
            MINUTE,
        ),
      )
    : null;
function describeSets(sets) {
  const work = sets.filter((set) => !set.warmup);
  const best = (work.length ? work : sets).toSorted(
    (a, b) =>
      (b.weightKg ?? 0) - (a.weightKg ?? 0) || (b.reps ?? 0) - (a.reps ?? 0),
  )[0];
  if (!best) return 'no sets';
  const parts = [
    best.weightKg ? `${best.weightKg} kg` : '',
    best.reps ? `${best.reps} reps` : '',
    best.durationSec ? `${best.durationSec} s` : '',
    best.distanceM ? `${best.distanceM} m` : '',
  ].filter(Boolean);
  return `${sets.length} set${sets.length === 1 ? '' : 's'}${parts.length ? `, best ${parts.join(' x ')}` : ''}`;
}

function sessionOut(id, session, nameOf) {
  return compact({
    id,
    place: 'Gym',
    date: session.date,
    title: session.title,
    type: session.type,
    minutes: minutesOf(session),
    exercises: session.entries.map(
      (entry) => `${nameOf(entry.exerciseId)}: ${describeSets(entry.sets)}`,
    ),
    note: session.note,
  });
}
/** Gym sessions for list_workouts; an empty list when Gym is off. */
export async function sessionsOut(context, dates) {
  if (!context.gym) return [];
  const sessions = await context.gym.list(context.userId, 'session', dates);
  if (!sessions.length) return [];
  const nameOf = await exerciseNames(await ownRecords(context, 'exercise'));
  return sessions.map(({ id, data }) => sessionOut(id, data, nameOf));
}

const slots = ['breakfast', 'lunch', 'snack', 'dinner'];
const usualTimes = {
  breakfast: '08:00',
  lunch: '13:00',
  snack: '17:00',
  dinner: '20:00',
};
const nutrients = ['kcal', 'proteinG', 'carbsG', 'fatG'];
const totalsOf = (meals) =>
  Object.fromEntries(
    nutrients.map((key) => [
      key,
      round1(meals.reduce((sum, meal) => sum + (meal[key] ?? 0), 0)),
    ]),
  );
const mealOut = (id, meal) => ({
  id,
  meal: meal.slot,
  time: meal.time,
  food: meal.name,
  quantity: meal.qty,
  ...Object.fromEntries(nutrients.map((key) => [key, meal[key]])),
});
/** What was eaten on one day, for get_today. */
export async function eatenOn({ gym, userId }, day) {
  const meals = await gym.list(userId, 'meal', { from: day, to: day });
  return { meals: meals.length, ...totalsOf(meals.map((row) => row.data)) };
}

const set = z.object({
  times: z
    .number()
    .int()
    .min(1)
    .max(30)
    .default(1)
    .describe('How many sets like this: 3 for "3 sets of 10".'),
  reps: z.number().int().min(1).max(200).optional(),
  weightKg: z.number().min(0).max(1000).optional(),
  seconds: z.number().int().min(1).max(86400).optional(),
  meters: z.number().min(1).max(200000).optional(),
  warmup: z.boolean().optional(),
});

async function exerciseFor(item, own) {
  const { match, suggestions } = await findExercise(item.name, own);
  if (match) return { id: match.id, name: match.name };
  if (item.addAsNew) return { id: randomUUID(), name: item.name, isNew: true };
  throw new ToolError(
    suggestions.length
      ? `Which exercise is "${item.name}"? Close names: ${suggestions.join('; ')}. Send one of these, or addAsNew: true if it is none of them.`
      : `"${item.name}" is not in the exercise list. Send another name, or addAsNew: true to add it.`,
  );
}

export const gymTools = [
  {
    name: 'log_gym_session',
    title: 'Log a gym session',
    access: 'add',
    guardRepeat: true,
    description:
      'Save a finished gym session with exercises, sets, reps and weights in the Gym. Weights are in kg: change pounds to kg first. For a simple workout without sets, use log_workout.',
    input: {
      title: z.string().trim().min(1).max(80).default('Workout'),
      type: z
        .enum(['Strength', 'Cardio', 'Mobility', 'Other'])
        .default('Strength'),
      date: date.optional().describe('Today when left out.'),
      startTime: time.optional(),
      minutes: z
        .number()
        .int()
        .min(1)
        .max(600)
        .optional()
        .describe(
          'How long the whole session took. Leave it out when the user did not say: LifeOS then counts 3 minutes for each set.',
        ),
      exercises: z
        .array(
          z.object({
            name: z
              .string()
              .trim()
              .min(1)
              .max(80)
              .describe('For example Bench press or Lat pulldown.'),
            sets: z.array(set).min(1).max(30),
            note: z.string().max(500).optional(),
            addAsNew: z
              .boolean()
              .optional()
              .describe('Only when LifeOS says the name is not in its list.'),
          }),
        )
        .min(1)
        .max(40),
      note: z.string().max(2000).optional(),
    },
    async run(context, args) {
      needGym(context.gym);
      const { today, now, timeZone } = context;
      const day = pastDay(args.date, today);
      const own = await ownRecords(context, 'exercise');
      const records = [];
      const entries = [];
      const used = [];
      for (const item of args.exercises) {
        const sets = item.sets.flatMap((one) => {
          if (!one.reps && !one.seconds && !one.meters)
            throw new ToolError(
              `Each set of "${item.name}" needs reps, seconds or meters.`,
            );
          return Array.from({ length: one.times }, () => ({
            reps: one.reps ?? null,
            weightKg: one.weightKg ?? null,
            durationSec: one.seconds ?? null,
            distanceM: one.meters ?? null,
            warmup: one.warmup ?? false,
            done: true,
          }));
        });
        if (sets.length > 30)
          throw new ToolError(`"${item.name}" has more than 30 sets.`);
        const exercise = await exerciseFor(item, own);
        if (exercise.isNew) {
          records.push({
            col: 'exercise',
            id: exercise.id,
            data: { name: item.name, category: 'strength', equipment: null },
          });
          own.push({ id: exercise.id, name: item.name });
        }
        used.push({ asked: item.name, used: exercise.name });
        entries.push({
          exerciseId: exercise.id,
          note: item.note ?? '',
          sets,
        });
      }
      const setCount = entries.reduce((sum, one) => sum + one.sets.length, 0);
      const minutes = args.minutes ?? Math.min(setCount * SET_MINUTES, 600);
      const length = minutes * MINUTE;
      const start = args.startTime
        ? localToMs(day, timeMs(args.startTime), timeZone)
        : day === today
          ? now.getTime() - length
          : localToMs(day, timeMs('18:00'), timeZone);
      if (start > now.getTime())
        throw new ToolError('This time has not come yet.');

      const id = randomUUID();
      const session = {
        date: day,
        title: args.title,
        type: args.type,
        startedAt: new Date(start).toISOString(),
        endedAt: new Date(start + length).toISOString(),
        note: args.note ?? '',
        entries,
      };
      records.push({ col: 'session', id, data: session });
      await saveGym(context, records);
      const nameOf = await exerciseNames(own);
      return {
        result: {
          saved: sessionOut(id, session, nameOf),
          exercises: used,
          ...(args.minutes ? {} : { minutesAreAGuess: true }),
        },
        change: {
          place: 'gym.session',
          entryIds: [id],
          summary: `Added gym session: ${args.title}, ${minutes} min (${day})`,
        },
      };
    },
  },
  {
    name: 'log_meal',
    title: 'Log a meal',
    access: 'add',
    guardRepeat: true,
    description:
      'Save what the user ate. Send every food of the meal in one call. LifeOS knows common Indian foods: leave the numbers out for those. For anything else send your best estimate for the whole amount eaten.',
    input: {
      meal: z.enum(slots),
      date: date.optional().describe('Today when left out.'),
      time: time.optional(),
      foods: z
        .array(
          z.object({
            name: z
              .string()
              .trim()
              .min(1)
              .max(80)
              .describe('For example Roti, Dal tadka or Grilled fish.'),
            quantity: z
              .number()
              .min(0.25)
              .max(20)
              .default(1)
              .describe('Servings: 2 for two rotis, 1 for one bowl.'),
            kcal: z.number().min(0).max(10000).optional(),
            proteinG: z.number().min(0).max(1000).optional(),
            carbsG: z.number().min(0).max(1000).optional(),
            fatG: z.number().min(0).max(1000).optional(),
          }),
        )
        .min(1)
        .max(20),
    },
    async run(context, args) {
      needGym(context.gym);
      const day = pastDay(args.date, context.today);
      const at =
        args.time ??
        (day === context.today ? context.time : usualTimes[args.meal]);
      const own = await ownRecords(context, 'food');
      const records = [];
      const notes = [];
      for (const food of args.foods) {
        const meal = { date: day, time: at, slot: args.meal };
        if (food.kcal !== undefined) {
          Object.assign(meal, {
            foodId: randomUUID(),
            name: food.name,
            qty: food.quantity,
            kcal: Math.round(food.kcal),
            proteinG: round1(food.proteinG ?? 0),
            carbsG: round1(food.carbsG ?? 0),
            fatG: round1(food.fatG ?? 0),
          });
        } else {
          const { match, suggestions } = await findFood(food.name, own);
          if (!match)
            throw new ToolError(
              `LifeOS has no numbers for "${food.name}". Nothing was saved. ${
                suggestions.length
                  ? `Close names: ${suggestions.join('; ')}. Send one of these, or your`
                  : 'Send your'
              } best estimate of kcal, proteinG, carbsG and fatG for the amount eaten.`,
            );
          Object.assign(meal, {
            foodId: match.id,
            name: match.name.slice(0, 80),
            qty: food.quantity,
            kcal: Math.round(match.kcal * food.quantity),
            proteinG: round1(match.proteinG * food.quantity),
            carbsG: round1(match.carbsG * food.quantity),
            fatG: round1(match.fatG * food.quantity),
          });
          notes.push(
            `${food.name}: used "${match.name}", one serving is ${match.serving}.`,
          );
        }
        records.push({ col: 'meal', id: randomUUID(), data: meal });
      }
      await saveGym(context, records);
      return {
        result: {
          date: day,
          saved: records.map((row) => mealOut(row.id, row.data)),
          total: totalsOf(records.map((row) => row.data)),
          ...(notes.length ? { notes } : {}),
        },
        change: {
          place: 'gym.meal',
          entryIds: records.map((row) => row.id),
          summary: `Added ${args.meal}: ${records.map((row) => row.data.name).join(', ')} (${day})`,
        },
      };
    },
  },
  {
    name: 'log_body_weight',
    title: 'Log body weight',
    access: 'add',
    guardRepeat: true,
    description: 'Save the user’s body weight in kg, and waist in cm if given.',
    input: {
      weightKg: z.number().min(25).max(300),
      waistCm: z.number().min(40).max(200).optional(),
      date: date.optional().describe('Today when left out.'),
    },
    async run(context, args) {
      needGym(context.gym);
      const day = pastDay(args.date, context.today);
      const id = randomUUID();
      const data = {
        date: day,
        weightKg: round1(args.weightKg),
        waistCm: args.waistCm ?? null,
      };
      await saveGym(context, [{ col: 'body', id, data }]);
      return {
        result: { saved: compact({ id, ...data }) },
        change: {
          place: 'gym.body',
          entryIds: [id],
          summary: `Added weight: ${data.weightKg} kg (${day})`,
        },
      };
    },
  },
  {
    name: 'get_food_and_weight',
    title: 'Read meals and body weight',
    access: 'read',
    description:
      'Meals with calories and protein for each day (today when left out), and body weight entries.',
    input: { from: date.optional(), to: date.optional() },
    async run(context, args) {
      needGym(context.gym);
      const { gym, userId, today } = context;
      const { from, to } = range(args, { today, days: 1 });
      const [meals, body] = await Promise.all([
        gym.list(userId, 'meal', { from, to }),
        gym.list(userId, 'body'),
      ]);
      const weights = body
        .toSorted(
          (a, b) =>
            b.data.date.localeCompare(a.data.date) || b.updatedAt - a.updatedAt,
        )
        .map(({ id, data }) => compact({ id, ...data }));
      const allDays = [...new Set(meals.map((row) => row.data.date))]
        .sort()
        .reverse();
      const days = allDays.slice(0, 31);
      return {
        from,
        to,
        ...(allDays.length > days.length
          ? {
              more: `Only the newest ${days.length} days are here. Ask for earlier dates to see the rest.`,
            }
          : {}),
        days: days.map((day) => {
          const rows = meals
            .filter((row) => row.data.date === day)
            .sort((a, b) => a.data.time.localeCompare(b.data.time));
          return {
            date: day,
            total: totalsOf(rows.map((row) => row.data)),
            meals: rows.map((row) => mealOut(row.id, row.data)),
          };
        }),
        latestWeight: weights[0] ?? null,
        weights: weights
          .filter((row) => row.date >= from && row.date <= to)
          .slice(0, 100),
      };
    },
  },
];
