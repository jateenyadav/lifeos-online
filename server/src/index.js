import mongoose from 'mongoose';
import { readConfig } from './config.js';
import { User, Session, mongoUsers, mongoSessions } from './models.js';
import { createGoogleVerifier } from './auth.js';
import { createApp } from './app.js';
import { workspaceModels, mongoWorkspaces } from './workspace-models.js';
import {
  AiKnowledge,
  AiUsage,
  mongoAiKnowledge,
  mongoAiUsage,
} from './ai-models.js';
import { createCloudAi } from './ai-cloud.js';
import { createAccountDeletion } from './account-deletion.js';
import { MoneyArchive, moneyModels, mongoMoney } from './money/store-mongo.js';
import { gymModels, mongoGym } from './gym/store-mongo.js';
import { connectModels, mongoConnect } from './mcp/models.js';
import { mongoOAuth, OAuthClient } from './mcp/oauth-models.js';
import { gymLimits } from './gym/schemas.js';
import { moneyRecordModels, mongoMoneyRecords } from './money/records-mongo.js';
import { moneySyncLimits } from './money/sync-schemas.js';

const config = readConfig();
await mongoose.connect(config.mongoUri, { serverSelectionTimeoutMS: 10000 });
await Promise.all(
  [
    User,
    Session,
    AiKnowledge,
    AiUsage,
    ...Object.values(workspaceModels),
    ...Object.values(moneyModels),
    ...Object.values(moneyRecordModels),
    MoneyArchive,
    OAuthClient,
    ...Object.values(gymModels),
    ...Object.values(connectModels),
  ].map((model) => model.createIndexes()),
);
const deleteAccountData = createAccountDeletion();
const app = createApp({
  config,
  users: mongoUsers,
  sessions: mongoSessions,
  workspaces: mongoWorkspaces,
  money: mongoMoney,
  moneyRecords: mongoMoneyRecords,
  gym: mongoGym,
  aiKnowledge: mongoAiKnowledge,
  cloudAi: createCloudAi({ ...config.cloudAi, usage: mongoAiUsage }),
  connect: mongoConnect,
  oauthStore: mongoOAuth,
  deleteAccountData,
  verifyGoogle: createGoogleVerifier(config.googleClientIds),
  isDatabaseReady: async () => {
    if (mongoose.connection.readyState !== 1) return false;
    await mongoose.connection.db.command({ ping: 1 }, { timeoutMS: 5000 });
    return true;
  },
});
const server = app.listen(config.port, '0.0.0.0', () => {
  console.log(`LifeOS API ready on port ${config.port}. MongoDB connected.`);
  console.log(
    Object.values(config.cloudAi.env).some(Boolean)
      ? 'LifeOS AI (free cloud models) is on.'
      : 'LifeOS AI is off: add GROQ_API_KEY or GEMINI_API_KEY to turn it on.',
  );
  if (!config.googleClientIds.length)
    console.log(
      'Password login is available. Add GOOGLE_CLIENT_IDS to enable Google sign-in.',
    );
});
// Demo accounts live for 24 hours; sweep expired ones on start and every hour.
async function sweepDemoAccounts() {
  try {
    const ids = await mongoUsers.expiredDemoIds();
    for (const id of ids) await deleteAccountData(id).catch(() => {});
    if (ids.length)
      console.log(`Removed ${ids.length} expired demo account(s).`);
  } catch (error) {
    console.error(`Demo sweep failed: ${error.message}`);
  }
}
// Gym tombstones older than 90 days are no longer needed by any device.
async function purgeGymTombstones() {
  try {
    await mongoGym.purgeTombstones(
      Date.now() - gymLimits.tombstoneDays * 86400000,
    );
  } catch (error) {
    console.error(`Gym tombstone purge failed: ${error.message}`);
  }
}
// Money sync tombstones too (docs/MONEY_SYNC.md §4).
async function purgeMoneyTombstones() {
  try {
    await mongoMoneyRecords.purgeTombstones(
      Date.now() - moneySyncLimits.tombstoneDays * 86400000,
    );
  } catch (error) {
    console.error(`Money tombstone purge failed: ${error.message}`);
  }
}
void sweepDemoAccounts();
void purgeGymTombstones();
void purgeMoneyTombstones();
setInterval(sweepDemoAccounts, 3600000).unref();
setInterval(purgeGymTombstones, 24 * 3600000).unref();
setInterval(purgeMoneyTombstones, 24 * 3600000).unref();
server.on('error', (error) => {
  console.error(`API could not start: ${error.code}`);
  void mongoose.disconnect().finally(() => process.exit(1));
});
for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => {
    server.close(() => {
      void mongoose.disconnect().finally(() => process.exit(0));
    });
    setTimeout(() => process.exit(1), 10000).unref();
  });
}
