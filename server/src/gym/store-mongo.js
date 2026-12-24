/**
 * Mongo store for Gym sync (docs/GYM.md §4). Same contract as memory-store.js:
 * last write wins on `updatedAt` (on a tie the stored record is kept) and every saved change
 * gets the next per-user `seq` from `gymcounters`.
 */
import mongoose from 'mongoose';
import { checkRecordLimit } from './schemas.js';

const { Schema } = mongoose;

const recordSchema = new Schema(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true },
    col: { type: String, required: true },
    id: { type: String, required: true },
    updatedAt: { type: Number, required: true },
    deleted: { type: Boolean, default: false },
    data: { type: Schema.Types.Mixed, default: {} },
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
    userId: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      unique: true,
    },
    seq: { type: Number, default: 0 },
  },
  { versionKey: false, timestamps: false },
);

export const gymModels = {
  records: mongoose.model('GymRecord', recordSchema, 'gymrecords'),
  counters: mongoose.model('GymCounter', counterSchema, 'gymcounters'),
};

const out = ({ col, id, updatedAt, deleted, data }) => ({
  col,
  id,
  updatedAt,
  deleted,
  data: data ?? {},
});
const keyOf = (col, id) => `${col}\u0000${id}`;

/** A bulk write where some upserts lost a race is fine: those records were newer already. */
function ignoreDuplicates(error) {
  const writeErrors = [].concat(error?.writeErrors ?? []);
  if (writeErrors.length && writeErrors.every((item) => item.code === 11000))
    return;
  if (!writeErrors.length && error?.code === 11000) return;
  throw error;
}

export const mongoGym = {
  async apply(userId, changes) {
    const { records, counters } = gymModels;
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
    // Last write wins inside the batch too: keep only changes newer than what is known.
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
    // Two first-ever syncs at once can race on the upsert; the second try finds the counter.
    const counter = await bump().catch((error) => {
      if (error?.code === 11000) return bump();
      throw error;
    });
    const first = counter.seq - winners.length + 1;
    // A later change for the same record in this batch replaces an earlier one, so write only
    // the last winner per record (it has the highest seq).
    const last = new Map();
    winners.forEach((change, offset) =>
      last.set(keyOf(change.col, change.id), { change, seq: first + offset }),
    );
    try {
      await records.bulkWrite(
        [...last.values()].map(({ change, seq }) => ({
          updateOne: {
            // The updatedAt guard keeps a newer record written by a parallel request.
            filter: {
              userId,
              col: change.col,
              id: change.id,
              updatedAt: { $lt: change.updatedAt },
            },
            update: {
              $set: {
                updatedAt: change.updatedAt,
                deleted: change.deleted,
                data: change.data,
                seq,
              },
            },
            upsert: true,
          },
        })),
        { ordered: false },
      );
    } catch (error) {
      ignoreDuplicates(error);
    }
    return { saved: winners.length, kept: changes.length - winners.length };
  },
  /** Live records of one kind; `from`/`to` filter on `data.date`. */
  async list(userId, col, { from, to } = {}) {
    const date = {
      ...(from ? { $gte: from } : {}),
      ...(to ? { $lte: to } : {}),
    };
    return gymModels.records
      .find(
        {
          userId,
          col,
          deleted: { $ne: true },
          ...(from || to ? { 'data.date': date } : {}),
        },
        { _id: 0, id: 1, updatedAt: 1, data: 1 },
      )
      .lean();
  },
  async since(userId, cursor, limit) {
    const rows = await gymModels.records
      .find({ userId, seq: { $gt: cursor } })
      .sort({ seq: 1 })
      .limit(limit + 1)
      .lean();
    const page = rows.slice(0, limit);
    return {
      changes: page.map(out),
      cursor: page.at(-1)?.seq ?? cursor,
      more: rows.length > limit,
    };
  },
  async deleteUser(userId) {
    await gymModels.records.deleteMany({ userId });
    await gymModels.counters.deleteMany({ userId });
  },
  /** Removes tombstones whose updatedAt is before `before` (ms). */
  async purgeTombstones(before) {
    return (
      await gymModels.records.deleteMany({
        deleted: true,
        updatedAt: { $lt: before },
      })
    ).deletedCount;
  },
};
