import mongoose from 'mongoose';
import { ApiError } from './auth.js';
import { User, Session } from './models.js';
import { workspaceModels } from './workspace-models.js';
import { AiKnowledge, AiUsage } from './ai-models.js';
import { MoneyArchive, moneyModels } from './money/store-mongo.js';
import { moneyRecordModels } from './money/records-mongo.js';
import { gymModels } from './gym/store-mongo.js';
import { connectModels } from './mcp/models.js';

export function createAccountDeletion({
  users = User,
  sessions = Session,
  workspaces = workspaceModels,
  money = moneyModels,
  moneyRecords = moneyRecordModels,
  moneyArchive = MoneyArchive,
  gym = gymModels,
  connect = connectModels,
  aiKnowledge = AiKnowledge,
  aiUsage = AiUsage,
  transaction = (action) => mongoose.connection.transaction(action),
} = {}) {
  return (userId) =>
    transaction(async (session) => {
      for (const model of [
        ...Object.values(workspaces),
        ...Object.values(money),
        ...Object.values(moneyRecords),
        moneyArchive,
        ...Object.values(gym),
        ...Object.values(connect),
      ]) {
        await model.deleteMany({ userId }, { session });
      }
      await aiKnowledge.deleteMany({ userId }, { session });
      await aiUsage.deleteMany({ userId: String(userId) }, { session });
      await sessions.deleteMany({ userId }, { session });
      const result = await users.deleteOne({ _id: userId }, { session });
      if (result.deletedCount !== 1)
        throw new ApiError(401, 'Your account is no longer available.');
    });
}
