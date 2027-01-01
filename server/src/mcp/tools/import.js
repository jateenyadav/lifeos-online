/**
 * Payments an AI app finds in the user's e-mails or another money app (docs/CONNECT_AI.md).
 * The AI reads and sends; LifeOS decides what is new (money/mail-import.js), so running it again,
 * or every day, never makes a second entry.
 */
import { z } from 'zod';
import { channels } from '../../money/constants.js';
import { fromMail, readAgainFrom } from '../../money/mail-import.js';
import {
  amount,
  compact,
  date,
  inr,
  time,
  title,
  ToolError,
  toMinor,
  toRupees,
} from '../input.js';
import { checkCategory, directionOf, kindOf, needMoney } from './money.js';

const MOST = 50;
const isLinked = async (money, userId) =>
  (await money.store.mode?.(userId)) === 'records';
const howToLink =
  'In the LifeOS phone app the user opens More, then Money sync, and turns it on. After that this works.';

const payment = z.object({
  ids: z
    .array(z.string().trim().min(3).max(150))
    .min(1)
    .max(5)
    .describe(
      'The id of the e-mail (Gmail message id) or of the entry in the other app. When two e-mails describe one payment, such as a bank alert and a shop receipt, send ONE payment with both ids.',
    ),
  title: title.describe('The shop or person, for example "Swiggy".'),
  amount,
  type: z
    .enum(['expense', 'income'])
    .describe('expense = money went out, income = money came in.'),
  date: date.describe('The day of the payment, not the day you read it.'),
  time: time.optional().describe('When the e-mail names it. Never guess.'),
  reference: z
    .string()
    .trim()
    .max(60)
    .optional()
    .describe('UPI reference, UTR or transaction number, exactly as written.'),
  accountEnding: z
    .string()
    .regex(/^\d{3,6}$/, 'Send only the last digits of the account or card.')
    .optional(),
  category: z.string().trim().min(1).max(60).optional(),
  paidWith: z.enum(channels).optional(),
  note: z.string().trim().max(300).optional(),
  ownTransfer: z
    .boolean()
    .optional()
    .describe(
      'true when the money only moved between the user’s own accounts, or paid a credit card bill. It then does not count as spending.',
    ),
});

const short = (txn) =>
  compact({
    id: txn.id,
    date: txn.date,
    title: txn.title,
    type: kindOf[txn.direction],
    amount: txn.amountMinor && toRupees(txn.amountMinor),
    category: txn.category,
  });

export const importTools = [
  {
    name: 'payment_import_status',
    title: 'Where to start reading payments',
    access: 'read',
    description:
      'Call this before import_payments. Says whether payments can be saved, and from which day to read e-mails.',
    input: {},
    async run({ money, userId, today }) {
      needMoney(money);
      if (!(await isLinked(money, userId)))
        return { ready: false, why: howToLink };
      const mails = (
        await money.store.list('txns', userId, { deleted: { $ne: true } })
      ).filter(fromMail);
      const last =
        mails
          .map((txn) => txn.date)
          .sort()
          .at(-1) ?? null;
      return {
        ready: true,
        today,
        lastImportedPayment: last,
        readFrom: readAgainFrom(last, today),
        hint: 'Read everything since readFrom. Sending a payment again is safe: LifeOS saves it once.',
      };
    },
  },
  {
    name: 'import_payments',
    title: 'Save payments found in e-mails',
    access: 'add',
    idempotent: true,
    description: `Save payments you found in the user's e-mails or in another money app, up to ${MOST} at a time. LifeOS skips what it already has, also when the phone saved it from a bank SMS. Send only money that really moved. Leave out: bills and statements that are only due, offers, one-time passwords, failed or declined payments, orders without a payment, balances and prices of investments. Copy amounts and dates exactly; leave a payment out when they are not clear.`,
    input: {
      app: z
        .string()
        .trim()
        .min(1)
        .max(40)
        .describe('Where you found them: "Gmail", "INDmoney", ...'),
      payments: z.array(payment).min(1).max(MOST),
    },
    async run({ money, userId, today }, args) {
      needMoney(money);
      // Before the phone is linked these would sit in a place the phone never shows.
      if (!(await isLinked(money, userId)))
        throw new ToolError(
          `Nothing was saved: LifeOS on the phone is not linked yet. ${howToLink}`,
        );
      return money.run(userId, async (service) => {
        const items = [];
        for (const row of args.payments) {
          if (row.date > today)
            throw new ToolError(
              `"${row.title}" has a day that has not come yet (${row.date}). Nothing was saved. Fix it and send the list again.`,
            );
          items.push({
            app: args.app,
            ids: row.ids,
            title: row.title,
            amountMinor: toMinor(row.amount),
            direction: directionOf[row.type],
            date: row.date,
            time: row.time,
            utr: row.reference || undefined,
            last4: row.accountEnding,
            // An unknown category is no reason to lose the payment.
            category: await checkCategory(service, userId, row.category).catch(
              () => undefined,
            ),
            channel: row.paidWith,
            note: row.note,
            ownTransfer: row.ownTransfer,
          });
        }
        const results = await service.importMail(userId, items);
        const fresh = results.filter((row) => row.status.startsWith('saved'));
        const review = results.filter(
          (row) => row.status === 'saved_to_review',
        );
        const count = (status) =>
          results.filter((row) => row.status === status).length;
        const sum = (direction) =>
          fresh
            .filter((row) => row.txn.direction === direction)
            .reduce((total, row) => total + row.txn.amountMinor, 0);
        return {
          result: {
            saved: fresh.map((row) => short(row.txn)),
            alreadyInLifeOS: count('already_there') + count('already_imported'),
            ...(review.length
              ? {
                  toReview: review.map((row) => ({
                    saved: short(row.txn),
                    looksLike: short(row.like),
                  })),
                  hint: 'These look like a payment LifeOS already has. They are saved and wait in Money, Review. Tell the user.',
                }
              : {}),
          },
          change: fresh.length
            ? {
                place: 'money.txns',
                entryIds: fresh.map((row) => row.txn.id),
                summary: `Added ${fresh.length} payment${fresh.length === 1 ? '' : 's'} from ${args.app}: ${[
                  sum('debit') && `${inr(sum('debit'))} out`,
                  sum('credit') && `${inr(sum('credit'))} in`,
                ]
                  .filter(Boolean)
                  .join(', ')}`,
              }
            : null,
        };
      });
    },
  },
];
