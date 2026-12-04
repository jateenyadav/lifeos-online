import { useEffect, useMemo, useSyncExternalStore } from 'react';
import { apiRequest } from '../api.js';

/*
 * The Gym store (docs/GYM.md §4). Every record lives in memory and in localStorage
 * (per user) for a fast first paint. Edits are applied at once, queued as changes
 * and pushed with POST /api/gym/sync. Pulls page with the cursor while `more` is true.
 * Last write wins everywhere: a record only replaces one with an older updatedAt.
 */

export const gymSettings = {
  pushDelay: 700, // ms to wait after an edit before pushing (edits in a row go together)
  refreshAfter: 30000, // pull again on focus if the last sync is older than this
  batch: 500, // max changes per call (§4)
};

export const keyOf = (col, id) => `${col}:${id}`;

const clean = (change) => ({
  col: change.col,
  id: change.id,
  updatedAt: Number(change.updatedAt) || 0,
  deleted: Boolean(change.deleted),
  data: change.deleted ? {} : (change.data ?? {}),
});

/** Applies incoming records with last-write-wins. Mutates `map`; returns how many changed. */
export function mergeRecords(map, changes = []) {
  let changed = 0;
  for (const raw of changes) {
    if (!raw?.col || !raw?.id) continue;
    const incoming = clean(raw);
    const key = keyOf(incoming.col, incoming.id);
    const current = map.get(key);
    if (current && current.updatedAt > incoming.updatedAt) continue;
    if (
      current &&
      current.updatedAt === incoming.updatedAt &&
      current.deleted === incoming.deleted &&
      JSON.stringify(current.data) === JSON.stringify(incoming.data)
    )
      continue;
    map.set(key, incoming);
    changed += 1;
  }
  return changed;
}

export const uuid = () =>
  globalThis.crypto?.randomUUID?.() ??
  'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c) => {
    const r = (Math.random() * 16) | 0;
    return (c === 'x' ? r : (r & 0x3) | 0x8).toString(16);
  });

const storageKey = (userId) => `lifeos.gym.v1.${userId}`;

function readCache(storage, userId) {
  try {
    const raw = storage?.getItem(storageKey(userId));
    if (!raw) return null;
    const value = JSON.parse(raw);
    return value && typeof value === 'object' ? value : null;
  } catch {
    return null;
  }
}

/** Turns an API failure into words the person can act on. */
export function syncProblem(failure) {
  const status = failure?.status;
  if (status === 401)
    return {
      kind: 'expired',
      message: 'Your session has ended. Please sign in again.',
    };
  if (status === 0 || status === 429 || status >= 500 || status == null)
    return {
      kind: 'offline',
      message:
        'Cannot reach the server right now (it may be waking up). Your changes are kept on this device and will be sent when it is back.',
    };
  return {
    kind: 'error',
    message: `Some gym changes could not be saved: ${failure.message}`,
  };
}

