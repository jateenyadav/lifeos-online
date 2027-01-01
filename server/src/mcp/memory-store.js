/** In-memory storage for AI keys and changes, same contract as models.js. Used by tests. */
export function createMemoryConnectStore() {
  const keys = new Map();
  const changes = [];
  let counter = 0;
  const nextId = () => (++counter).toString(16).padStart(24, '0');
  const copy = (row) => (row ? structuredClone(row) : null);
  const newest = (rows) => rows.toReversed();
  return {
    /** Raw rows, for tests. */
    _keys: keys,
    _changes: changes,
    async createKey(values) {
      const row = {
        lastUsedAt: null,
        createdAt: new Date(),
        ...values,
        id: nextId(),
      };
      keys.set(row.id, row);
      return copy(row);
    },
    async listKeys(userId, now) {
      return newest(
        [...keys.values()].filter(
          (row) => row.userId === userId && row.expiresAt > now,
        ),
      ).map(copy);
    },
    async findKey(keyHash, now) {
      return copy(
        [...keys.values()].find(
          (row) => row.keyHash === keyHash && row.expiresAt > now,
        ),
      );
    },
    async findKeyById(id, now) {
      const row = keys.get(id);
      return row && row.expiresAt > now ? copy(row) : null;
    },
    async touchKey(id, values) {
      if (keys.has(id)) Object.assign(keys.get(id), values);
    },
    async removeKey(userId, id) {
      return keys.get(id)?.userId === userId && keys.delete(id);
    },
    async addChange(values) {
      const row = {
        undoneIds: [],
        createdAt: new Date(),
        ...values,
        id: nextId(),
      };
      changes.push(row);
      return copy(row);
    },
    async recentChanges(userId, limit) {
      return newest(changes.filter((row) => row.userId === userId))
        .slice(0, limit)
        .map(copy);
    },
    async findSave(userId, { entryId, fingerprint, since }) {
      return copy(
        changes.findLast(
          (row) =>
            row.userId === userId &&
            row.createdAt >= since &&
            (!entryId ||
              (row.kind === 'add' &&
                row.entryIds.includes(entryId) &&
                !row.undoneIds.includes(entryId))) &&
            (!fingerprint || row.fingerprint === fingerprint),
        ),
      );
    },
    async setStamp(userId, id, entryId, stamp) {
      const row = changes.find(
        (item) => item.id === id && item.userId === userId,
      );
      if (row) row.undo.stamps[entryId] = stamp;
    },
    async markUndone(userId, id, entryId) {
      const row = changes.find(
        (item) => item.id === id && item.userId === userId,
      );
      if (row && !row.undoneIds.includes(entryId)) row.undoneIds.push(entryId);
    },
  };
}
