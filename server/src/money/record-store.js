/**
 * Money store over sync records (docs/MONEY_SYNC.md §1). Same contract as store-mongo.js /
 * memory-store.js (list/find/findOne/count/create/update/updateMany/remove/removeMany), so the
 * Money service runs unchanged for a user whose phone is linked.
 *
 * Reads come from a per-user cache of records and translated rows. Before every call the cache is
 * brought up to date by `seq`: only the records changed since the cached seq are read and only the
 * rows they touch are translated again. Writes turn the changed row back into record changes
 * (translate.js) and save them as server changes (they keep `ext`), which the phone then pulls.
 * Callers serialise writes per user (store-switch.js `serial`).
 */
import { createHash, randomBytes } from 'node:crypto';
import { nameKey } from './bulk-import.js';
import { matchesFilter } from './memory-store.js';
import { moneyCollections } from './sync-schemas.js';
import {
  colOf,
  iso,
  readRecord,
  UNCATEGORIZED,
  writeRow,
} from './translate.js';
import { DEFAULT_TZ, localDay, validTimeZone } from './tz.js';

/**
 * New server uids are shaped like Mongo ObjectIds (seconds, process random, counter), so they
 * sort by creation time like Money v2 ids do (the service breaks date ties by id).
 */
const processRandom = randomBytes(5).toString('hex');
let uidCounter = randomBytes(3).readUIntBE(0, 3);
export const newUid = () => {
  uidCounter = (uidCounter + 1) % 0x1000000;
  return (
    Math.floor(Date.now() / 1000)
      .toString(16)
      .padStart(8, '0')
      .slice(-8) +
    processRandom +
    uidCounter.toString(16).padStart(6, '0')
  );
};
const rowCollections = [
  'txns',
  'accounts',
  'contacts',
  'entries',
  'adjustments',
  'settlements',
  'photos',
  'merchants',
];
/** Child → parent links the cache keeps an index for. */
const links = {
  entry: 'linkedTransactionId',
  split: 'transactionId',
  card: 'accountId',
  snapshot: 'accountId',
};
const live = (rec) => (rec && !rec.deleted ? rec : null);
const clean = (values) =>
  Object.fromEntries(
    Object.entries(values).filter(([, value]) => value !== undefined),
  );
const duplicate = () =>
  Object.assign(new Error('Duplicate key'), { code: 11000 });
const contactKey = (name) => nameKey(name) || String(name).trim().toLowerCase();

function newState() {
  return {
    seq: 0,
    recs: new Map(moneyCollections.map((col) => [col, new Map()])),
    rows: new Map(rowCollections.map((name) => [name, new Map()])),
    index: new Map(Object.keys(links).map((col) => [col, new Map()])),
    catByName: new Map(),
    tz: DEFAULT_TZ,
    orphans: new Map(),
  };
}