export function createGymStore({
  userId = 'anon',
  request = (body) => apiRequest('/gym/sync', { method: 'POST', body }),
  storage = typeof window === 'undefined' ? null : window.localStorage,
  onExpired,
  now = () => Date.now(),
  autoRetry = true,
} = {}) {
  const cache = readCache(storage, userId);
  const records = new Map();
  mergeRecords(records, cache?.records);
  const outbox = new Map();
  for (const change of cache?.outbox ?? [])
    if (change?.col && change.col !== 'health')
      outbox.set(keyOf(change.col, change.id), clean(change));
  // Changes the server refused (400 with `index`): kept locally, not resent until edited again.
  const parked = new Map();
  for (const item of cache?.parked ?? [])
    if (item?.col && item.col !== 'health')
      parked.set(keyOf(item.col, item.id), item);
  let cursor = Number(cache?.cursor) || 0;
  let expired = onExpired;
  const listeners = new Set();
  let snapshot = {
    version: 0,
    status: 'idle', // idle | syncing | offline | error
    error: '',
    loaded: Boolean(cache),
    synced: false,
    pending: outbox.size,
    parked: [...parked.values()],
    lastSync: null,
  };
  const lists = new Map();
  let running = null;
  let again = false;
  let pushTimer = null;
  let persistTimer = null;
  let retryTimer = null;
  let retries = 0;
  let disposed = false;

  const emit = (patch = {}, changedData = false) => {
    snapshot = {
      ...snapshot,
      ...patch,
      pending: outbox.size,
      parked: [...parked.values()],
      version: snapshot.version + (changedData ? 1 : 0),
    };
    if (changedData) lists.clear();
    listeners.forEach((listener) => listener());
  };

  function persistNow() {
    clearTimeout(persistTimer);
    persistTimer = null;
    try {
      storage?.setItem(
        storageKey(userId),
        JSON.stringify({
          cursor,
          records: [...records.values()],
          outbox: [...outbox.values()],
          parked: [...parked.values()],
        }),
      );
    } catch {
      /* Storage full or blocked: the server copy is still the source. */
    }
  }
  const persistSoon = () => {
    if (!persistTimer) persistTimer = setTimeout(persistNow, 250);
  };

  function schedulePush() {
    clearTimeout(pushTimer);
    pushTimer = setTimeout(() => {
      pushTimer = null;
      sync();
    }, gymSettings.pushDelay);
  }

  function scheduleRetry() {
    if (!autoRetry || disposed) return;
    clearTimeout(retryTimer);
    const wait = [3000, 10000, 30000, 60000][Math.min(retries, 3)];
    retries += 1;
    retryTimer = setTimeout(() => sync(), wait);
  }

  function write(col, id, data, deleted = false) {
    if (col === 'health')
      throw new Error('The website does not write health records.');
    const key = keyOf(col, id);
    const current = records.get(key);
    // Rows carry id and updatedAt for the screens; they are not part of `data`.
    const values = { ...data };
    delete values.id;
    delete values.updatedAt;
    const change = {
      col,
      id,
      updatedAt: Math.max(now(), (current?.updatedAt ?? 0) + 1),
      deleted,
      data: deleted ? {} : values,
    };
    records.set(key, change);
    outbox.set(key, change);
    parked.delete(key); // a new edit gets a new try
    persistSoon();
    emit({}, true);
    schedulePush();
    return change;
  }

  async function runSync() {
    emit({ status: 'syncing' });
    try {
      do {
        again = false;
        let more = true;
        while (more || outbox.size) {
          const batch = [...outbox.values()].slice(0, gymSettings.batch);
          let result;
          try {
            result = await request({ cursor, changes: batch });
          } catch (failure) {
            const index = failure?.body?.index ?? failure?.index;
            const bad =
              failure?.status === 400 && Number.isInteger(index)
                ? batch[index]
                : null;
            if (!bad) throw failure;
            // Park the one bad change and send the rest right away (§4).
            const key = keyOf(bad.col, bad.id);
            if (outbox.get(key) === bad) outbox.delete(key);
            parked.set(key, {
              col: bad.col,
              id: bad.id,
              updatedAt: bad.updatedAt,
              error: failure.message,
            });
            persistSoon();
            emit();
            continue;
          }
          for (const change of batch) {
            const key = keyOf(change.col, change.id);
            if (outbox.get(key) === change) outbox.delete(key);
          }
          const changed = mergeRecords(records, result?.changes);
          if (typeof result?.cursor === 'number') cursor = result.cursor;
          more = Boolean(result?.more);
          persistSoon();
          emit({}, changed > 0);
          if (!batch.length && !more) break;
        }
      } while (again);
      retries = 0;
      persistNow();
      emit({
        status: 'idle',
        error: '',
        loaded: true,
        synced: true,
        lastSync: now(),
      });
    } catch (failure) {
      if (failure?.name === 'AbortError') return;
      const problem = syncProblem(failure);
      persistNow();
      emit({
        status: problem.kind === 'offline' ? 'offline' : 'error',
        error: problem.message,
      });
      if (problem.kind === 'expired') expired?.();
      if (problem.kind === 'offline') scheduleRetry();
    }
  }

  function sync() {
    if (disposed) return Promise.resolve();
    clearTimeout(retryTimer);
    if (running) {
      again = true;
      return running;
    }
    running = runSync().finally(() => {
      running = null;
    });
    return running;
  }

  /** Rows of one collection (live records only), as `{ ...data, id, updatedAt }`. */
  function list(col) {
    if (!lists.has(col)) {
      const rows = [];
      for (const record of records.values())
        if (record.col === col && !record.deleted)
          rows.push({
            ...record.data,
            id: record.id,
            updatedAt: record.updatedAt,
          });
      lists.set(col, rows);
    }
    return lists.get(col);
  }
  function get(col, id) {
    const record = records.get(keyOf(col, id));
    return record && !record.deleted
      ? { ...record.data, id: record.id, updatedAt: record.updatedAt }
      : null;
  }

  const onFocus = () => {
    if (
      !snapshot.lastSync ||
      now() - snapshot.lastSync > gymSettings.refreshAfter ||
      outbox.size
    )
      sync();
  };
  const onOnline = () => sync();
  const onHide = () => persistNow();
  if (typeof window !== 'undefined') {
    window.addEventListener('focus', onFocus);
    window.addEventListener('online', onOnline);
    window.addEventListener('pagehide', onHide);
  }

  return {
    userId,
    subscribe(listener) {
      listeners.add(listener);
      return () => listeners.delete(listener);
    },
    getSnapshot: () => snapshot,
    list,
    get,
    /** Saves a record (data replaces the old data) and queues it for the server. */
    put: (col, id, data) => write(col, id ?? uuid(), data),
    /** Merges values into an existing record's data. */
    patch: (col, id, values) => {
      const current = records.get(keyOf(col, id));
      return write(col, id, {
        ...(current && !current.deleted ? current.data : {}),
        ...values,
      });
    },
    remove: (col, id) => write(col, id, {}, true),
    sync,
    /** Pull if we never did, or if it has been a while. */
    start() {
      if (!snapshot.synced && !running) return sync();
      onFocus();
      return running ?? Promise.resolve();
    },
    /** Push now instead of waiting for the short delay. */
    flush() {
      clearTimeout(pushTimer);
      pushTimer = null;
      return sync();
    },
    persistNow,
    setOnExpired(callback) {
      expired = callback;
    },
    get cursor() {
      return cursor;
    },
    get outbox() {
      return [...outbox.values()];
    },
    get parked() {
      return [...parked.values()];
    },
    dispose() {
      disposed = true;
      clearTimeout(pushTimer);
      clearTimeout(retryTimer);
      if (persistTimer) persistNow();
      if (typeof window !== 'undefined') {
        window.removeEventListener('focus', onFocus);
        window.removeEventListener('online', onOnline);
        window.removeEventListener('pagehide', onHide);
      }
      listeners.clear();
    },
  };
}

/* ---------- One store per signed-in user, shared by Today's card and the Gym space ---------- */

const stores = new Map();
export function gymStoreFor(userId) {
  if (!stores.has(userId)) stores.set(userId, createGymStore({ userId }));
  return stores.get(userId);
}
/** Test helper and sign-out: drop every store (the local cache stays). */
export function forgetGymStores() {
  for (const store of stores.values()) store.dispose();
  stores.clear();
}

/** Connects a component to the user's gym store and starts a pull. */
export function useGymStore(user, onSessionExpired) {
  const userId = user?.id ?? 'anon';
  const store = useMemo(() => gymStoreFor(userId), [userId]);
  useEffect(() => {
    store.setOnExpired(onSessionExpired);
  }, [store, onSessionExpired]);
  useEffect(() => {
    store.start();
  }, [store]);
  const snap = useSyncExternalStore(store.subscribe, store.getSnapshot);
  return { store, snap };
}
