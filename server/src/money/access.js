/**
 * One Money service for every way in: the website's routes and AI apps (docs/CONNECT_AI.md).
 * It keeps the two rules each caller must follow: the old spending data is copied first, and a
 * linked user's work waits its turn behind phone syncs, so nothing ever sees half of a sync.
 */
import { createMigrator } from './migrate.js';
import { createMoneyService } from './service.js';

export function createMoneyAccess({ store, workspaces, now }) {
  const service = createMoneyService({ store, now });
  const ensureMigrated = createMigrator({ store, workspaces, service });
  const migrated = new Set();
  async function prepare(userId) {
    if (migrated.has(userId)) return;
    await ensureMigrated(userId);
    migrated.add(userId);
  }
  return {
    store,
    service,
    prepare,
    async run(userId, task) {
      await prepare(userId);
      if (!store.serial || (await store.mode(userId)) !== 'records')
        return task(service);
      return store.serial(userId, () => task(service));
    },
  };
}
