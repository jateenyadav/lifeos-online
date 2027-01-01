/**
 * Mongo storage for AI apps (docs/CONNECT_AI.md): the keys, and a short list of what AI apps
 * saved. Both leave with the account (account-deletion.js) and clean themselves up over time.
 */
import mongoose from 'mongoose';
import { OAuthGrant } from './oauth-models.js';

const owner = {
  type: mongoose.Schema.Types.ObjectId,
  ref: 'User',
  required: true,
};

const keySchema = new mongoose.Schema(
  {
    userId: owner,
    // SHA-256 of the key. The key itself is shown once and never stored.
    keyHash: { type: String, required: true, unique: true },
    hint: String,
    name: { type: String, required: true },
    access: { type: String, enum: ['read', 'add', 'edit'], required: true },
    timeZone: String,
    lastUsedAt: { type: Date, default: null },
    expiresAt: { type: Date, required: true, expires: 0 },
  },
  { timestamps: true, versionKey: false },
);
keySchema.index({ userId: 1, createdAt: -1 });

export const CHANGE_DAYS = 30;
const changeSchema = new mongoose.Schema(
  {
    userId: owner,
    keyId: String,
    keyName: String,
    tool: String,
    kind: { type: String, enum: ['add', 'change', 'undo'] },
    summary: String,
    // Where the new entries live and their ids, so a wrong one can be taken back.
    place: String,
    entryIds: [String],
    undo: mongoose.Schema.Types.Mixed,
    undoneIds: { type: [String], default: [] },
    // Same tool + same values: a repeated call within minutes is not saved twice.
    fingerprint: String,
    createdAt: {
      type: Date,
      default: () => new Date(),
      expires: CHANGE_DAYS * 86400,
    },
  },
  { versionKey: false },
);
changeSchema.index({ userId: 1, createdAt: -1 });

export const connectModels = {
  grants: OAuthGrant,
  keys: mongoose.model('AiKey', keySchema),
  changes: mongoose.model('AiChange', changeSchema),
};

const out = (row) => {
  if (!row) return null;
  const { _id, userId, ...rest } = row;
  return { ...rest, id: String(_id), userId: String(userId) };
};

export const mongoConnect = {
  async createKey(values) {
    return out((await connectModels.keys.create(values)).toObject());
  },
  async listKeys(userId, now) {
    return (
      await connectModels.keys
        .find({ userId, expiresAt: { $gt: now } })
        .sort({ createdAt: -1, _id: -1 })
        .lean()
    ).map(out);
  },
  async findKey(keyHash, now) {
    return out(
      await connectModels.keys
        .findOne({ keyHash, expiresAt: { $gt: now } })
        .lean(),
    );
  },
  async findKeyById(id, now) {
    return out(
      await connectModels.keys
        .findOne({ _id: id, expiresAt: { $gt: now } })
        .lean(),
    );
  },
  async touchKey(id, values) {
    await connectModels.keys.updateOne({ _id: id }, { $set: values });
  },
  async removeKey(userId, id) {
    return (
      (await connectModels.keys.deleteOne({ _id: id, userId })).deletedCount > 0
    );
  },
  async addChange(values) {
    return out((await connectModels.changes.create(values)).toObject());
  },
  async recentChanges(userId, limit) {
    return (
      await connectModels.changes
        .find({ userId })
        .sort({ createdAt: -1, _id: -1 })
        .limit(limit)
        .lean()
    ).map(out);
  },
  /** The newest since `since` that matches: the add of an entry, or any save by fingerprint. */
  async findSave(userId, { entryId, fingerprint, since }) {
    return out(
      await connectModels.changes
        .findOne({
          userId,
          createdAt: { $gte: since },
          ...(entryId
            ? { kind: 'add', entryIds: entryId, undoneIds: { $ne: entryId } }
            : {}),
          ...(fingerprint ? { fingerprint } : {}),
        })
        .sort({ createdAt: -1, _id: -1 })
        .lean(),
    );
  },
  async setStamp(userId, id, entryId, stamp) {
    await connectModels.changes.updateOne(
      { _id: id, userId },
      { $set: { [`undo.stamps.${entryId}`]: stamp } },
    );
  },
  async markUndone(userId, id, entryId) {
    await connectModels.changes.updateOne(
      { _id: id, userId },
      { $addToSet: { undoneIds: entryId } },
    );
  },
};
