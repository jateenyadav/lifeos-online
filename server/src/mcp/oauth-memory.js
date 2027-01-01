/** In-memory storage for AI app sign-ins, same contract as oauth-models.js. Used by tests. */
export function createMemoryOAuthStore() {
  const clients = new Map();
  const grants = new Map();
  const copy = (row) => (row ? structuredClone(row) : null);
  const live = (row, now) => (row && row.expiresAt > now ? row : null);
  return {
    _clients: clients,
    _grants: grants,
    async createClient(values) {
      clients.set(values.clientId, structuredClone(values));
    },
    async findClient(clientId, now) {
      return copy(live(clients.get(clientId), now));
    },
    async keepClient(clientId, expiresAt) {
      if (clients.has(clientId)) clients.get(clientId).expiresAt = expiresAt;
    },
    async addGrant(values) {
      grants.set(values.hash, structuredClone(values));
    },
    async findGrant(type, hash, now) {
      const row = live(grants.get(hash), now);
      return row?.type === type ? copy(row) : null;
    },
    async useGrant(type, hash, now) {
      const row = live(grants.get(hash), now);
      if (row?.type !== type || row.usedAt) return null;
      const before = copy(row);
      row.usedAt = now;
      return before;
    },
    async setGrant(hash, values) {
      if (grants.has(hash)) Object.assign(grants.get(hash), values);
    },
    async removeGrant(hash) {
      grants.delete(hash);
    },
    async removeKeyGrants(keyId) {
      for (const [hash, row] of grants)
        if (row.keyId === keyId) grants.delete(hash);
    },
  };
}
