/** Daily routines (Habits). */
import { z } from 'zod';
import { workspaceSchemas, validate } from '../../workspaces.js';
import { addDays } from '../../money/dates.js';
import {
  changesOf,
  date,
  dayNames,
  entryId,
  title,
  ToolError,
  weekdayOf,
} from '../input.js';

const { category, time } = workspaceSchemas.routines.shape;
const days = z
  .array(z.enum(dayNames))
  .min(1, 'Choose at least one day.')
  .max(7)
  .describe('Leave out for every day.');
const dayNumbers = (list) => [
  ...new Set(list.map((name) => dayNames.indexOf(name))),
];
const dueOn = (routine, day) => routine.days.includes(weekdayOf(day));

/** Same rule as the app: days in a row that were due and done. Today may still be open. */
export function streak(routine, today) {
  let day = today;
  if (dueOn(routine, day) && !routine.completedDates.includes(day))
    day = addDays(day, -1);
  let total = 0;
  for (let offset = 0; offset < 366; offset++) {
    if (dueOn(routine, day)) {
      if (!routine.completedDates.includes(day)) break;
      total++;
    }
    day = addDays(day, -1);
  }
  return total;
}

export const routineOut = (routine, today) => ({
  id: routine.id,
  title: routine.title,
  category: routine.category,
  time: routine.time,
  days:
    routine.days.length === 7
      ? 'every day'
      : [...routine.days].sort().map((day) => dayNames[day]),
  dueToday: dueOn(routine, today),
  doneToday: routine.completedDates.includes(today),
  streak: streak(routine, today),
});

async function findRoutine({ workspaces, userId }, id) {
  const routine = await workspaces.find('routines', userId, id);
  if (!routine)
    throw new ToolError(
      'No routine has this id. Use list_routines to find it.',
    );
  return routine;
}

export const routineTools = [
  {
    name: 'list_routines',
    title: 'List routines',
    access: 'read',
    description:
      'All daily routines (habits), whether each is due and done today, and its streak in days.',
    input: {},
    run: async ({ workspaces, userId, today }) => ({
      today,
      routines: (await workspaces.list('routines', userId)).map((routine) =>
        routineOut(routine, today),
      ),
    }),
  },
  {
    name: 'add_routine',
    title: 'Add a routine',
    access: 'add',
    guardRepeat: true,
    description:
      'Add a new daily routine (habit), for example a medicine, skin care or drinking water.',
    input: {
      title,
      category: category.default('Other'),
      time: time.default('Anytime'),
      days: days.optional(),
    },
    async run({ workspaces, userId, today }, args) {
      const routine = await workspaces.create(
        'routines',
        userId,
        validate('routines', {
          title: args.title,
          category: args.category,
          time: args.time,
          days: dayNumbers(args.days ?? dayNames),
        }),
      );
      return {
        result: { saved: routineOut(routine, today) },
        change: {
          place: 'routines',
          entryIds: [routine.id],
          summary: `Added routine: ${routine.title}`,
        },
      };
    },
  },
  {
    name: 'tick_routine',
    title: 'Tick a routine',
    access: 'add',
    idempotent: true,
    description:
      'Mark a routine as done for a day (today when left out), or take the tick away with done: false. Find the id with list_routines or get_today.',
    input: {
      id: entryId,
      date: date.optional(),
      done: z.boolean().default(true),
    },
    async run(context, args) {
      const day = args.date ?? context.today;
      if (day > context.today)
        throw new ToolError('This day has not come yet.');
      const routine = await findRoutine(context, args.id);
      const updated = await context.workspaces.checkRoutine(
        context.userId,
        args.id,
        day,
        args.done,
      );
      return {
        result: { date: day, saved: routineOut(updated, context.today) },
        change: {
          kind: 'change',
          summary: `${args.done ? 'Ticked' : 'Unticked'} routine: ${routine.title} (${day})`,
        },
      };
    },
  },
  {
    name: 'update_routine',
    title: 'Change a routine',
    access: 'edit',
    description:
      'Change the title, category, time or days of a routine. Send only what should change. Ticks stay as they are.',
    input: {
      id: entryId,
      title: title.optional(),
      category: category.optional(),
      time: time.optional(),
      days: days.optional(),
    },
    async run(context, args) {
      const before = await findRoutine(context, args.id);
      const patch = {
        title: args.title,
        category: args.category,
        time: args.time,
        days: args.days && dayNumbers(args.days),
      };
      for (const key of Object.keys(patch))
        if (patch[key] === undefined) delete patch[key];
      if (!Object.keys(patch).length)
        throw new ToolError('Send at least one thing to change.');
      const after = await context.workspaces.update(
        'routines',
        context.userId,
        args.id,
        patch,
      );
      const words = (routine) => ({
        ...routine,
        days: routine.days.map((day) => dayNames[day]),
      });
      return {
        result: {
          saved: routineOut(after, context.today),
          changed: changesOf(words(before), words(after), {
            title: 'title',
            category: 'category',
            time: 'time',
            days: 'days',
          }),
        },
        change: { summary: `Changed routine: ${after.title}` },
      };
    },
  },
];
