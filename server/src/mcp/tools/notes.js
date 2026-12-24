/** Notes and reminders. A reminder is a note with a day. */
import { z } from 'zod';
import { validate } from '../../workspaces.js';
import { addDays } from '../../money/dates.js';
import {
  changesOf,
  compact,
  cut,
  date,
  entryId,
  limit,
  matches,
  title,
  ToolError,
} from '../input.js';

const text = z.string().max(10000, 'Keep the text within 10,000 characters.');
const tag = z
  .string()
  .trim()
  .min(1)
  .max(40)
  .describe('One word, for example Personal, Work or Health.');
const names = {
  title: 'title',
  body: 'text',
  tag: 'tag',
  dueDate: 'dueDate',
  kind: 'kind',
  pinned: 'pinned',
  completed: 'done',
  archived: 'archived',
};

export const noteOut = (note, most = 500) =>
  compact({
    id: note.id,
    kind: note.kind,
    title: note.title,
    ...cut(note.body ?? '', most),
    tag: note.tag,
    dueDate: note.dueDate,
    done: note.completed,
    pinned: note.pinned,
    archived: note.archived,
  });

async function findNote({ workspaces, userId }, id) {
  const note = await workspaces.find('notes', userId, id);
  if (!note)
    throw new ToolError('No note has this id. Use search_notes to find it.');
  return note;
}

