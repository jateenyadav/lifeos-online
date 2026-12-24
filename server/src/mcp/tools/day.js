/** The day at a glance, and taking back something an AI app just added. */
import { z } from 'zod';
import { addDays } from '../../money/dates.js';
import { longWeekday, ToolError, compact } from '../input.js';
import { dueReminders } from './notes.js';
import { eatenOn, saveGym } from './gym.js';
import { monthSoFar } from './money.js';
import { routineOut } from './routines.js';

export const UNDO_HOURS = 24;

/** How to take an entry back, by where it was saved. Each returns false when it is gone. */
const takeBack = {
  notes: ({ workspaces, userId }, id) => workspaces.remove('notes', userId, id),
  workouts: ({ workspaces, userId }, id) =>
    workspaces.remove('workouts', userId, id),
  routines: ({ workspaces, userId }, id) =>
    workspaces.remove('routines', userId, id),
  'money.txns': ({ money, userId }, id) =>
    money.run(userId, (service) => service.deleteTxn(userId, id)),
  'money.entries': ({ money, userId }, id, { newContactId } = {}) =>
    money.run(userId, async (service) => {
      await service.deleteEntry(userId, id);
      if (!newContactId) return;
      // The person was added together with this entry: do not leave an empty name behind.
      const { entries, adjustments } = await service.contactDetail(
        userId,
        newContactId,
      );
      if (!entries.length && !adjustments.length)
        await service.deleteContact(userId, newContactId);
    }),
};
async function takeBackGym(context, col, id) {
  const row = (await context.gym.list(context.userId, col)).find(
    (item) => item.id === id,
  );
  if (!row) return false;
  await saveGym(context, [
    {
      col,
      id,
      deleted: true,
      data: {},
      // Newer than the saved one even if the phone's clock runs ahead.
      updatedAt: Math.max(context.now.getTime(), row.updatedAt + 1),
    },
  ]);
  return true;
}

export const dayTools = [
  {
    name: 'get_today',
    title: 'My day',
    access: 'read',
    description:
      'The user’s day at a glance: date, reminders that are late or due, routines left to do, workouts, food, and money this month. A good first call.',
    input: {},
    async run(context) {
      const { workspaces, money, gym, userId, today, time, timeZone } = context;
      const weekAgo = addDays(today, -6);
      const [notes, routines, workouts, sessions, eaten, month] =
        await Promise.all([
          workspaces.list('notes', userId),
          workspaces.list('routines', userId),
          workspaces.list('workouts', userId),
          gym ? gym.list(userId, 'session', { from: weekAgo, to: today }) : [],
          gym ? eatenOn(context, today) : null,
          money ? monthSoFar(context) : null,
        ]);
      const due = routines
        .map((routine) => routineOut(routine, today))
        .filter((routine) => routine.dueToday);
      return compact({
        date: today,
        weekday: longWeekday(today),
        time,
        timeZone,
        reminders: dueReminders(notes, today),
        routines: {
          done: due.filter((routine) => routine.doneToday).length,
          due: due.length,
          list: due.map(({ id, title, time: when, doneToday, streak }) => ({
            id,
            title,
            time: when,
            done: doneToday,
            streak,
          })),
        },
        workoutsLast7Days:
          sessions.length +
          workouts.filter(
            (workout) => workout.date >= weekAgo && workout.date <= today,
          ).length,
        eatenToday: eaten?.meals ? eaten : null,
        money: month,
      });
    },
  },
  {
    name: 'undo_add',
    title: 'Take back an entry',
    access: 'add',
    destructive: true,
    description: `Take back an entry that an AI app added in the last ${UNDO_HOURS} hours, for example when it was a mistake or saved twice. Only when the user asks for it. Nothing else can be deleted here.`,
    input: {
      id: z.string().min(10).max(64).describe('The id of the entry.'),
    },
    async run(context, { id }) {
      const { changes, userId, now } = context;
      const added = await changes.findAdd(userId, {
        entryId: id,
        since: new Date(now.getTime() - UNDO_HOURS * 3600000),
      });
      if (!added)
        throw new ToolError(
          `Only entries added by an AI app in the last ${UNDO_HOURS} hours can be taken back here. The user can delete anything in LifeOS itself.`,
        );
      const col = added.place.startsWith('gym.') && added.place.slice(4);
      let gone;
      try {
        gone = col
          ? !(await takeBackGym(context, col, id))
          : (await takeBack[added.place](context, id, added.undo)) === false;
      } catch (error) {
        if (error.status !== 404) throw error;
        gone = true;
      }
      await changes.markUndone(userId, added.id, id);
      if (gone)
        throw new ToolError('This entry is already gone. Nothing to do.');
      return {
        result: { takenBack: added.summary },
        change: { kind: 'undo', summary: `Took back: ${added.summary}` },
      };
    },
  },
];
