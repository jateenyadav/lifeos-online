/**
 * Money sync routes (docs/MONEY_SYNC.md §4), mounted inside /api/money after the session check:
 *   POST   /sync              phone ⇄ server records (Gym rules: LWW, seq paging, tombstones)
 *   GET    /sync/status       { linked, lastPhoneSyncAt, seq }
 *   POST   /link              phone: switch to records and delete the old website-only money data
 *   DELETE /link              "Stop syncing": delete the server's records + photos, back to empty
 *   PUT    /sync/blobs/:id    phone: the photo bytes of an attachment record
 * Record data is never logged.
 */
import express from 'express';
import { createHash } from 'node:crypto';
import { rateLimit } from 'express-rate-limit';
import { ApiError } from '../auth.js';
import {
  moneySyncLimits,
  parseChange,
  syncBodySchema,
  uidPattern,
} from './sync-schemas.js';

export const PHOTO_LIMIT = 500;
const BLOB_MAX_BYTES = 1.5 * 1024 * 1024;
const imageTypes = ['image/jpeg', 'image/png', 'image/webp'];
const signatures = {
  'image/jpeg': (bytes) =>
    bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff,
  'image/png': (bytes) =>
    bytes
      .subarray(0, 8)
      .equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])),
  'image/webp': (bytes) =>
    bytes.length >= 12 &&
    bytes.toString('ascii', 0, 4) === 'RIFF' &&
    bytes.toString('ascii', 8, 12) === 'WEBP',
};

const coded = (status, code, message) =>
  Object.assign(new ApiError(status, message), { details: { code } });
const perUser = (name, limit, message) =>
  rateLimit({
    windowMs: 60000,
    limit,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    keyGenerator: (request) => `${name}:${request.moneyUser.id}`,
    message: { message },
  });

