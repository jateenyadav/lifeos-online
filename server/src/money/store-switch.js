/**
 * Picks the Money store per user (docs/MONEY_SYNC.md §1): `'mongo'` (default, the Money v2
 * collections) or `'records'` (after the phone linked: rows come from the synced records through
 * record-store.js). The service, Personal AI and demo code see one store with the usual contract.
 *
 * `serial(userId, task)` is the per-user queue shared by website writes and phone syncs, so the
 * service never works on a half-applied sync and seq numbers are written in order
 * (single server process).
 */
import { createRecordStore } from './record-store.js';

const methods = [
  'list',
  'find',
  'findOne',
  'count',
  'create',
  'update',
  'updateMany',
  'remove',
  'removeMany',
];

export function createSwitchStore({ base, records, now }) {
  const recordStore = createRecordStore({ records, now });
  const modes = new Map();
  const queues = new Map();

  async function mode(userId) {
    const key = String(userId);
    if (!modes.has(key))
      modes.set(key, (await base.storeMode?.(userId)) ?? 'mongo');
    return modes.get(key);
  }
  const pick = async (userId) =>
    (await mode(userId)) === 'records' ? recordStore : base;

  const store = Object.fromEntries(
    methods.map((method) => [
      method,
      async (collection, userId, ...rest) =>
        (await pick(userId))[method](collection, userId, ...rest),
    ]),
  );

  return {
    ...store,
    async migratedAt(userId) {
      // Old spending-space data is never copied into a linked user's records.
      return (await mode(userId)) === 'records'
        ? 'records'
        : base.migratedAt(userId);
    },
    markMigrated: (userId) => base.markMigrated(userId),
    /** The user's own categories when linked; null means the fixed Money v2 list. */
    async categories(userId) {
      return (await mode(userId)) === 'records'
        ? recordStore.categories(userId)
        : null;
    },
    /** Collections only a linked user has (phone settlements). */
    async keeps(userId, collection) {
      return collection === 'settlements' && (await mode(userId)) === 'records';
    },
    mode,
    async setMode(userId, value) {
      await base.setStoreMode(userId, value);
      modes.set(String(userId), value);
      recordStore.forget(userId);
    },
    /** Deletes every Money v2 document of the user in the Mongo store. */
    clearBase: (userId) => base.removeAllFor(userId),
    /** Copies them aside first (before the phone's data takes over). */
    keepBase: (userId) => base.archiveAllFor(userId),
    serial(userId, task) {
      const key = String(userId);
      const previous = queues.get(key) ?? Promise.resolve();
      const run = previous.then(task);
      const tail = run.catch(() => {});
      queues.set(key, tail);
      void tail.then(() => {
        if (queues.get(key) === tail) queues.delete(key);
      });
      return run;
    },
    records,
    recordStore,
    base,
  };
}
