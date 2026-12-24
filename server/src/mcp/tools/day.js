/** The day at a glance, and taking back something an AI app just added. */
import { createHash } from 'node:crypto';
import { z } from 'zod';
import { addDays } from '../../money/dates.js';
import { longWeekday, ToolError, compact } from '../input.js';
import { dueReminders } from './notes.js';
import { eatenOn, saveGym } from './gym.js';
import { monthSoFar } from './money.js';
import { routineOut } from './routines.js';

export const UNDO_HOURS = 24;

const fromMoney =
  (collection) =>
  ({ money, userId }, id) =>
    money.store.find(collection, userId, id);
const fromWorkspace =
  (collection) =>
  ({ workspaces, userId }, id) =>
    workspaces.find(collection, userId, id);
const findSaved = {
  notes: fromWorkspace('notes'),
  workouts: fromWorkspace('workouts'),
  routines: fromWorkspace('routines'),
  'money.txns': fromMoney('txns'),
  'money.entries': fromMoney('entries'),
  'money.contacts': fromMoney('contacts'),
};
const saved = async (context, place, id) =>
  place.startsWith('gym.')
    ? (await context.gym.list(context.userId, place.slice(4))).find(
        (row) => row.id === id,
      )?.data
    : findSaved[place](context, id);
/** A short stamp of what an entry says, to see later whether somebody changed it. */
const bookkeeping = ['updatedAt', 'createdAt', 'seq'];
function stampOf(entry) {
  const says = Object.entries(JSON.parse(JSON.stringify(entry)))
    .filter(([name]) => !bookkeeping.includes(name))
    .sort();
  return createHash('sha256')
    .update(JSON.stringify(says))
    .digest('hex')
    .slice(0, 32);
}
/** Kept with every add, so undo_add never removes what the user wrote afterwards. */
export async function undoInfo(context, { place, entryIds, undo }) {
  const stamps = {};
  for (const id of entryIds)
    stamps[id] = stampOf(await saved(context, place, id));
  if (undo?.newContactId)
    stamps[undo.newContactId] = stampOf(
      await saved(context, 'money.contacts', undo.newContactId),
    );
  return { ...undo, stamps };
}

/**
 * A change by an AI app to an entry an AI app added must not block undo_add: when only AI apps
 * wrote it so far, the returned function (called after the change) stamps it anew.
 */
export async function keepUndo(context, id) {
  const { changes, userId, now } = context;
  const added = await changes.findSave(userId, {
    entryId: id,
    since: new Date(now.getTime() - UNDO_HOURS * 3600000),
  });
  const entry = added && (await saved(context, added.place, id));
  if (!entry || stampOf(entry) !== added.undo?.stamps?.[id]) return () => {};
  return async () =>
    changes.setStamp(
      userId,
      added.id,
      id,
      stampOf(await saved(context, added.place, id)),
    );
}

/** How to take an entry back, by where it was saved. Each returns false when it is gone. */
const takeBack = {
  notes: ({ workspaces, userId }, id) => workspaces.remove('notes', userId, id),
  workouts: ({ workspaces, userId }, id) =>
    workspaces.remove('workouts', userId, id),
  routines: ({ workspaces, userId }, id) =>
    workspaces.remove('routines', userId, id),
  'money.txns': ({ money, userId }, id) =>
    money.run(userId, (service) => service.deleteTxn(userId, id)),
  'money.entries': (context, id, { newContactId, stamps }) =>
    context.money.run(context.userId, async (service) => {
      const { userId } = context;
      await service.deleteEntry(userId, id);
      if (!newContactId) return;
      // The person was added together with this entry: do not leave an empty name behind,
      // unless the user has used it since.
      const contact = await saved(context, 'money.contacts', newContactId);
      if (!contact || stampOf(contact) !== stamps[newContactId]) return;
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
    description: `Take back an entry that an AI app added in the last ${UNDO_HOURS} hours and that the user has not changed since, for example when it was a mistake or saved twice. A meal has one id for each food. Only when the user asks for it. Nothing else can be deleted here.`,
    input: {
      id: z.string().min(10).max(64).describe('The id of the entry.'),
    },
    async run(context, { id }) {
      const { changes, userId, now } = context;
      const added = await changes.findSave(userId, {
        entryId: id,
        since: new Date(now.getTime() - UNDO_HOURS * 3600000),
      });
      if (!added)
        throw new ToolError(
          `Only entries added by an AI app in the last ${UNDO_HOURS} hours can be taken back here. The user can delete anything in LifeOS itself.`,
        );
      const entry = await saved(context, added.place, id);
      if (entry && stampOf(entry) !== added.undo?.stamps?.[id])
        throw new ToolError(
          'This entry was changed after it was added, so it is not taken back here. The user can delete it in LifeOS itself.',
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
      // One food of a meal: the other foods stay.
      const what =
        added.entryIds.length > 1
          ? `${entry.name}, from: ${added.summary}`
          : added.summary;
      return {
        result: { takenBack: what },
        change: { kind: 'undo', summary: `Took back: ${what}` },
      };
    },
  },
];
