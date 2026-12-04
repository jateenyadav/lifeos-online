/**
 * Mongo store for Money sync records and photo blobs (docs/MONEY_SYNC.md §4). Same contract as
 * records-memory.js: last write wins on `updatedAt` (a tie keeps the stored record), every saved
 * change gets the next per-user `seq` from `moneycounters`, a phone change keeps the stored `ext`.
 */
import mongoose from 'mongoose';
import { checkRecordLimit } from './sync-schemas.js';

const { Schema } = mongoose;
const owner = { type: Schema.Types.ObjectId, ref: 'User', required: true };

const recordSchema = new Schema(
  {
    userId: owner,
    col: { type: String, required: true },
    id: { type: String, required: true },
    updatedAt: { type: Number, required: true },
    deleted: { type: Boolean, default: false },
    data: { type: Schema.Types.Mixed, default: {} },
    ext: { type: Schema.Types.Mixed, default: {} },
    seq: { type: Number, required: true },
  },
  { id: false, minimize: false, versionKey: false, timestamps: false },
);
recordSchema.index({ userId: 1, col: 1, id: 1 }, { unique: true });
recordSchema.index({ userId: 1, seq: 1 });
recordSchema.index(
  { deleted: 1, updatedAt: 1 },
  { partialFilterExpression: { deleted: true } },
);

const counterSchema = new Schema(
  {
    userId: { ...owner, unique: true },
    seq: { type: Number, default: 0 },
    lastPhoneSyncAt: { type: Date, default: null },
  },
  { versionKey: false, timestamps: false },
);

const blobSchema = new Schema(
  {
    userId: owner,
    id: { type: String, required: true },
    mime: { type: String, required: true },
    bytes: { type: Number, required: true },
    sha256: { type: String, default: null },
    data: { type: Buffer, required: true },
    // A website upload not attached to anything yet (no attachment record).
    orphan: { type: Boolean, default: false },
    ownerType: { type: String, default: null },
    caption: { type: String, default: '' },
    createdAt: { type: Date, default: () => new Date() },
  },
  { id: false, versionKey: false, timestamps: false },
);
blobSchema.index({ userId: 1, id: 1 }, { unique: true });

export const moneyRecordModels = {
  records: mongoose.model('MoneyRecord', recordSchema, 'moneyrecords'),
  counters: mongoose.model('MoneyCounter', counterSchema, 'moneycounters'),
  blobs: mongoose.model('MoneyBlob', blobSchema, 'moneyblobs'),
};

const envelope = ({ col, id, updatedAt, deleted, data }) => ({
  col,
  id,
  updatedAt,
  deleted,
  data: data ?? {},
});
const keyOf = (col, id) => `${col}\u0000${id}`;
const blobOut = (row) => {
  if (!row) return null;
  const values = { ...row };
  delete values._id;
  delete values.userId;
  // .lean() gives a bson Binary; value() is exactly the stored bytes.
  if (values.data)
    values.data = Buffer.from(
      typeof values.data.value === 'function'
        ? values.data.value()
        : values.data,
    );
  if (values.createdAt)
    values.createdAt = new Date(values.createdAt).toISOString();
  return values;
};

/** A bulk write where some upserts lost a race is fine: those records were newer already. */
function ignoreDuplicates(error) {
  const writeErrors = [].concat(error?.writeErrors ?? []);
  if (writeErrors.length && writeErrors.every((item) => item.code === 11000))
    return;
  if (!writeErrors.length && error?.code === 11000) return;
  throw error;
}

