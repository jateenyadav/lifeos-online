/**
 * In-memory Gym store with the same contract as store-mongo.js (docs/GYM.md §4). Used by tests.
 *
 * apply(userId, changes): last write wins on `updatedAt`. On a tie the stored record is kept, so
 * sending the same change twice changes nothing. Every saved change gets the next per-user `seq`.
 */
import { checkRecordLimit } from './schemas.js';

const out = ({ col, id, updatedAt, deleted, data }) =>
  structuredClone({ col, id, updatedAt, deleted, data });

export function createMemoryGymStore() {
  const records = new Map();
  const counters = new Map();
  const key = (userId, col, id) => `${userId}\u0000${col}\u0000${id}`;
  const owned = (userId) =>
    [...records.values()].filter((row) => row.userId === String(userId));

  return {
    /** Raw rows, for tests. */
    _rows: () => [...records.values()].map((row) => structuredClone(row)),
    _counters: () => new Map(counters),
    async apply(userId, changes) {
      const user = String(userId);
      await checkRecordLimit(
        changes,
        (change) => !records.has(key(user, change.col, change.id)),
        (col) => owned(user).filter((row) => row.col === col).length,
      );
      let saved = 0;
      for (const change of changes) {
        const id = key(user, change.col, change.id);
        const stored = records.get(id);
        if (stored && stored.updatedAt >= change.updatedAt) continue;
        const seq = (counters.get(user) ?? 0) + 1;
        counters.set(user, seq);
        records.set(id, { ...structuredClone(change), userId: user, seq });
        saved += 1;
      }
      return { saved, kept: changes.length - saved };
    },
    /** Live records of one kind; `from`/`to` filter on `data.date`. */
    async list(userId, col, { from, to } = {}) {
      return owned(userId)
        .filter(
          (row) =>
            row.col === col &&
            !row.deleted &&
            (!from || row.data.date >= from) &&
            (!to || row.data.date <= to),
        )
        .map(({ id, updatedAt, data }) =>
          structuredClone({ id, updatedAt, data }),
        );
    },
    async since(userId, cursor, limit) {
      const rows = owned(userId)
        .filter((row) => row.seq > cursor)
        .sort((a, b) => a.seq - b.seq);
      const page = rows.slice(0, limit);
      return {
        changes: page.map(out),
        cursor: page.at(-1)?.seq ?? cursor,
        more: rows.length > limit,
      };
    },
    async deleteUser(userId) {
      for (const [id, row] of records)
        if (row.userId === String(userId)) records.delete(id);
      counters.delete(String(userId));
    },
    /** Removes tombstones whose updatedAt is before `before` (ms). */
    async purgeTombstones(before) {
      let removed = 0;
      for (const [id, row] of records)
        if (row.deleted && row.updatedAt < before) {
          records.delete(id);
          removed += 1;
        }
      return removed;
    },
  };
}
