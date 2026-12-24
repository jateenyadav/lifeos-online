/** Khata: who owes whom. Entries here never count as spending. */
import { z } from 'zod';
import {
  amount,
  compact,
  date,
  inr,
  ToolError,
  toMinor,
  toRupees,
} from '../input.js';
import { needMoney } from './money.js';

const person = z
  .string()
  .trim()
  .min(1, 'Send the person’s name.')
  .max(80, 'Keep the name within 80 characters.');

/** A plain sentence plus the number, so nobody has to guess what a minus means. */
const balanceOut = (minor) => ({
  balance:
    minor > 0
      ? `They owe the user ${inr(minor)}`
      : minor < 0
        ? `The user owes them ${inr(-minor)}`
        : 'Settled',
  theyOwe: toRupees(minor),
});

/** The person with this name; close names are asked about, never guessed. */
async function findPerson(service, userId, name) {
  const contact = await service.findContact(userId, name);
  if (contact) return { contact };
  const { contacts } = await service.khataOverview(userId);
  const words = name.toLowerCase().split(/\s+/);
  const close = contacts
    .map((row) => row.contact)
    .filter((contact) => {
      const has = contact.name.toLowerCase().split(/\s+/);
      return words.some((word) => has.includes(word));
    });
  return { close };
}

export const khataTools = [
  {
    name: 'list_khata',
    title: 'Who owes whom',
    access: 'read',
    description:
      'The khata: how much each person owes the user, or the user owes them. Give a person to see their entries too.',
    input: { person: person.optional() },
    async run({ money, userId }, args) {
      needMoney(money);
      return money.run(userId, async (service) => {
        if (args.person) {
          const { contact, close = [] } = await findPerson(
            service,
            userId,
            args.person,
          );
          if (!contact)
            throw new ToolError(
              `Nobody called "${args.person}" is in the khata.${close.length ? ` Close names: ${close.map((item) => item.name).join('; ')}.` : ''}`,
            );
          const detail = await service.contactDetail(userId, contact.id);
          return {
            person: contact.name,
            ...(contact.archived ? { archived: true } : {}),
            ...balanceOut(detail.balance.adjustedMinor),
            entries: detail.entries.slice(0, 50).map((entry) =>
              compact({
                id: entry.id,
                date: entry.date,
                direction: entry.direction === 'gave' ? 'i_gave' : 'i_got',
                amount: toRupees(entry.amountMinor),
                note: entry.note,
                dueDate: entry.dueDate,
              }),
            ),
          };
        }
        const view = await service.khataOverview(userId);
        return {
          owedToUser: toRupees(view.owedToMeMinor),
          userOwes: toRupees(view.iOweMinor),
          people: view.contacts.map((row) =>
            compact({
              person: row.contact.name,
              ...balanceOut(row.balance.adjustedMinor),
              lastEntry: row.lastDate,
              dueDate: row.nextDue,
              overdue: row.overdue,
            }),
          ),
        };
      });
    },
  },
  {
    name: 'add_khata_entry',
    title: 'Add a khata entry',
    access: 'add',
    guardRepeat: true,
    description:
      'Write down money given to or received from a person. i_gave: the user gave or lent money, so the person owes more. i_got: the user got money from the person, as a loan or paid back. This does not count as spending.',
    input: {
      person,
      direction: z.enum(['i_gave', 'i_got']),
      amount,
      date: date.optional().describe('Today when left out.'),
      note: z.string().trim().max(300).optional(),
      dueDate: date.optional().describe('When it should be paid back.'),
      newPerson: z
        .boolean()
        .optional()
        .describe('Only when LifeOS asks because a close name exists.'),
    },
    async run({ money, userId, today }, args) {
      needMoney(money);
      const day = args.date ?? today;
      if (day > today) throw new ToolError('This day has not come yet.');
      return money.run(userId, async (service) => {
        const found = await findPerson(service, userId, args.person);
        if (!found.contact && found.close.length && !args.newPerson)
          throw new ToolError(
            `Nobody is called exactly "${args.person}". Did the user mean ${found.close.map((item) => item.name).join(' or ')}? Send that name, or newPerson: true to add a new person.`,
          );
        const contact =
          found.contact ??
          (await service.resolveContact(userId, { name: args.person }));
        // Money moves again, so the person belongs back in the list.
        if (contact.archived)
          await service.patchContact(userId, contact.id, { archived: false });
        const entry = await service.addEntry(userId, contact.id, {
          direction: args.direction === 'i_gave' ? 'gave' : 'got',
          amountMinor: toMinor(args.amount),
          date: day,
          note: args.note ?? '',
          dueDate: args.dueDate ?? null,
        });
        const detail = await service.contactDetail(userId, contact.id);
        return {
          result: {
            saved: compact({
              id: entry.id,
              person: contact.name,
              direction: args.direction,
              amount: args.amount,
              date: day,
              note: entry.note,
              dueDate: entry.dueDate,
              newPerson: !found.contact,
              backFromArchive: contact.archived,
            }),
            now: balanceOut(detail.balance.adjustedMinor).balance,
          },
          change: {
            place: 'money.entries',
            entryIds: [entry.id],
            ...(found.contact ? {} : { undo: { newContactId: contact.id } }),
            summary: `Khata: ${args.direction === 'i_gave' ? 'gave' : 'got'} ${inr(toMinor(args.amount))} ${args.direction === 'i_gave' ? 'to' : 'from'} ${contact.name} (${day})`,
          },
        };
      });
    },
  },
];
