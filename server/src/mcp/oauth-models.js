/**
 * Mongo storage for "sign in with LifeOS" by AI apps (oauth.js). Only fingerprints (SHA-256) of
 * codes and tokens are kept, and everything removes itself when its time is over.
 */
import mongoose from 'mongoose';

/** An app that introduced itself. It can do nothing until a person allows it. */
const clientSchema = new mongoose.Schema(
  {
    clientId: { type: String, required: true, unique: true },
    name: String,
    redirectUris: [String],
    authMethod: String,
    secretHash: String,
    expiresAt: { type: Date, required: true, expires: 0 },
  },
  { timestamps: true, versionKey: false },
);
// Not part of connectModels: clients belong to no user, so account deletion skips them.
export const OAuthClient = mongoose.model('AiClient', clientSchema);

const grantSchema = new mongoose.Schema(
  {
    /** request → code → access + refresh */
    type: {
      type: String,
      enum: ['request', 'code', 'access', 'refresh'],
      required: true,
    },
    hash: { type: String, required: true, unique: true },
    clientId: { type: String, required: true },
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    keyId: String,
    data: mongoose.Schema.Types.Mixed,
    /** When it was used up (code) or replaced (refresh). */
    usedAt: Date,
    /** For a renewed pair: the refresh token it replaces. */
    replaces: String,
    expiresAt: { type: Date, required: true, expires: 0 },
  },
  { versionKey: false },
);
grantSchema.index({ userId: 1 });
grantSchema.index({ keyId: 1 });
export const OAuthGrant = mongoose.model('AiGrant', grantSchema);

const clientOut = (row) => {
  if (!row) return null;
  const rest = { ...row };
  delete rest._id;
  return rest;
};
const grantOut = (row) => {
  if (!row) return null;
  const rest = { ...row, userId: row.userId && String(row.userId) };
  delete rest._id;
  return rest;
};

export const mongoOAuth = {
  async createClient(values) {
    await OAuthClient.create(values);
  },
  async findClient(clientId, now) {
    return clientOut(
      await OAuthClient.findOne({ clientId, expiresAt: { $gt: now } }).lean(),
    );
  },
  async keepClient(clientId, expiresAt) {
    await OAuthClient.updateOne({ clientId }, { $set: { expiresAt } });
  },
  async addGrant(values) {
    await OAuthGrant.create(values);
  },
  async findGrant(type, hash, now) {
    return grantOut(
      await OAuthGrant.findOne({ type, hash, expiresAt: { $gt: now } }).lean(),
    );
  },
  /** Marks it used and returns it, or null when somebody was faster. */
  async useGrant(type, hash, now) {
    return grantOut(
      await OAuthGrant.findOneAndUpdate(
        { type, hash, expiresAt: { $gt: now }, usedAt: null },
        { $set: { usedAt: now } },
        { returnDocument: 'before' },
      ).lean(),
    );
  },
  async setGrant(hash, values) {
    await OAuthGrant.updateOne({ hash }, { $set: values });
  },
  async removeGrant(hash) {
    await OAuthGrant.deleteOne({ hash });
  },
  async removeKeyGrants(keyId) {
    await OAuthGrant.deleteMany({ keyId });
  },
};