export const noteTools = [
  {
    name: 'search_notes',
    title: 'Search notes and reminders',
    access: 'read',
    description:
      'Find notes and reminders. Leave everything out to see the newest open ones. Long text is cut: use get_note to read it all.',
    input: {
      query: z
        .string()
        .max(100)
        .optional()
        .describe('Words to look for in the title, text and tag.'),
      kind: z.enum(['note', 'reminder']).optional(),
      status: z
        .enum(['open', 'done', 'archived', 'all'])
        .default('open')
        .describe('"done" means finished reminders.'),
      dueFrom: date.optional(),
      dueTo: date.optional(),
      limit: limit(50, 20),
    },
    async run({ workspaces, userId, today }, args) {
      const found = (await workspaces.list('notes', userId)).filter(
        (note) =>
          (!args.kind || note.kind === args.kind) &&
          (args.status === 'all' ||
            (args.status === 'archived'
              ? note.archived
              : !note.archived &&
                (args.status === 'done' ? note.completed : !note.completed))) &&
          (!args.dueFrom || (note.dueDate && note.dueDate >= args.dueFrom)) &&
          (!args.dueTo || (note.dueDate && note.dueDate <= args.dueTo)) &&
          matches(args.query, note.title, note.body, note.tag),
      );
      return {
        today,
        found: found.length,
        notes: found.slice(0, args.limit).map((note) => noteOut(note)),
      };
    },
  },
  {
    name: 'get_note',
    title: 'Read one note',
    access: 'read',
    description: 'Read the full text of one note or reminder.',
    input: { id: entryId },
    run: async (context, { id }) => noteOut(await findNote(context, id), 10000),
  },
  {
    name: 'add_note',
    title: 'Add a note',
    access: 'add',
    guardRepeat: true,
    description:
      'Save a new note. For something to do on a day, use add_reminder.',
    input: {
      title,
      text: text.optional(),
      tag: tag.optional(),
      pinned: z.boolean().optional(),
    },
    async run({ workspaces, userId }, args) {
      const note = await workspaces.create(
        'notes',
        userId,
        validate('notes', {
          title: args.title,
          body: args.text ?? '',
          tag: args.tag ?? 'Personal',
          pinned: args.pinned ?? false,
        }),
      );
      return {
        result: { saved: noteOut(note) },
        change: {
          place: 'notes',
          entryIds: [note.id],
          summary: `Added note: ${note.title}`,
        },
      };
    },
  },
  {
    name: 'append_to_note',
    title: 'Add lines to a note',
    access: 'add',
    guardRepeat: true,
    description:
      'Add text to the end of a note without touching what is already there. Good for lists, for example "add milk to my shopping list".',
    input: {
      id: entryId,
      text: text.min(1, 'Send the text to add.'),
    },
    async run(context, args) {
      const note = await findNote(context, args.id);
      const body = [note.body?.replace(/\s+$/, ''), args.text]
        .filter(Boolean)
        .join('\n');
      if (body.length > 10000)
        throw new ToolError(
          'This note is full (10,000 characters). Start a new note.',
        );
      const updated = await context.workspaces.update(
        'notes',
        context.userId,
        note.id,
        { body },
      );
      return {
        result: { saved: noteOut(updated) },
        change: { kind: 'change', summary: `Added to note: ${note.title}` },
      };
    },
  },
  {
    name: 'add_reminder',
    title: 'Add a reminder',
    access: 'add',
    guardRepeat: true,
    description:
      'Save a reminder for a day. LifeOS reminders have a day but no time: when the user gives a time, put it in the title, for example "Call Mom at 6 pm".',
    input: {
      title,
      dueDate: date.describe('The day, for example 2026-12-31.'),
      text: text.optional(),
      tag: tag.optional(),
    },
    async run({ workspaces, userId }, args) {
      const note = await workspaces.create(
        'notes',
        userId,
        validate('notes', {
          title: args.title,
          body: args.text ?? '',
          tag: args.tag ?? 'Personal',
          kind: 'reminder',
          dueDate: args.dueDate,
        }),
      );
      return {
        result: { saved: noteOut(note) },
        change: {
          place: 'notes',
          entryIds: [note.id],
          summary: `Added reminder: ${note.title} (${note.dueDate})`,
        },
      };
    },
  },
  {
    name: 'complete_reminder',
    title: 'Mark a reminder as done',
    access: 'add',
    idempotent: true,
    description:
      'Mark a reminder as done, or open it again with done: false. Find the id with search_notes or get_today.',
    input: { id: entryId, done: z.boolean().default(true) },
    async run(context, { id, done }) {
      const note = await findNote(context, id);
      if (note.kind !== 'reminder')
        throw new ToolError('This is a note, not a reminder.');
      const updated = await context.workspaces.update(
        'notes',
        context.userId,
        id,
        { completed: done },
      );
      return {
        result: { saved: noteOut(updated) },
        change: {
          kind: 'change',
          summary: `${done ? 'Finished' : 'Opened again'}: ${note.title}`,
        },
      };
    },
  },
  {
    name: 'update_note',
    title: 'Change a note or reminder',
    access: 'edit',
    description:
      'Change a note or reminder. Send only what should change. "text" replaces the whole text: use append_to_note to add to it. A dueDate turns a note into a reminder, and dueDate null turns it back.',
    input: {
      id: entryId,
      title: title.optional(),
      text: text.optional(),
      tag: tag.optional(),
      dueDate: date.nullable().optional(),
      pinned: z.boolean().optional(),
      done: z.boolean().optional(),
      archived: z.boolean().optional(),
    },
    async run(context, args) {
      const before = await findNote(context, args.id);
      const patch = {
        title: args.title,
        body: args.text,
        tag: args.tag,
        dueDate: args.dueDate,
        kind:
          args.dueDate === undefined
            ? undefined
            : args.dueDate
              ? 'reminder'
              : 'note',
        pinned: args.pinned,
        // A plain note has no "done": it would stay hidden as finished.
        completed: args.dueDate === null ? false : args.done,
        archived: args.archived,
      };
      for (const key of Object.keys(patch))
        if (patch[key] === undefined) delete patch[key];
      if (!Object.keys(patch).length)
        throw new ToolError('Send at least one thing to change.');
      if (args.done && (patch.kind ?? before.kind) !== 'reminder')
        throw new ToolError('Only a reminder can be done. Try archived: true.');
      const after = await context.workspaces.update(
        'notes',
        context.userId,
        args.id,
        patch,
      );
      return {
        result: {
          saved: noteOut(after),
          changed: changesOf(before, after, names),
        },
        change: { summary: `Changed note: ${after.title}` },
      };
    },
  },
];

/** Open reminders for get_today: late, today, and the next 7 days. */
export function dueReminders(notes, today) {
  const open = notes
    .filter(
      (note) =>
        note.kind === 'reminder' &&
        note.dueDate &&
        !note.archived &&
        !note.completed,
    )
    .sort((a, b) => a.dueDate.localeCompare(b.dueDate));
  const week = addDays(today, 7);
  const short = (note) => noteOut(note, 200);
  return {
    late: open.filter((note) => note.dueDate < today).map(short),
    today: open.filter((note) => note.dueDate === today).map(short),
    next7Days: open
      .filter((note) => note.dueDate > today && note.dueDate <= week)
      .map(short),
  };
}
