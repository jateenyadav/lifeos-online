import request from 'supertest';
import { createApp } from '../../src/app.js';
import { hashToken } from '../../src/auth.js';
import { createHash } from 'node:crypto';
import { createMemoryMoneyStore } from '../../src/money/memory-store.js';
import { createMemoryMoneyRecords } from '../../src/money/records-memory.js';
import { createSwitchStore } from '../../src/money/store-switch.js';
import { createMemoryGymStore } from '../../src/gym/memory-store.js';
import { categories, incomeCategories } from '../../src/money/constants.js';

/** Old spending-space rows for the migration (only `list` is needed). */
export function fakeWorkspaces(rows = {}) {
  return {
    list: async (collection, userId) =>
      (rows[collection] ?? []).filter(
        (row) => (row.userId ?? 'owner-1') === userId,
      ),
    listForAi: async () => [],
  };
}

export const today = () => new Date().toISOString().slice(0, 10);
export const daysAgo = (days) =>
  new Date(Date.now() - days * 86400000).toISOString().slice(0, 10);

/** Same uid shape as SpendSense system categories: sha1('sys:' + name), first 24 hex. */
export const systemUid = (name) =>
  createHash('sha1').update(`sys:${name}`).digest('hex').slice(0, 24);

/** The server's fixed category list as phone category records (for record-mode tests). */
export const categoryChanges = (updatedAt = 1) =>
  categories.map((name, index) => ({
    col: 'category',
    id: systemUid(name),
    updatedAt,
    deleted: false,
    data: {
      uid: systemUid(name),
      name,
      iconCode: 57344 + index,
      colorValue: 0xff4caf50,
      kind: incomeCategories.includes(name) ? 'income' : 'expense',
      isSystem: true,
      sortOrder: index,
    },
  }));

/**
 * `LIFEOS_TEST_MONEY_STORE=records` (money-api-records.test.js) runs the same tests with both users
 * linked: every Money call then goes through the record store (docs/MONEY_SYNC.md §7).
 */
export const recordMode = () =>
  process.env.LIFEOS_TEST_MONEY_STORE === 'records';

/** An app with two signed-in users and in-memory Money and Gym stores. */
export function moneyFixture({
  workspaces = fakeWorkspaces(),
  mode = recordMode() ? 'records' : 'mongo',
} = {}) {
  const money = createMemoryMoneyStore();
  const moneyRecords = createMemoryMoneyRecords();
  const store = createSwitchStore({ base: money, records: moneyRecords });
  const gym = createMemoryGymStore();
  const tokens = ['a'.repeat(43), 'b'.repeat(43)];
  const owners = [
    { _id: 'owner-1', name: 'First', email: 'first@example.com' },
    { _id: 'owner-2', name: 'Second', email: 'second@example.com' },
  ];
  const app = createApp({
    config: {
      webOrigins: ['http://localhost:5173'],
      sessionDays: 7,
      production: false,
      cookieSameSite: 'lax',
      trustProxyHops: 0,
    },
    users: { findById: async (id) => owners.find((owner) => owner._id === id) },
    sessions: {
      findActive: async (hash) => {
        const index = tokens.findIndex((token) => hashToken(token) === hash);
        return index < 0
          ? null
          : {
              userId: owners[index]._id,
              expiresAt: new Date(Date.now() + 60000),
            };
      },
    },
    verifyGoogle: async () => {},
    workspaces,
    money: store,
    gym,
  });
  const ready =
    mode === 'records'
      ? Promise.all(
          owners.map(async (owner) => {
            await money.setStoreMode(owner._id, 'records');
            await moneyRecords.apply(owner._id, categoryChanges(), {
              fromPhone: true,
            });
          }),
        )
      : Promise.resolve();
  // Each call waits for the record-mode seed; supertest calls are thenables, so `.expect()` still
  // chains on the returned object.
  const as = (index) => (method, path, body) => {
    const agent = request(app);
    const call = agent[method](`/api/money${path}`)
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${tokens[index]}`);
    const sent = body === undefined ? call : call.send(body);
    const then = sent.then.bind(sent);
    sent.then = (resolve, reject) => ready.then(() => then(resolve, reject));
    return sent;
  };
  return {
    app,
    money,
    moneyRecords,
    store,
    gym,
    me: as(0),
    other: as(1),
    tokens,
    ready,
    mode,
  };
}
