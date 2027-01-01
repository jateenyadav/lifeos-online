/**
 * Money: payments, spending and budgets. Everything goes through the same Money service as the
 * website (money/access.js), so a linked phone gets it too.
 */
import { z } from 'zod';
import {
  channels,
  expenseCategories,
  incomeCategories,
} from '../../money/constants.js';
import { addDays, monthOf } from '../../money/dates.js';
import {
  categorySpend,
  ownMinor,
  periodTotals,
  spendDelta,
} from '../../money/ledger.js';
import {
  amount,
  changesOf,
  compact,
  date,
  entryId,
  inr,
  limit,
  range,
  time,
  title,
  ToolError,
  toMinor,
  toRupees,
} from '../input.js';

const category = z.string().trim().min(1).max(60);
const paidWith = z.enum(channels);
const note = z.string().trim().max(2000);
const kind = z.enum(['expense', 'income']);
export const directionOf = { expense: 'debit', income: 'credit' };
export const kindOf = { debit: 'expense', credit: 'income' };
const usualCategories = `Usual ones: ${expenseCategories.join(', ')}. For income: ${incomeCategories.join(', ')}.`;

export const needMoney = (money) => {
  if (!money) throw new ToolError('Money is not available on this server yet.');
};

const txnOut = (txn) =>
  compact({
    id: txn.id,
    date: txn.date,
    time: txn.time,
    title: txn.title,
    type: kindOf[txn.direction],
    amount: toRupees(txn.amountMinor),
    // Smaller than the amount when friends share it or the office pays it back.
    ...(ownMinor(txn) === txn.amountMinor
      ? {}
      : { myPart: toRupees(ownMinor(txn)) }),
    category: txn.category,
    parts: txn.splits?.length
      ? txn.splits.map((part) => ({
          category: part.category,
          amount: toRupees(part.amountMinor),
        }))
      : null,
    paidWith: txn.channel === 'Other' ? '' : txn.channel,
    note: txn.note,
    status: txn.status === 'cleared' ? '' : txn.status,
    ownTransfer: txn.isTransfer,
    needsReview: txn.needsReview,
  });

/** The user's own spelling of a category, or an answer that lists the ones they have. */
export async function checkCategory(service, userId, name, options) {
  if (name === undefined) return undefined;
  const found = await service.categoryName(userId, name, options);
  if (found) return found;
  const { expense, income } = await service.catalog(userId);
  throw new ToolError(
    `There is no category "${name}". Choose one of: ${[...expense, ...(options?.expenseOnly ? [] : income)].join(', ')}.`,
  );
}
const live = (money, userId, filter) =>
  money.store.list('txns', userId, { ...filter, deleted: { $ne: true } });
const budgetOut = (budget) => ({
  category: budget.category === '*' ? 'All spending' : budget.category,
  limit: toRupees(budget.limitMinor),
  used: toRupees(budget.usedMinor ?? 0),
  left: toRupees(budget.limitMinor - (budget.usedMinor ?? 0)),
});

/** The month so far, for get_today. */
export async function monthSoFar({ money, userId, today }) {
  const view = await money.run(userId, (service) =>
    service.overview(userId, monthOf(today)),
  );
  return compact({
    month: view.month,
    spent: toRupees(view.spentMinor),
    income: toRupees(view.incomeMinor),
    budget: view.budget
      ? {
          limit: toRupees(view.budget.limitMinor),
          left: toRupees(view.budget.limitMinor - view.budget.usedMinor),
        }
      : null,
    comingUp: view.comingUp.map((item) => ({
      date: item.date,
      title: item.title,
      amount: toRupees(item.amountMinor),
    })),
    paymentsToReview: view.reviewCount || null,
  });
}

