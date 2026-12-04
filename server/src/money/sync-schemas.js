/**
 * Money sync records (docs/MONEY_SYNC.md §3–4). The phone's SpendSense rows travel as
 * `{col, id, updatedAt, deleted, data}`: `data` is the drift row as JSON minus its int id, with every
 * foreign key replaced by the parent's uid and DateTimes as epoch ms. Known keys are type-checked,
 * unknown keys are allowed (newer phone versions), and nothing is changed: what the phone sends is
 * what comes back.
 */
import { z } from 'zod';
import { ApiError } from '../auth.js';
import { validTimeZone } from './tz.js';

export const moneySyncLimits = {
  changesPerCall: 500,
  dataBytes: 16 * 1024,
  recordsPerCollection: 100000,
  pageSize: 1000,
  tombstoneDays: 90,
  /** A change dated further ahead than this is clamped to now + 5 minutes. */
  clampMs: 5 * 60000,
};

export const moneyCollections = [
  'account',
  'card',
  'snapshot',
  'category',
  'merchant',
  'alias',
  'txn',
  'split',
  'contact',
  'entry',
  'adjustment',
  'settlement',
  'attachment',
  'budget',
  'device',
];

/** 24 lowercase hex chars: same shape as a Mongo ObjectId (system categories use sha1 prefixes). */
export const uidPattern = /^[0-9a-f]{24}$/;
const uid = z
  .string()
  .regex(uidPattern, 'Use a 24-character lowercase hex uid.');
const ms = z.number().int().min(0).max(8640000000000000);
const paise = z.number().int().min(-99999999999).max(99999999999);
const positive = z.number().int().min(1).max(99999999999);
const str = (max) => z.string().max(max);
const opt = (schema) => schema.nullable().optional();
const loose = (shape) => z.looseObject({ uid: opt(uid), ...shape });

const dataSchemas = {
  account: loose({
    bankName: opt(str(80)),
    nickname: z.string().min(1).max(80),
    suffix: opt(str(6)),
    accountType: opt(str(40)),
    openingBalancePaise: opt(paise),
    currency: opt(str(8)),
    isActive: opt(z.boolean()),
    colorValue: opt(z.number().int()),
    createdAt: opt(ms),
    needsConfirm: opt(z.boolean()),
    ownerName: opt(str(80)),
    followBankBalance: opt(z.boolean()),
  }),
  card: loose({
    accountId: uid,
    creditLimitPaise: opt(paise),
    statementDay: opt(z.number().int().min(1).max(31)),
    dueDay: opt(z.number().int().min(1).max(31)),
    lastStatementPaise: opt(paise),
    lastMinDuePaise: opt(paise),
    lastStatementAt: opt(ms),
    lastDueDate: opt(ms),
    billPaidAt: opt(ms),
    updatedAt: opt(ms),
  }),
  snapshot: loose({
    accountId: uid,
    balancePaise: paise,
    kind: opt(str(40)),
    at: ms,
    source: opt(str(40)),
  }),
  category: loose({
    name: z.string().min(1).max(60),
    iconCode: opt(z.number().int()),
    colorValue: opt(z.number().int()),
    kind: opt(z.enum(['expense', 'income'])),
    isSystem: opt(z.boolean()),
    sortOrder: opt(z.number().int()),
  }),
  merchant: loose({
    displayName: opt(str(200)),
    normalizedKey: z.string().min(1).max(200),
    categoryId: opt(uid),
    upiId: opt(str(200)),
    notes: opt(str(2000)),
    createdAt: opt(ms),
    updatedAt: opt(ms),
  }),
  alias: loose({
    merchantId: uid,
    alias: z.string().min(1).max(200),
    source: opt(str(20)),
  }),
  txn: loose({
    accountId: opt(uid),
    amountPaise: positive,
    direction: z.enum(['debit', 'credit']),
    channel: opt(str(20)),
    status: opt(str(20)),
    source: opt(str(20)),
    occurredAt: ms,
    merchantId: opt(uid),
    merchantRaw: opt(str(300)),
    categoryId: opt(uid),
    upiId: opt(str(200)),
    reference: opt(str(200)),
    accountSuffix: opt(str(10)),
    counterpartySuffix: opt(str(10)),
    bankName: opt(str(80)),
    note: opt(str(2000)),
    confidence: opt(z.number().int().min(0).max(100)),
    needsReview: opt(z.boolean()),
    reviewReason: opt(str(200)),
    isVerified: opt(z.boolean()),
    isTransfer: opt(z.boolean()),
    transferGroupId: opt(str(80)),
    isRefund: opt(z.boolean()),
    refundOfId: opt(uid),
    possibleDuplicateOfId: opt(uid),
    hasSmsSource: opt(z.boolean()),
    hasNotificationSource: opt(z.boolean()),
    createdAt: opt(ms),
    updatedAt: opt(ms),
    peerTag: opt(str(20)),
    peerSharePaise: opt(paise),
    reimburseTag: opt(str(20)),
    reimbursePaise: opt(paise),
    reimbursedById: opt(uid),
  }),
  split: loose({
    transactionId: uid,
    categoryId: opt(uid),
    amountPaise: positive,
    note: opt(str(500)),
  }),
  contact: loose({
    name: z.string().min(1).max(80),
    phone: opt(str(30)),
    note: opt(str(500)),
    isArchived: opt(z.boolean()),
    createdAt: opt(ms),
  }),
  entry: loose({
    contactId: uid,
    direction: z.enum(['gave', 'got']),
    amountPaise: positive,
    occurredAt: ms,
    dueDate: opt(ms),
    note: opt(str(500)),
    linkedTransactionId: opt(uid),
    createdAt: opt(ms),
    updatedAt: opt(ms),
    isOpening: opt(z.boolean()),
  }),
  adjustment: loose({
    contactId: uid,
    entryId: opt(uid),
    type: opt(str(40)),
    label: opt(str(200)),
    deltaPaise: paise,
    note: opt(str(500)),
    isActive: opt(z.boolean()),
    createdAt: opt(ms),
    updatedAt: opt(ms),
    reversedAt: opt(ms),
  }),
  settlement: loose({
    contactId: uid,
    entryId: opt(uid),
    amountPaise: paise,
    direction: opt(z.enum(['gave', 'got'])),
    balanceBeforePaise: opt(paise),
    balanceAfterPaise: opt(paise),
    settledAt: ms,
    note: opt(str(500)),
  }),
  attachment: loose({
    ownerType: z.enum(['transaction', 'khata_entry', 'khata_contact']),
    ownerId: uid,
    mimeType: opt(z.enum(['image/jpeg', 'image/png', 'image/webp'])),
    createdAt: opt(ms),
    blob: opt(
      z.looseObject({
        bytes: z
          .number()
          .int()
          .min(1)
          .max(1.5 * 1024 * 1024),
        sha256: opt(
          z.string().regex(/^[0-9a-f]{64}$/, 'Use a lowercase hex sha256.'),
        ),
      }),
    ),
  }),
  budget: loose({
    categoryId: opt(uid),
    monthlyLimitPaise: positive,
    isActive: opt(z.boolean()),
    createdAt: opt(ms),
  }),
  device: loose({
    tz: z
      .string()
      .refine(validTimeZone, 'Use an IANA time zone such as Asia/Kolkata.'),
  }),
};