export function createRecordStore({
  records,
  now = () => new Date(),
  maxUsers = 25,
}) {
  const caches = new Map();
  const loading = new Map();

  // ---------- cache ----------
  const recsOf = (state, col) => state.recs.get(col);
  const liveRecs = (state, col, test = () => true) =>
    [...recsOf(state, col).values()].filter(
      (rec) => !rec.deleted && test(rec.data),
    );
  const children = (state, col, parentId) =>
    [...(state.index.get(col).get(parentId) ?? [])]
      .map((id) => live(recsOf(state, col).get(id)))
      .filter(Boolean);

  function context(state, at = now().getTime()) {
    return {
      tz: state.tz,
      now: at,
      newId: newUid,
      categoryName: (id) =>
        (id && live(recsOf(state, 'category').get(id))?.data.name) ||
        UNCATEGORIZED,
      categoryId: (name) =>
        name == null
          ? null
          : (state.catByName.get(String(name).trim().toLowerCase()) ?? null),
      merchant: (id) => live(recsOf(state, 'merchant').get(id))?.data ?? null,
      linkedEntry: (txnId) => children(state, 'entry', txnId)[0]?.data ?? null,
      splits: (txnId) => children(state, 'split', txnId).map((rec) => rec.data),
      txn: (id) => live(recsOf(state, 'txn').get(id)),
      card: (accountId) =>
        children(state, 'card', accountId).sort(
          (a, b) => b.updatedAt - a.updatedAt,
        )[0] ?? null,
      snapshot: (accountId) => {
        let best = null;
        for (const rec of children(state, 'snapshot', accountId))
          if (
            (rec.data.kind ?? 'balance') === 'balance' &&
            (!best || rec.data.at > best.at)
          )
            best = rec.data;
        return best;
      },
    };
  }

  function setRec(state, rec) {
    const col = recsOf(state, rec.col);
    const old = col.get(rec.id);
    const field = links[rec.col];
    if (field) {
      const index = state.index.get(rec.col);
      const before = live(old)?.data[field];
      if (before) index.get(before)?.delete(rec.id);
      const after = live(rec)?.data[field];
      if (after) {
        if (!index.has(after)) index.set(after, new Set());
        index.get(after).add(rec.id);
      }
    }
    col.set(rec.id, rec);
    return old;
  }

  function refreshLookups(state) {
    state.catByName = new Map();
    for (const rec of liveRecs(state, 'category'))
      if (!state.catByName.has(rec.data.name.trim().toLowerCase()))
        state.catByName.set(rec.data.name.trim().toLowerCase(), rec.id);
    const tz = live(recsOf(state, 'device').get('me'))?.data.tz;
    state.tz = validTimeZone(tz) ? tz : DEFAULT_TZ;
  }

  function computeRow(state, collection, id, ctx) {
    const rows = state.rows.get(collection);
    const rec = recsOf(state, colOf[collection]).get(id);
    if (!rec || rec.deleted) {
      // A deleted bank capture still blocks the same SMS from coming back (docs/MONEY.md).
      const keys = rec?.ext?.sourceKeys;
      if (collection === 'txns' && keys?.length)
        rows.set(id, {
          id,
          deleted: true,
          sourceKeys: keys,
          ...(rec.ext.sourceKey ? { sourceKey: rec.ext.sourceKey } : {}),
        });
      else rows.delete(id);
      return;
    }
    try {
      rows.set(id, readRecord(collection, rec, ctx));
    } catch {
      // A record this server version cannot read is kept, just not shown.
      rows.delete(id);
    }
  }

  function computeAll(state) {
    refreshLookups(state);
    const ctx = context(state);
    for (const collection of rowCollections) {
      state.rows.get(collection).clear();
      for (const id of recsOf(state, colOf[collection]).keys())
        computeRow(state, collection, id, ctx);
    }
  }

  /** Which rows a changed record touches. */
  function touch(state, old, rec, dirty) {
    const add = (collection, id) => id && dirty[collection].add(id);
    const data = [old?.data ?? {}, rec.data ?? {}];
    switch (rec.col) {
      case 'txn':
        add('txns', rec.id);
        for (const entry of children(state, 'entry', rec.id))
          add('entries', entry.id);
        break;
      case 'split':
        for (const d of data) add('txns', d.transactionId);
        break;
      case 'entry':
        add('entries', rec.id);
        for (const d of data) add('txns', d.linkedTransactionId);
        break;
      case 'card':
      case 'snapshot':
        for (const d of data) add('accounts', d.accountId);
        break;
      case 'merchant':
        add('merchants', rec.id);
        for (const txn of recsOf(state, 'txn').values())
          if (txn.data.merchantId === rec.id) add('txns', txn.id);
        break;
      case 'category':
      case 'device':
        dirty.all = true;
        break;
      case 'account':
        add('accounts', rec.id);
        break;
      case 'contact':
        add('contacts', rec.id);
        break;
      case 'adjustment':
        add('adjustments', rec.id);
        break;
      case 'settlement':
        add('settlements', rec.id);
        break;
      case 'attachment':
        add('photos', rec.id);
        break;
      default:
        break;
    }
  }

  async function load(userId) {
    const state = newState();
    const all = await records.changedSince(userId, 0);
    for (const rec of all) {
      setRec(state, rec);
      state.seq = Math.max(state.seq, rec.seq);
    }
    state.seq = Math.max(state.seq, await records.seq(userId));
    for (const blob of await records.listBlobs(userId))
      if (blob.orphan) state.orphans.set(blob.id, blob);
    computeAll(state);
    return state;
  }

  async function refresh(userId, state) {
    const changes = await records.changedSince(userId, state.seq);
    const dirty = Object.fromEntries(
      rowCollections.map((name) => [name, new Set()]),
    );
    for (const rec of changes) {
      const old = setRec(state, rec);
      touch(state, old, rec, dirty);
      state.seq = Math.max(state.seq, rec.seq);
    }
    if (dirty.all) return computeAll(state);
    const ctx = context(state);
    for (const collection of rowCollections)
      for (const id of dirty[collection])
        computeRow(state, collection, id, ctx);
  }

  /** The user's cache, up to date with the records' seq. */
  async function fresh(userId) {
    const key = String(userId);
    while (loading.has(key)) await loading.get(key);
    const task = (async () => {
      let state = caches.get(key);
      const seq = await records.seq(userId);
      if (!state || seq < state.seq) state = await load(userId);
      else if (seq > state.seq) await refresh(userId, state);
      caches.delete(key);
      caches.set(key, state);
      while (caches.size > maxUsers) caches.delete(caches.keys().next().value);
      return state;
    })();
    loading.set(key, task);
    try {
      return await task;
    } finally {
      loading.delete(key);
    }
  }

  /** Saves server changes (newer than what is stored, so they always win) and refreshes. */
  async function commit(userId, state, changes) {
    if (!changes.length) return;
    const at = now().getTime();
    const byKey = new Map();
    for (const change of changes) {
      const stored = recsOf(state, change.col).get(change.id);
      byKey.set(`${change.col}\u0000${change.id}`, {
        col: change.col,
        id: change.id,
        updatedAt: Math.max(at, (stored?.updatedAt ?? 0) + 1),
        deleted: Boolean(change.deleted),
        data: change.deleted ? {} : change.data,
        ext: change.ext ?? {},
      });
    }
    await records.apply(userId, [...byKey.values()], { fromPhone: false });
    // Our own writes are the only ones (callers hold the user's lock): read them back.
    while (loading.has(String(userId))) await loading.get(String(userId));
    await refresh(userId, state);
  }

  // ---------- rows ----------
  const copy = (row, exclude = []) => {
    if (!row) return null;
    const result = { ...row };
    for (const field of exclude) delete result[field];
    return result;
  };
  const currentMonth = (state) =>
    localDay(now().getTime(), state.tz).slice(0, 7);
  function budgetRows(state, month) {
    const ctx = context(state);
    const at = typeof month === 'string' ? month : currentMonth(state);
    return liveRecs(state, 'budget', (d) => d.isActive !== false).map((rec) =>
      readRecord('budgets', rec, ctx, at),
    );
  }
  const orphanRow = (blob) => ({
    id: blob.id,
    ownerType: blob.ownerType ?? 'khata_contact',
    ownerId: null,
    mime: blob.mime,
    caption: blob.caption ?? '',
    createdAt: blob.createdAt,
    updatedAt: blob.createdAt,
  });
  function rowsOf(state, collection, filter = {}) {
    if (collection === 'budgets') return budgetRows(state, filter.month);
    const rows = state.rows.get(collection);
    if (!rows) throw new Error(`Unknown money collection ${collection}`);
    const values = [...rows.values()];
    if (collection === 'photos')
      for (const blob of state.orphans.values()) values.push(orphanRow(blob));
    return values;
  }
  function rowOf(state, collection, id) {
    if (collection === 'budgets')
      return budgetRows(state).find((row) => row.id === id) ?? null;
    if (collection === 'photos' && state.orphans.has(id))
      return orphanRow(state.orphans.get(id));
    return state.rows.get(collection)?.get(id) ?? null;
  }
  async function withData(userId, rows) {
    for (const row of rows) {
      const blob = await records.getBlob(userId, row.id);
      row.data = blob ? blob.data.toString('base64') : null;
    }
    return rows;
  }

  // ---------- writes ----------
  const tombstone = (col, id, ext = {}) => ({
    col,
    id,
    deleted: true,
    data: {},
    ext,
  });
  const patchRec = (rec, values, ctx) => ({
    col: rec.col,
    id: rec.id,
    data: {
      ...rec.data,
      ...values,
      ...('updatedAt' in rec.data ? { updatedAt: ctx.now } : {}),
    },
    ext: rec.ext ?? {},
  });

  /** What the phone's foreign keys do when a parent row goes (cascade / set null). */
  function cascade(state, collection, id, ctx, blobs) {
    const out = [];
    const gone = (col, test) => {
      for (const rec of liveRecs(state, col, test)) {
        out.push(tombstone(col, rec.id));
        if (col === 'attachment') blobs.push(rec.id);
      }
    };
    const unset = (col, field) => {
      for (const rec of liveRecs(state, col, (d) => d[field] === id))
        out.push(patchRec(rec, { [field]: null }, ctx));
    };
    if (collection === 'accounts') {
      gone('card', (d) => d.accountId === id);
      gone('snapshot', (d) => d.accountId === id);
    } else if (collection === 'contacts') {
      for (const col of ['entry', 'adjustment', 'settlement'])
        gone(col, (d) => d.contactId === id);
      gone(
        'attachment',
        (d) => d.ownerType === 'khata_contact' && d.ownerId === id,
      );
    } else if (collection === 'txns') {
      gone('split', (d) => d.transactionId === id);
      gone(
        'attachment',
        (d) => d.ownerType === 'transaction' && d.ownerId === id,
      );
      unset('entry', 'linkedTransactionId');
    } else if (collection === 'entries') {
      unset('adjustment', 'entryId');
      unset('settlement', 'entryId');
    } else if (collection === 'merchants') {
      gone('alias', (d) => d.merchantId === id);
      unset('txn', 'merchantId');
    } else if (collection === 'photos') blobs.push(id);
    return out;
  }

  function checkUnique(state, collection, row, before) {
    const clash = (collection, test) => {
      for (const other of state.rows.get(collection).values())
        if (other.id !== row.id && test(other)) throw duplicate();
    };
    if (collection === 'txns' && typeof row.sourceKey === 'string')
      if (!before || before.sourceKey !== row.sourceKey)
        clash('txns', (other) => other.sourceKey === row.sourceKey);
    // Phone contacts may share a name; only a website change is checked.
    if (collection === 'contacts' && (!before || before.name !== row.name)) {
      const key = contactKey(row.name);
      clash('contacts', (other) => other.key === key);
    }
    if (collection === 'merchants' && (!before || before.key !== row.key))
      clash('merchants', (other) => other.key === row.key);
  }

  /** Row changes → record changes (plus the records a change touches). */
  function changesFor(state, collection, id, row, before, ctx) {
    const col = colOf[collection];
    const rec = recsOf(state, col).get(id);
    const { data, ext, extra } = writeRow(
      collection,
      id,
      row,
      before && rec ? { rec, row: before } : null,
      ctx,
    );
    return [{ col, id, data, ext }, ...extra];
  }

  async function removeRows(userId, state, collection, rows) {
    const ctx = context(state);
    const changes = [];
    const blobs = [];
    for (const row of rows) {
      if (collection === 'photos' && state.orphans.has(row.id)) {
        blobs.push(row.id);
        state.orphans.delete(row.id);
        continue;
      }
      changes.push(tombstone(colOf[collection], row.id));
      changes.push(...cascade(state, collection, row.id, ctx, blobs));
    }
    await commit(userId, state, changes);
    for (const id of blobs) await records.removeBlob(userId, id);
  }

  async function updateRows(userId, state, collection, rows, patch) {
    const ctx = context(state);
    const changes = [];
    const blobs = [];
    const results = [];
    for (const before of rows) {
      const next = { ...before, ...clean(patch) };
      if (collection === 'txns' && next.deleted === true) {
        // Soft delete: a tombstone that remembers its capture keys.
        const ext = {};
        if (before.sourceKeys?.length) ext.sourceKeys = before.sourceKeys;
        if (before.sourceKey) ext.sourceKey = before.sourceKey;
        changes.push(tombstone('txn', before.id, ext));
        changes.push(...cascade(state, collection, before.id, ctx, blobs));
        results.push(next);
        continue;
      }
      checkUnique(state, collection, next, before);
      const [main, ...extra] = changesFor(
        state,
        collection,
        before.id,
        next,
        before,
        ctx,
      );
      const rec = recsOf(state, main.col).get(main.id);
      // Nothing really changed: no new version (the phone would only get an echo).
      const same =
        rec &&
        JSON.stringify(rec.data) === JSON.stringify(main.data) &&
        JSON.stringify(rec.ext ?? {}) === JSON.stringify(main.ext);
      if (!same) changes.push(main);
      changes.push(...extra);
      results.push(next);
    }
    await commit(userId, state, changes);
    for (const id of blobs) await records.removeBlob(userId, id);
    return results.map((row) => copy(rowOf(state, collection, row.id) ?? row));
  }

  async function createPhoto(userId, state, row) {
    const bytes = Buffer.from(row.data, 'base64');
    const sha256 = createHash('sha256').update(bytes).digest('hex');
    const createdAt = new Date(now()).toISOString();
    const meta = {
      mime: row.mime,
      bytes: bytes.length,
      sha256,
      orphan: !row.ownerId,
      ownerType: row.ownerType,
      caption: row.caption ?? '',
      createdAt,
    };
    await records.putBlob(userId, row.id, { ...meta, data: bytes });
    if (!row.ownerId) {
      state.orphans.set(row.id, { id: row.id, ...meta });
      return { ...orphanRow({ id: row.id, ...meta }), data: row.data };
    }
    const ctx = context(state);
    const [change] = changesFor(state, 'photos', row.id, row, null, ctx);
    change.data.blob = { bytes: bytes.length, sha256 };
    await commit(userId, state, [change]);
    return { ...copy(rowOf(state, 'photos', row.id)), data: row.data };
  }

  /** A website photo saved before its owner existed gets its attachment record now. */
  async function claimPhoto(userId, state, id, patch) {
    const blob = state.orphans.get(id);
    const row = { ...orphanRow(blob), ...clean(patch) };
    if (!row.ownerId) return row;
    const ctx = context(state);
    const [change] = changesFor(state, 'photos', id, row, null, ctx);
    change.data.blob = { bytes: blob.bytes, sha256: blob.sha256 };
    change.data.createdAt = Date.parse(blob.createdAt) || ctx.now;
    await commit(userId, state, [change]);
    await records.updateBlob(userId, id, {
      orphan: false,
      ownerType: row.ownerType,
    });
    state.orphans.delete(id);
    return copy(rowOf(state, 'photos', id));
  }

  return {
    async list(collection, userId, filter = {}, { exclude } = {}) {
      if (collection === 'audit') return [];
      const state = await fresh(userId);
      const result = [];
      for (const row of rowsOf(state, collection, filter))
        if (matchesFilter(row, filter)) result.push(copy(row, exclude));
      if (collection === 'photos' && !exclude?.includes('data'))
        await withData(userId, result);
      return result;
    },
    async find(collection, userId, id) {
      if (collection === 'audit') return null;
      const state = await fresh(userId);
      const row = copy(rowOf(state, collection, String(id)));
      if (row && collection === 'photos') await withData(userId, [row]);
      return row;
    },
    async findOne(collection, userId, filter) {
      if (collection === 'audit') return null;
      const state = await fresh(userId);
      for (const row of rowsOf(state, collection, filter))
        if (matchesFilter(row, filter)) {
          const result = copy(row);
          if (collection === 'photos') await withData(userId, [result]);
          return result;
        }
      return null;
    },
    async count(collection, userId, filter = {}) {
      if (collection === 'audit') return 0;
      const state = await fresh(userId);
      let total = 0;
      for (const row of rowsOf(state, collection, filter))
        if (matchesFilter(row, filter)) total += 1;
      return total;
    },
    async create(collection, userId, values) {
      // The phone keeps its own audit log; website actions are not mirrored into it.
      if (collection === 'audit')
        return { ...values, id: newUid(), createdAt: iso(now().getTime()) };
      const state = await fresh(userId);
      const id = newUid();
      const row = { ...clean(values), id };
      if (collection === 'photos') return createPhoto(userId, state, row);
      const ctx = context(state);
      if (collection === 'budgets') {
        const categoryId =
          row.category === '*' ? null : ctx.categoryId(row.category);
        const same = liveRecs(
          state,
          'budget',
          (d) => (d.categoryId ?? null) === categoryId,
        );
        if (same.some((rec) => rec.data.isActive !== false)) throw duplicate();
        // The phone allows one budget per category: bring a paused one back.
        if (same.length) {
          const rec = same[0];
          const change = patchRec(
            rec,
            { isActive: true, monthlyLimitPaise: row.limitMinor },
            ctx,
          );
          await commit(userId, state, [change]);
          return readRecord(
            'budgets',
            recsOf(state, 'budget').get(rec.id),
            context(state),
            row.month,
          );
        }
      }
      checkUnique(state, collection, row, null);
      await commit(
        userId,
        state,
        changesFor(state, collection, id, row, null, ctx),
      );
      if (collection === 'budgets')
        return readRecord(
          'budgets',
          recsOf(state, 'budget').get(id),
          context(state),
          row.month,
        );
      return copy(rowOf(state, collection, id));
    },
    async update(collection, userId, id, patch) {
      if (collection === 'audit') return null;
      const state = await fresh(userId);
      if (collection === 'photos' && state.orphans.has(String(id)))
        return claimPhoto(userId, state, String(id), patch);
      const before = rowOf(state, collection, String(id));
      if (!before || before.deleted) return null;
      const [row] = await updateRows(
        userId,
        state,
        collection,
        [before],
        patch,
      );
      return row;
    },
    async updateMany(collection, userId, filter, patch) {
      const state = await fresh(userId);
      const rows = rowsOf(state, collection, filter).filter(
        (row) => !row.deleted && matchesFilter(row, filter),
      );
      if (rows.length) await updateRows(userId, state, collection, rows, patch);
      return rows.length;
    },
    async remove(collection, userId, id) {
      if (collection === 'audit') return false;
      const state = await fresh(userId);
      const row = rowOf(state, collection, String(id));
      if (!row || row.deleted) return false;
      await removeRows(userId, state, collection, [row]);
      return true;
    },
    async removeMany(collection, userId, filter) {
      if (collection === 'audit') return 0;
      const state = await fresh(userId);
      const rows = rowsOf(state, collection, filter).filter(
        (row) => !row.deleted && matchesFilter(row, filter),
      );
      if (rows.length) await removeRows(userId, state, collection, rows);
      return rows.length;
    },

    /** The user's categories, sorted like the phone (sortOrder, then name). */
    async categories(userId) {
      const state = await fresh(userId);
      return liveRecs(state, 'category')
        .sort(
          (a, b) =>
            (a.data.sortOrder ?? 0) - (b.data.sortOrder ?? 0) ||
            a.data.name.localeCompare(b.data.name),
        )
        .map((rec) => ({
          id: rec.id,
          name: rec.data.name,
          kind: rec.data.kind === 'income' ? 'income' : 'expense',
          iconCode: rec.data.iconCode ?? null,
          colorValue: rec.data.colorValue ?? null,
          color:
            typeof rec.data.colorValue === 'number'
              ? `#${(rec.data.colorValue & 0xffffff).toString(16).padStart(6, '0')}`
              : null,
          isSystem: Boolean(rec.data.isSystem),
          sortOrder: rec.data.sortOrder ?? 0,
        }));
    },
    /** Drops the cached copy (after "stop syncing" or a link). */
    forget(userId) {
      caches.delete(String(userId));
    },
    /** For tests: the cached records of a user. */
    async _state(userId) {
      return fresh(userId);
    },
  };
}