export const moneyTools = [
  {
    name: 'list_transactions',
    title: 'List payments',
    access: 'read',
    description:
      'Payments and income, newest first (the last 30 days when no dates are given). For totals use spending_summary.',
    input: {
      from: date.optional(),
      to: date.optional(),
      query: z
        .string()
        .max(100)
        .optional()
        .describe('Words in the title, shop, note or category.'),
      category: category.optional(),
      type: kind.optional(),
      limit: limit(100, 30),
    },
    async run({ money, userId, today }, args) {
      needMoney(money);
      const { from, to } = range(args, { today, days: 30 });
      return money.run(userId, async (service) => {
        const page = await service.listTxns(userId, {
          from,
          to,
          q: args.query,
          category: await checkCategory(service, userId, args.category),
          direction: directionOf[args.type],
          limit: args.limit,
        });
        return {
          from,
          to,
          more: Boolean(page.nextCursor),
          payments: page.items.map(txnOut),
        };
      });
    },
  },
  {
    name: 'spending_summary',
    title: 'Spending summary',
    access: 'read',
    description:
      'Total spending and income between two dates (this month so far when left out), by category, with the biggest payments and budgets. Counts only the user’s own part: friends’ shares, refunds and money moved between own accounts are left out.',
    input: {
      from: date.optional(),
      to: date.optional(),
      category: category.optional(),
    },
    async run({ money, userId, today }, args) {
      needMoney(money);
      const { from, to } = range(
        args.from || args.to
          ? args
          : { from: `${monthOf(today)}-01`, to: today },
        { today, days: 30 },
      );
      return money.run(userId, async (service) => {
        const wanted = await checkCategory(service, userId, args.category);
        const rows = (
          await live(money, userId, { date: { $gte: from, $lte: to } })
        ).filter(
          (txn) =>
            !wanted ||
            txn.category === wanted ||
            txn.splits?.some((part) => part.category === wanted),
        );
        const totals = periodTotals(rows);
        const spends = rows.filter((txn) => spendDelta(txn) > 0);
        /** What counts here: of a payment split over categories, only the part asked for. */
        const partOf = (txn) =>
          wanted && txn.splits?.length
            ? txn.splits
                .filter((part) => part.category === wanted)
                .reduce((sum, part) => sum + part.amountMinor, 0)
            : ownMinor(txn);
        const categories = [...categorySpend(rows)]
          .filter(([name]) => !wanted || name === wanted)
          .sort((a, b) => b[1] - a[1]);
        const oneMonth = monthOf(from) === monthOf(to);
        const budgets = oneMonth
          ? await service.listBudgets(userId, monthOf(from))
          : [];
        return {
          from,
          to,
          currency: 'INR',
          spent: toRupees(
            wanted ? (categories[0]?.[1] ?? 0) : totals.spentMinor,
          ),
          income: toRupees(totals.incomeMinor),
          ...(wanted ? { category: wanted } : {}),
          payments: spends.length,
          byCategory: categories.map(([name, minor]) => ({
            category: name,
            spent: toRupees(minor),
          })),
          biggest: spends
            .toSorted((a, b) => partOf(b) - partOf(a))
            .slice(0, 5)
            .map((txn) => ({
              id: txn.id,
              date: txn.date,
              title: txn.title,
              amount: toRupees(partOf(txn)),
            })),
          ...(budgets.length
            ? { budgetsForWholeMonth: budgets.map(budgetOut) }
            : {}),
        };
      });
    },
  },
  {
    name: 'add_transaction',
    title: 'Add a payment or income',
    access: 'add',
    guardRepeat: true,
    description: `Save money the user spent or received. Leave the category out when unsure: LifeOS remembers it for shops it knows. ${usualCategories} For money lent to or borrowed from a person, use add_khata_entry.`,
    input: {
      title: title.describe('Short, for example "Lunch with Rahul".'),
      amount,
      type: kind.default('expense'),
      category: category.optional(),
      date: date.optional().describe('Today when left out.'),
      time: time.optional(),
      paidWith: paidWith.optional(),
      note: note.optional(),
    },
    async run({ money, userId, today }, args) {
      needMoney(money);
      const day = args.date ?? today;
      if (day > today) throw new ToolError('This day has not come yet.');
      return money.run(userId, async (service) => {
        const amountMinor = toMinor(args.amount);
        const direction = directionOf[args.type];
        const { txn } = await service.addTxn(userId, {
          title: args.title,
          amountMinor,
          direction,
          date: day,
          category: await checkCategory(service, userId, args.category),
          ...(args.time ? { time: args.time } : {}),
          ...(args.paidWith ? { channel: args.paidWith } : {}),
          ...(args.note ? { note: args.note } : {}),
        });
        // The phone may have saved the same payment from a bank message already.
        const alike = (
          await live(money, userId, {
            date: { $gte: addDays(day, -1), $lte: addDays(day, 1) },
          })
        ).filter(
          (other) =>
            other.id !== txn.id &&
            other.amountMinor === amountMinor &&
            other.direction === direction,
        );
        // Until the phone is linked, Money on the server and on the phone are two places.
        const phoneShowsIt =
          !money.store.mode || (await money.store.mode(userId)) === 'records';
        return {
          result: {
            saved: txnOut(txn),
            ...(phoneShowsIt
              ? {}
              : {
                  onlyOnWebsite:
                    'The LifeOS phone app does not show this payment until Money sync is on (phone app: More, Money sync).',
                }),
            ...(alike.length
              ? {
                  sameAmountNearby: alike.slice(0, 3).map(txnOut),
                  hint: 'LifeOS already had a payment of this amount around this day. Tell the user. If it is the same payment, take the new one back with undo_add.',
                }
              : {}),
          },
          change: {
            place: 'money.txns',
            entryIds: [txn.id],
            summary: `Added ${args.type}: ${txn.title}, ${inr(amountMinor)} (${txn.category}, ${txn.date})`,
          },
        };
      });
    },
  },
  {
    name: 'update_transaction',
    title: 'Change a payment',
    access: 'edit',
    description:
      'Change a payment or income. Send only what should change. Find the id with list_transactions.',
    input: {
      id: entryId,
      title: title.optional(),
      amount: amount.optional(),
      category: category.optional(),
      date: date.optional(),
      time: time.optional(),
      paidWith: paidWith.optional(),
      note: note.optional(),
      reviewed: z
        .literal(true)
        .optional()
        .describe('Takes the payment off the Review list.'),
    },
    async run({ money, userId }, args) {
      needMoney(money);
      return money.run(userId, async (service) => {
        const before = await service.getTxn(userId, args.id);
        if (before.splits?.length && (args.amount || args.category))
          throw new ToolError(
            'This payment is split over several categories, so its amount and category can only be changed in LifeOS itself.',
          );
        const patch = {
          title: args.title,
          amountMinor: args.amount && toMinor(args.amount),
          category: await checkCategory(service, userId, args.category),
          date: args.date,
          time: args.time,
          channel: args.paidWith,
          note: args.note,
          needsReview: args.reviewed ? false : undefined,
        };
        for (const key of Object.keys(patch))
          if (patch[key] === undefined) delete patch[key];
        if (!Object.keys(patch).length)
          throw new ToolError('Send at least one thing to change.');
        const after = await service.patchTxn(userId, args.id, patch);
        const words = (txn) => ({ ...txn, amount: toRupees(txn.amountMinor) });
        return {
          result: {
            saved: txnOut(after),
            changed: changesOf(words(before), words(after), {
              title: 'title',
              amount: 'amount',
              category: 'category',
              date: 'date',
              time: 'time',
              channel: 'paidWith',
              note: 'note',
              needsReview: 'needsReview',
            }),
          },
          change: {
            summary: `Changed payment: ${after.title}, ${inr(after.amountMinor)}`,
          },
        };
      });
    },
  },
  {
    name: 'set_budget',
    title: 'Set a budget',
    access: 'edit',
    description:
      'Set or replace a monthly budget, for all spending or for one category.',
    input: {
      amount,
      month: z
        .string()
        .regex(/^\d{4}-(0[1-9]|1[0-2])$/, 'Use a month like 2026-12.')
        .optional()
        .describe('This month when left out.'),
      category: category.optional().describe('All spending when left out.'),
    },
    async run({ money, userId, today }, args) {
      needMoney(money);
      const month = args.month ?? monthOf(today);
      // Budgets that come from the phone have no month of their own.
      const everyMonth = (await money.store.mode?.(userId)) === 'records';
      if (everyMonth && month !== monthOf(today))
        throw new ToolError(
          'This user’s budgets come from the phone app and count for every month, so they cannot be set for one other month. Leave the month out to change the budget itself.',
        );
      return money.run(userId, async (service) => {
        const name =
          (await checkCategory(service, userId, args.category, {
            expenseOnly: true,
            allowNone: false,
          })) ?? '*';
        const find = async () =>
          (await service.listBudgets(userId, month)).find(
            (budget) => budget.category === name,
          );
        const before = await find();
        await service.putBudget(userId, {
          month,
          category: name,
          limitMinor: toMinor(args.amount),
        });
        const saved = budgetOut(await find());
        return {
          result: {
            month: everyMonth ? 'every month' : month,
            saved,
            before: before ? toRupees(before.limitMinor) : null,
          },
          change: {
            summary: `Set budget: ${saved.category}, ${inr(toMinor(args.amount))} (${everyMonth ? 'every month' : month})`,
          },
        };
      });
    },
  },
];
