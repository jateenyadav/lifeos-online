/**
 * /api/connect: the "Connect your AI" part of Settings (docs/CONNECT_AI.md). It needs the normal
 * sign-in, like every other website route. A new key is sent back once and never again.
 */
import { Router } from 'express';
import { z } from 'zod';
import { ApiError } from '../auth.js';
import { accessLevels } from './keys.js';

const newKeySchema = z
  .object({
    name: z
      .string()
      .trim()
      .min(1, 'Give the connection a name.')
      .max(60, 'Keep the name within 60 characters.'),
    access: z.enum(accessLevels, { error: 'Choose what the AI may do.' }),
    timeZone: z.string().max(64).optional(),
  })
  .strict();
const idSchema = z.string().regex(/^[a-f\d]{24}$/i, 'Invalid key ID.');

const changeOut = (row) => ({
  id: row.id,
  at: row.createdAt,
  app: row.keyName,
  summary: row.summary,
  takenBack:
    row.entryIds?.length > 0 && row.undoneIds.length === row.entryIds.length,
});

const requestIdSchema = z
  .string()
  .regex(/^[A-Za-z0-9_-]{43}$/, 'This connect link is not complete.');
const decisionSchema = z.discriminatedUnion('allow', [
  z
    .object({
      allow: z.literal(true),
      access: z.enum(accessLevels, { error: 'Choose what the AI may do.' }),
      timeZone: z.string().max(64).optional(),
    })
    .strict(),
  z.object({ allow: z.literal(false) }).strict(),
]);

export function createConnectRouter({
  keys,
  oauth,
  changes,
  address,
  currentUser,
}) {
  const router = Router();
  router.use(async (request, _response, next) => {
    request.connectUser = (await currentUser(request)).user;
    if (!keys)
      throw new ApiError(
        503,
        'AI connections are not available yet. Please restart the updated server.',
      );
    next();
  });
  router.get('/', async (request, response) => {
    const userId = request.connectUser.id;
    const [items, recent] = await Promise.all([
      keys.list(userId),
      changes.recentChanges(userId, 20),
    ]);
    response.json({ address, keys: items, changes: recent.map(changeOut) });
  });
  router.post('/keys', async (request, response) => {
    const values = newKeySchema.parse(request.body);
    response
      .status(201)
      .json(await keys.create(request.connectUser.id, values));
  });
  router.delete('/keys/:id', async (request, response) => {
    const id = idSchema.parse(request.params.id);
    await keys.remove(request.connectUser.id, id);
    await oauth?.forgetKey(id);
    response.status(204).end();
  });
  // An AI app sent the person here to allow it (oauth.js).
  router.get('/requests/:id', async (request, response) => {
    response.json(
      await oauth.describe(requestIdSchema.parse(request.params.id)),
    );
  });
  router.post('/requests/:id', async (request, response) => {
    response.json({
      redirectTo: await oauth.decide(
        request.connectUser.id,
        requestIdSchema.parse(request.params.id),
        decisionSchema.parse(request.body),
      ),
    });
  });
  return router;
}
