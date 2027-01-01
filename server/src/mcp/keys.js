/**
 * Keys for AI apps (docs/CONNECT_AI.md). A key opens only /api/mcp, never the normal API, and a
 * normal sign-in never opens /api/mcp. Only a SHA-256 fingerprint is stored, so a key can be
 * shown once. It stops by itself after 90 days without use; its owner can switch it off any time.
 */
import { randomBytes } from 'node:crypto';
import { ApiError, hashToken } from '../auth.js';
import { DEFAULT_TZ, validTimeZone } from '../money/tz.js';
import { createSerial } from '../serial.js';

/** Each level can do everything the one before it can. */
export const accessLevels = ['read', 'add', 'edit'];
export const allows = (key, access) =>
  accessLevels.indexOf(key.access) >= accessLevels.indexOf(access);

export const keyLimits = { perUser: 10, idleDays: 90 };
const keyPattern = /^lifeos_[A-Za-z0-9_-]{43}$/;
const MINUTE = 60000;

/** What the website may see: never the hash. */
export const keyOut = (row) => ({
  id: row.id,
  name: row.name,
  access: row.access,
  hint: row.hint,
  createdAt: row.createdAt,
  lastUsedAt: row.lastUsedAt ?? null,
  expiresAt: row.expiresAt,
});

export function createKeyService({ store, users, now = () => new Date() }) {
  const idleEnd = (at) =>
    new Date(at.getTime() + keyLimits.idleDays * 86400000);
  const oneByOne = createSerial(); // so two requests at once cannot pass the limit together
  /** The key's row while it is on, not too old, and its account exists. */
  async function working(keyHash, id) {
    const at = now();
    const row = id
      ? await store.findKeyById(id, at)
      : await store.findKey(keyHash, at);
    const user = row && (await users.findById(row.userId));
    const over = user?.demoExpiresAt && new Date(user.demoExpiresAt) <= at;
    return user && !over ? row : null;
  }
  async function checkRoom(userId) {
    if ((await store.listKeys(userId, now())).length >= keyLimits.perUser)
      throw new ApiError(
        409,
        `You already have ${keyLimits.perUser} connected apps. Switch one off first.`,
      );
  }
  /** Being used keeps it alive. Once a minute is enough to write that down. */
  async function touched(row) {
    const at = now();
    if (row && (!row.lastUsedAt || at - row.lastUsedAt > MINUTE))
      await store.touchKey(row.id, { lastUsedAt: at, expiresAt: idleEnd(at) });
    return row;
  }
  async function create(userId, { name, access, timeZone }, viaSignIn = false) {
    const at = now();
    await checkRoom(userId);
    const key = `lifeos_${randomBytes(32).toString('base64url')}`;
    const row = await store.createKey({
      userId,
      keyHash: hashToken(key),
      // An app that signed in (oauth.js) never sees this key; it has its own tokens.
      hint: viaSignIn ? '' : key.slice(-4),
      name,
      access,
      timeZone: validTimeZone(timeZone) ? timeZone : DEFAULT_TZ,
      expiresAt: idleEnd(at),
    });
    return { key, item: keyOut(row) };
  }
  return {
    list: async (userId) => (await store.listKeys(userId, now())).map(keyOut),
    create: (userId, values) => oneByOne(userId, () => create(userId, values)),
    createForApp: async (userId, values) =>
      (await oneByOne(userId, () => create(userId, values, true))).item,
    checkRoom,
    /** The same as `authenticate`, for an app that signed in and has a token instead. */
    authenticateId: async (id) => touched(await working(null, id)),
    async remove(userId, id) {
      if (!(await store.removeKey(userId, id)))
        throw new ApiError(404, 'This key was not found.');
    },
    /** Asked again right before each save, because a save can wait its turn. */
    stillWorks: async (key) => Boolean(await working(key.keyHash)),
    /** The key's row, or null when it is wrong, switched off, too old or its account is gone. */
    async authenticate(key) {
      if (!keyPattern.test(key ?? '')) return null;
      return touched(await working(hashToken(key)));
    },
  };
}
