/**
 * /api/gym: Gym sync (docs/GYM.md §4). One route, POST /sync: validate every change first
 * (one bad change → 400 `{ error, index }`, nothing saved), save by last-write-wins, then reply
 * with this user's records after the cursor, ordered by seq.
 */
import express, { Router } from 'express';
import { rateLimit } from 'express-rate-limit';
import { ApiError } from '../auth.js';
import {
  changeError,
  gymLimits,
  parseChange,
  syncBodySchema,
} from './schemas.js';

export function createGymRouter({ store, currentUser }) {
  const router = Router();
  // One sync at a time per user, so seq numbers are written in the order they are handed out
  // and a reader never skips a record (single server process).
  const queues = new Map();
  const serial = (userId, task) => {
    const previous = queues.get(userId) ?? Promise.resolve();
    const run = previous.then(task);
    const tail = run.catch(() => {});
    queues.set(userId, tail);
    void tail.then(() => {
      if (queues.get(userId) === tail) queues.delete(userId);
    });
    return run;
  };

  router.use(async (request, _response, next) => {
    request.gymUser = (await currentUser(request)).user;
    if (!store)
      throw new ApiError(
        503,
        'Gym is not available yet. Please restart the updated server.',
      );
    next();
  });
  router.post(
    '/sync',
    rateLimit({
      windowMs: 60000,
      limit: 60,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      keyGenerator: (request) => `gym:${request.gymUser.id}`,
      message: {
        message: 'Too many syncs at once. Wait a minute and try again.',
      },
    }),
    // Up to 500 changes: the one big body here, read after the session check above.
    express.json({ limit: '2mb' }),
    async (request, response) => {
      const body = syncBodySchema.parse(request.body ?? {});
      const fromPhone = request.get('x-lifeos-client') === 'mobile';
      const changes = body.changes.map((raw, index) => {
        const change = parseChange(raw, index);
        if (change.col === 'health' && !fromPhone)
          throw changeError(
            index,
            'Health data can only be sent from the phone app.',
          );
        return change;
      });
      const userId = request.gymUser.id;
      const result = await serial(String(userId), async () => {
        if (changes.length) await store.apply(userId, changes);
        return store.since(userId, body.cursor, gymLimits.pageSize);
      });
      response.json(result);
    },
  );
  return router;
}