const envelope = z
  .object({
    col: z.enum(moneyCollections),
    id: z.string().min(1).max(64),
    updatedAt: z.number().int().min(0).max(Number.MAX_SAFE_INTEGER),
    deleted: z.boolean().default(false),
    data: z.record(z.string(), z.unknown()).default({}),
  })
  .strict();

export const syncBodySchema = z
  .object({
    cursor: z.number().int().min(0).max(Number.MAX_SAFE_INTEGER).default(0),
    changes: z
      .array(z.unknown())
      .max(
        moneySyncLimits.changesPerCall,
        `Send at most ${moneySyncLimits.changesPerCall} changes per call.`,
      )
      .default([]),
  })
  .strict();

/** A 400 that names the change it is about: `{ error, index }`. */
export function changeError(index, message) {
  return Object.assign(new ApiError(400, message), { details: { index } });
}

const describe = (error, prefix) => {
  const issue = error.issues[0];
  const path = [prefix, ...(issue?.path ?? [])]
    .filter((part) => part !== '')
    .map((part, i) =>
      typeof part === 'number' ? `[${part}]` : i ? `.${part}` : part,
    )
    .join('');
  const message = issue?.message ?? 'Invalid value.';
  return path ? `${path}: ${message}` : message;
};

/**
 * Validates one change. Returns `{ col, id, updatedAt, deleted, data }` with `data` exactly as sent
 * (tombstones get `data: {}`) and `updatedAt` clamped to now + 5 minutes. Throws 400 with `index`.
 */
export function parseChange(raw, index, now = Date.now()) {
  const head = envelope.safeParse(raw);
  if (!head.success) throw changeError(index, describe(head.error, ''));
  const { col, id, deleted } = head.data;
  const idCheck = (
    col === 'device'
      ? z.literal('me', { error: 'The device id is "me".' })
      : uid
  ).safeParse(id);
  if (!idCheck.success) throw changeError(index, describe(idCheck.error, 'id'));
  const updatedAt = Math.min(
    head.data.updatedAt,
    now + moneySyncLimits.clampMs,
  );
  if (deleted) return { col, id, updatedAt, deleted: true, data: {} };
  const parsed = dataSchemas[col].safeParse(head.data.data);
  if (!parsed.success) throw changeError(index, describe(parsed.error, 'data'));
  if (
    Buffer.byteLength(JSON.stringify(head.data.data), 'utf8') >
    moneySyncLimits.dataBytes
  )
    throw changeError(index, 'data: This record is larger than 16 KB.');
  return { col, id, updatedAt, deleted: false, data: head.data.data };
}

/**
 * Shared by both record stores: refuse the whole call when a collection would pass the per-user
 * limit. Only new records count, so updates always work.
 */
export async function checkRecordLimit(changes, isNew, countFor) {
  const added = new Map();
  const counts = new Map();
  for (const [index, change] of changes.entries()) {
    if (!isNew(change)) continue;
    if (!counts.has(change.col))
      counts.set(change.col, await countFor(change.col));
    const keys = added.get(change.col) ?? new Set();
    keys.add(change.id);
    added.set(change.col, keys);
    if (
      counts.get(change.col) + keys.size >
      moneySyncLimits.recordsPerCollection
    )
      throw changeError(
        index,
        `You can keep at most ${moneySyncLimits.recordsPerCollection} ${change.col} records.`,
      );
  }
}
