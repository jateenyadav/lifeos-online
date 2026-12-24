/** The simple Workout tracker, and the list that also shows Gym sessions. */
import { z } from 'zod';
import { validate, workspaceSchemas } from '../../workspaces.js';
import {
  changesOf,
  compact,
  cut,
  date,
  entryId,
  limit,
  range,
  title,
  ToolError,
} from '../input.js';
import { sessionsOut } from './gym.js';

const { type, effort } = workspaceSchemas.workouts.shape;
const minutes = z.number().int().min(1).max(1440);
const exercises = z
  .string()
  .max(4000)
  .describe('What was done, in plain words.');

export const workoutOut = (workout) =>
  compact({
    id: workout.id,
    place: 'Workout tracker',
    date: workout.date,
    title: workout.title,
    type: workout.type,
    minutes: workout.duration,
    effort: workout.effort,
    ...(workout.exercises
      ? { exercises: cut(workout.exercises, 500).text }
      : {}),
  });

export const workoutTools = [
  {
    name: 'list_workouts',
    title: 'List workouts',
    access: 'read',
    description:
      'Workouts between two dates (the last 14 days when left out), from both the Workout tracker and the Gym.',
    input: {
      from: date.optional(),
      to: date.optional(),
      limit: limit(100, 30),
    },
    async run(context, args) {
      const { from, to } = range(args, { today: context.today, days: 14 });
      const [simple, gym] = await Promise.all([
        context.workspaces.list('workouts', context.userId),
        sessionsOut(context, { from, to }),
      ]);
      const all = [
        ...simple
          .filter((workout) => workout.date >= from && workout.date <= to)
          .map(workoutOut),
        ...gym,
      ].sort((a, b) => b.date.localeCompare(a.date));
      return {
        from,
        to,
        found: all.length,
        minutes: all.reduce((sum, item) => sum + (item.minutes ?? 0), 0),
        workouts: all.slice(0, args.limit),
      };
    },
  },
  {
    name: 'log_workout',
    title: 'Log a workout',
    access: 'add',
    guardRepeat: true,
    description:
      'Save a simple workout: what, how long and how hard. When the user gives sets, reps or weights, use log_gym_session instead.',
    input: {
      title,
      type,
      minutes: minutes.describe('How long it took. Ask when unknown.'),
      date: date.optional().describe('Today when left out.'),
      exercises: exercises.optional(),
      effort: effort.optional(),
    },
    async run({ workspaces, userId, today }, args) {
      const day = args.date ?? today;
      if (day > today) throw new ToolError('This day has not come yet.');
      const workout = await workspaces.create(
        'workouts',
        userId,
        validate('workouts', {
          title: args.title,
          date: day,
          type: args.type,
          duration: args.minutes,
          exercises: args.exercises ?? '',
          effort: args.effort,
        }),
      );
      return {
        result: { saved: workoutOut(workout) },
        change: {
          place: 'workouts',
          entryIds: [workout.id],
          summary: `Added workout: ${workout.title}, ${workout.duration} min (${workout.date})`,
        },
      };
    },
  },
  {
    name: 'update_workout',
    title: 'Change a workout',
    access: 'edit',
    description:
      'Change an entry of the Workout tracker. Send only what should change. Gym sessions are changed in the app.',
    input: {
      id: entryId,
      title: title.optional(),
      type: type.optional(),
      minutes: minutes.optional(),
      date: date.optional(),
      exercises: exercises.optional(),
      effort: workspaceSchemas.workouts.shape.effort.unwrap().optional(),
    },
    async run({ workspaces, userId }, args) {
      const before = await workspaces.find('workouts', userId, args.id);
      if (!before)
        throw new ToolError(
          'No workout has this id. Use list_workouts to find it.',
        );
      const patch = {
        title: args.title,
        type: args.type,
        duration: args.minutes,
        date: args.date,
        exercises: args.exercises,
        effort: args.effort,
      };
      for (const key of Object.keys(patch))
        if (patch[key] === undefined) delete patch[key];
      if (!Object.keys(patch).length)
        throw new ToolError('Send at least one thing to change.');
      const after = await workspaces.update('workouts', userId, args.id, patch);
      return {
        result: {
          saved: workoutOut(after),
          changed: changesOf(before, after, {
            title: 'title',
            type: 'type',
            duration: 'minutes',
            date: 'date',
            exercises: 'exercises',
            effort: 'effort',
          }),
        },
        change: { summary: `Changed workout: ${after.title}` },
      };
    },
  },
];