export const mongoMoneyRecords = {
  async apply(userId, changes, { fromPhone = false } = {}) {
    const { records, counters } = moneyRecordModels;
    if (!changes.length) return { saved: 0, kept: 0 };
    const idsByCol = new Map();
    for (const change of changes) {
      const ids = idsByCol.get(change.col) ?? new Set();
      ids.add(change.id);
      idsByCol.set(change.col, ids);
    }
    const stored = new Map(
      (
        await records
          .find(
            {
              userId,
              $or: [...idsByCol].map(([col, ids]) => ({
                col,
                id: { $in: [...ids] },
              })),
            },
            { _id: 0, col: 1, id: 1, updatedAt: 1 },
          )
          .lean()
      ).map((row) => [keyOf(row.col, row.id), row.updatedAt]),
    );
    await checkRecordLimit(
      changes,
      (change) => !stored.has(keyOf(change.col, change.id)),
      (col) => records.countDocuments({ userId, col }),
    );
    const winners = [];
    for (const change of changes) {
      const key = keyOf(change.col, change.id);
      if (stored.has(key) && stored.get(key) >= change.updatedAt) continue;
      stored.set(key, change.updatedAt);
      winners.push(change);
    }
    if (!winners.length) return { saved: 0, kept: changes.length };
    const bump = () =>
      counters
        .findOneAndUpdate(
          { userId },
          { $inc: { seq: winners.length } },
          { upsert: true, returnDocument: 'after' },
        )
        .lean();
    const counter = await bump().catch((error) => {
      if (error?.code === 11000) return bump();
      throw error;
    });
    const first = counter.seq - winners.length + 1;
    const last = new Map();
    winners.forEach((change, offset) =>
      last.set(keyOf(change.col, change.id), { change, seq: first + offset }),
    );
    try {
      await records.bulkWrite(
        [...last.values()].map(({ change, seq }) => {
          const set = {
            updatedAt: change.updatedAt,
            deleted: Boolean(change.deleted),
            data: change.deleted ? {} : change.data,
            seq,
          };
          // The phone never sees or sends `ext`: keep the stored one (new records start empty).
          if (!fromPhone) set.ext = change.ext ?? {};
          return {
            updateOne: {
              filter: {
                userId,
                col: change.col,
                id: change.id,
                updatedAt: { $lt: change.updatedAt },
              },
              update: {
                $set: set,
                ...(fromPhone ? { $setOnInsert: { ext: {} } } : {}),
              },
              upsert: true,
            },
          };
        }),
        { ordered: false },
      );
    } catch (error) {
      ignoreDuplicates(error);
    }
    return { saved: winners.length, kept: changes.length - winners.length };
  },
  async since(userId, cursor, limit) {
    const rows = await moneyRecordModels.records
      .find({ userId, seq: { $gt: cursor } }, { ext: 0 })
      .sort({ seq: 1 })
      .limit(limit + 1)
      .lean();
    const page = rows.slice(0, limit);
    return {
      changes: page.map(envelope),
      cursor: page.at(-1)?.seq ?? cursor,
      more: rows.length > limit,
    };
  },
  async changedSince(userId, cursor) {
    const rows = await moneyRecordModels.records
      .find({ userId, seq: { $gt: cursor } }, { _id: 0, userId: 0 })
      .sort({ seq: 1 })
      .lean();
    return rows.map((row) => ({
      ...row,
      data: row.data ?? {},
      ext: row.ext ?? {},
    }));
  },
  async seq(userId) {
    return (
      (await moneyRecordModels.counters.findOne({ userId }, { seq: 1 }).lean())
        ?.seq ?? 0
    );
  },
  async status(userId) {
    const row = await moneyRecordModels.counters.findOne({ userId }).lean();
    return {
      seq: row?.seq ?? 0,
      lastPhoneSyncAt: row?.lastPhoneSyncAt
        ? new Date(row.lastPhoneSyncAt).toISOString()
        : null,
    };
  },
  async markPhoneSync(userId, at = new Date()) {
    await moneyRecordModels.counters.updateOne(
      { userId },
      { $set: { lastPhoneSyncAt: new Date(at) } },
      { upsert: true },
    );
  },
  async removeAll(userId) {
    await moneyRecordModels.records.deleteMany({ userId });
    await moneyRecordModels.blobs.deleteMany({ userId });
    await moneyRecordModels.counters.updateOne(
      { userId },
      { $set: { lastPhoneSyncAt: null } },
    );
  },
  async deleteUser(userId) {
    for (const model of Object.values(moneyRecordModels))
      await model.deleteMany({ userId });
  },
  /** Removes tombstones whose updatedAt is before `before` (ms). */
  async purgeTombstones(before) {
    return (
      await moneyRecordModels.records.deleteMany({
        deleted: true,
        updatedAt: { $lt: before },
      })
    ).deletedCount;
  },

  // ---------- blobs (photo bytes) ----------
  async putBlob(userId, id, values) {
    await moneyRecordModels.blobs.updateOne(
      { userId, id },
      { $set: { ...values, data: Buffer.from(values.data) } },
      { upsert: true },
    );
  },
  async updateBlob(userId, id, patch) {
    await moneyRecordModels.blobs.updateOne({ userId, id }, { $set: patch });
  },
  async getBlob(userId, id) {
    return blobOut(
      await moneyRecordModels.blobs.findOne({ userId, id }).lean(),
    );
  },
  async listBlobs(userId) {
    return (
      await moneyRecordModels.blobs.find({ userId }, { data: 0 }).lean()
    ).map(blobOut);
  },
  async removeBlob(userId, id) {
    return (
      (await moneyRecordModels.blobs.deleteOne({ userId, id })).deletedCount > 0
    );
  },
};