export function addMoneySyncRoutes(router, { store, service }) {
  const user = (request) => request.moneyUser.id;
  const ready = () => {
    if (!store?.records)
      throw new ApiError(
        503,
        'Money sync is not available yet. Please restart the updated server.',
      );
  };
  const phoneOnly = (request) => {
    if (request.get('x-lifeos-client') !== 'mobile')
      throw coded(
        403,
        'phone_only',
        'Money sync works only from the phone app.',
      );
  };
  const linked = async (request) => {
    if ((await store.mode(user(request))) !== 'records')
      throw coded(
        409,
        'not_linked',
        'Money sync is not turned on for this account yet. Link the phone first.',
      );
  };
  const status = async (userId) => {
    const value = await store.records.status(userId);
    return {
      linked: (await store.mode(userId)) === 'records',
      lastPhoneSyncAt: value.lastPhoneSyncAt,
      seq: value.seq,
    };
  };

  router.post(
    '/sync',
    perUser(
      'money-sync',
      60,
      'Too many syncs at once. Wait a minute and try again.',
    ),
    // Up to 500 changes: the one big JSON body here, read after the session check.
    express.json({ limit: '2mb' }),
    async (request, response) => {
      ready();
      phoneOnly(request);
      await linked(request);
      const body = syncBodySchema.parse(request.body ?? {});
      const at = Date.now();
      const changes = body.changes.map((raw, index) =>
        parseChange(raw, index, at),
      );
      const userId = user(request);
      // The user's lock is already held (router.js): website writes never interleave.
      if (changes.length) {
        await store.records.apply(userId, changes, { fromPhone: true });
        const gone = changes.filter(
          (change) => change.col === 'attachment' && change.deleted,
        );
        if (gone.length) {
          const state = await store.recordStore._state(userId);
          for (const change of gone)
            if (state.recs.get('attachment').get(change.id)?.deleted)
              await store.records.removeBlob(userId, change.id);
        }
      }
      // The phone may bring a payment an AI app already saved from an e-mail. A problem here must
      // not fail the sync: the phone's changes are saved, and the next sync tries again.
      if (changes.some((change) => change.col === 'txn' && !change.deleted))
        await service
          .mergeMail(userId)
          .catch((error) => console.error('Mail merge failed:', error?.name));
      await store.records.markPhoneSync(userId, new Date(at));
      response.json(
        await store.records.since(
          userId,
          body.cursor,
          moneySyncLimits.pageSize,
        ),
      );
    },
  );

  router.get('/sync/status', async (request, response) => {
    ready();
    response.json(await status(user(request)));
  });

  router.post('/link', async (request, response) => {
    ready();
    phoneOnly(request);
    const userId = user(request);
    const result = await store.serial(userId, async () => {
      if ((await store.mode(userId)) === 'records') return { removed: 0 };
      // The phone's data takes over. What was saved without the phone is set aside first, so
      // nothing a person or an AI app wrote is ever lost (docs/MONEY_SYNC.md §4).
      await store.keepBase(userId);
      const removed = await store.clearBase(userId);
      await store.markMigrated(userId);
      await store.setMode(userId, 'records');
      return { removed };
    });
    response.json({ ...(await status(userId)), removed: result.removed });
  });

  router.delete('/link', async (request, response) => {
    ready();
    const userId = user(request);
    await store.serial(userId, async () => {
      if ((await store.mode(userId)) !== 'records') return;
      await store.records.removeAll(userId);
      await store.setMode(userId, 'mongo');
      await store.clearBase(userId);
      await store.markMigrated(userId);
    });
    response.json(await status(userId));
  });

  router.put(
    '/sync/blobs/:id',
    perUser(
      'money-blob',
      120,
      'Too many photos at once. Wait a minute and try again.',
    ),
    express.raw({ type: imageTypes, limit: '1600kb' }),
    async (request, response) => {
      ready();
      phoneOnly(request);
      await linked(request);
      const id = request.params.id;
      if (!uidPattern.test(id)) throw new ApiError(400, 'Invalid ID.');
      const mime = String(request.get('content-type') ?? '')
        .split(';')[0]
        .trim()
        .toLowerCase();
      const bytes = request.body;
      if (
        !imageTypes.includes(mime) ||
        !Buffer.isBuffer(bytes) ||
        !bytes.length
      )
        throw coded(
          400,
          'bad_image',
          'Send the photo bytes as image/jpeg, image/png or image/webp.',
        );
      if (bytes.length > BLOB_MAX_BYTES)
        throw coded(413, 'too_large', 'Photos must be 1.5 MB or smaller.');
      if (!signatures[mime](bytes))
        throw coded(
          400,
          'bad_image',
          'This file is not a JPEG, PNG or WebP picture.',
        );
      const userId = user(request);
      const state = await store.recordStore._state(userId);
      const rec = state.recs.get('attachment').get(id);
      if (!rec || rec.deleted)
        throw coded(
          404,
          'no_record',
          'Sync the attachment record before its photo.',
        );
      if ((rec.data.mimeType ?? 'image/jpeg') !== mime)
        throw coded(
          400,
          'bad_image',
          "The photo type does not match the attachment's mimeType.",
        );
      const sha256 = createHash('sha256').update(bytes).digest('hex');
      if (rec.data.blob?.sha256 && rec.data.blob.sha256 !== sha256)
        throw coded(
          409,
          'hash_mismatch',
          'The photo bytes do not match the attachment record.',
        );
      const blobs = await store.records.listBlobs(userId);
      if (!blobs.some((blob) => blob.id === id) && blobs.length >= PHOTO_LIMIT)
        throw coded(
          400,
          'photo_limit',
          `You can keep ${PHOTO_LIMIT} photos on the server.`,
        );
      await store.records.putBlob(userId, id, {
        mime,
        bytes: bytes.length,
        sha256,
        data: bytes,
        orphan: false,
        ownerType: rec.data.ownerType,
        caption: '',
        createdAt: new Date().toISOString(),
      });
      response.json({ id, bytes: bytes.length, sha256 });
    },
  );
}
