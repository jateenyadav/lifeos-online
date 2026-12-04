/**
 * In-memory Money sync records + blobs with the same contract as records-mongo.js
 * (docs/MONEY_SYNC.md §4). Used by the tests.
 *
 * apply(userId, changes, { fromPhone }): last write wins on `updatedAt` (a tie keeps the stored
 * record). A phone change keeps the stored `ext` (server-only fields); a server change brings its
 * own `ext`. Every saved change gets the next per-user `seq`.
 */
import { checkRecordLimit } from './sync-schemas.js';

const envelope = ({ col, id, updatedAt, deleted, data }) =>
  structuredClone({ col, id, updatedAt, deleted, data });
const full = (row) =>
  structuredClone({
    col: row.col,
    id: row.id,
    updatedAt: row.updatedAt,
    deleted: row.deleted,
    data: row.data,
    ext: row.ext ?? {},
    seq: row.seq,
  });
const blobMeta = ({ data: _data, userId: _userId, ...meta }) => ({ ...meta });

export function createMemoryMoneyRecords() {
  const records = new Map();
  const counters = new Map();
  const blobs = new Map();
  const key = (userId, col, id) => `${userId}\u0000${col}\u0000${id}`;
  const owned = (userId) =>
    [...records.values()].filter((row) => row.userId === String(userId));
  const counter = (userId) => {
    const user = String(userId);
    if (!counters.has(user))
      counters.set(user, { seq: 0, lastPhoneSyncAt: null });
    return counters.get(user);
  };

  return {
    /** Raw rows, for tests. */
    _rows: () => [...records.values()].map((row) => structuredClone(row)),
    _blobs: () => [...blobs.values()].map((row) => structuredClone(row)),
    async apply(userId, changes, { fromPhone = false } = {}) {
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
        const state = counter(user);
        state.seq += 1;
        records.set(id, {
          userId: user,
          col: change.col,
          id: change.id,
          updatedAt: change.updatedAt,
          deleted: Boolean(change.deleted),
          data: structuredClone(change.deleted ? {} : change.data),
          ext: structuredClone(
            fromPhone ? (stored?.ext ?? {}) : (change.ext ?? {}),
          ),
          seq: state.seq,
        });
        saved += 1;
      }
      return { saved, kept: changes.length - saved };
    },
    /** Envelopes after `cursor` for the phone (never `ext`). */
    async since(userId, cursor, limit) {
      const rows = owned(userId)
        .filter((row) => row.seq > cursor)
        .sort((a, b) => a.seq - b.seq);
      const page = rows.slice(0, limit);
      return {
        changes: page.map(envelope),
        cursor: page.at(-1)?.seq ?? cursor,
        more: rows.length > limit,
      };
    },
    /** Full records (with `ext` and `seq`) after `cursor`, for the record store's cache. */
    async changedSince(userId, cursor) {
      return owned(userId)
        .filter((row) => row.seq > cursor)
        .sort((a, b) => a.seq - b.seq)
        .map(full);
    },
    async seq(userId) {
      return counters.get(String(userId))?.seq ?? 0;
    },
    async status(userId) {
      const state = counters.get(String(userId));
      return {
        seq: state?.seq ?? 0,
        lastPhoneSyncAt: state?.lastPhoneSyncAt ?? null,
      };
    },
    async markPhoneSync(userId, at = new Date()) {
      counter(userId).lastPhoneSyncAt = new Date(at).toISOString();
    },
    /** "Stop syncing": records and blobs go, the seq counter stays so cursors never go back. */
    async removeAll(userId) {
      for (const [id, row] of records)
        if (row.userId === String(userId)) records.delete(id);
      for (const [id, row] of blobs)
        if (row.userId === String(userId)) blobs.delete(id);
      const state = counters.get(String(userId));
      if (state) state.lastPhoneSyncAt = null;
    },
    async deleteUser(userId) {
      await this.removeAll(userId);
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

    // ---------- blobs (photo bytes) ----------
    async putBlob(userId, id, values) {
      blobs.set(`${userId}\u0000${id}`, {
        ...structuredClone(values),
        data: Buffer.from(values.data),
        userId: String(userId),
        id,
      });
    },
    async updateBlob(userId, id, patch) {
      const row = blobs.get(`${userId}\u0000${id}`);
      if (row) Object.assign(row, structuredClone(patch));
    },
    async getBlob(userId, id) {
      const row = blobs.get(`${userId}\u0000${id}`);
      return row ? { ...blobMeta(row), data: Buffer.from(row.data) } : null;
    },
    /** Every blob of a user without its bytes. */
    async listBlobs(userId) {
      return [...blobs.values()]
        .filter((row) => row.userId === String(userId))
        .map((row) => structuredClone(blobMeta(row)));
    },
    async removeBlob(userId, id) {
      return blobs.delete(`${userId}\u0000${id}`);
    },
  };
}
