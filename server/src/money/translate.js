/**
 * Phone record data ⇄ server Money rows (docs/MONEY_SYNC.md §1, §3).
 *
 * read(rec, ctx) turns a SpendSense record into the row shape the Money service knows
 * (store-mongo.js). write(row, prev, ctx) turns a changed row back into record data: only the row
 * fields that differ from the previous row are written, so a field the website did not change
 * keeps the phone's exact value (a no-op patch gives back the identical record). Row fields the
 * phone has no column for are kept in the record's `ext` (server-only, never sent to the phone).
 *
 * ctx (built by record-store.js): { tz, now, categoryName(id), categoryId(name),
 * merchant(id), linkedEntry(txnId), splits(txnId), txn(id), card(accountId), snapshot(accountId),
 * newId() }.
 */
import { nameKey } from './bulk-import.js';
import { normalizeMerchant } from './merchant.js';
import { localDay, localParts, localToMs, dayStartMs, timeMs } from './tz.js';

export const PAID_FOR_ME = 'khata:paid_for_me';
export const UNCATEGORIZED = 'Uncategorized';
const NOON = 12 * 3600000;
const READONLY = Symbol('readonly');

export const iso = (ms) => (ms == null ? null : new Date(ms).toISOString());
const nullIfEmpty = (value) => (value === '' || value == null ? null : value);
const contactKey = (name) => nameKey(name) || String(name).trim().toLowerCase();

// ---------- enum maps ----------
const channelIn = {
  upi: 'UPI',
  card: 'Card',
  netbanking: 'NetBanking',
  neft: 'NetBanking',
  imps: 'NetBanking',
  rtgs: 'NetBanking',
  atm: 'Cash',
  cash: 'Cash',
  wallet: 'Wallet',
  cheque: 'Other',
  other: 'Other',
};
const channelOut = {
  UPI: 'upi',
  Card: 'card',
  NetBanking: 'netbanking',
  Wallet: 'wallet',
  Cash: 'cash',
  Other: 'other',
};
const statusIn = {
  cleared: 'cleared',
  pending: 'pending',
  failed: 'failed',
  reversed: 'failed',
};
const sourceIn = {
  sms: 'sms',
  notification: 'notification',
  screenshot: 'screenshot',
  manual: 'manual',
  statement: 'import',
};
const sourceOut = {
  sms: 'sms',
  notification: 'notification',
  screenshot: 'screenshot',
  manual: 'manual',
  import: 'statement',
  legacy: 'manual',
  khata: 'manual',
};
const accountTypes = new Set([
  'savings',
  'current',
  'salary',
  'credit_card',
  'cash',
  'wallet',
  'other',
]);
export const accountTypeIn = (type) =>
  type === 'creditCard'
    ? 'credit_card'
    : type === 'upiLite' || type === 'giftCard'
      ? 'wallet'
      : accountTypes.has(type)
        ? type
        : 'other';
const accountTypeOut = (type) => (type === 'credit_card' ? 'creditCard' : type);
const snake = (value) => value.replace(/[A-Z]/g, (c) => `_${c.toLowerCase()}`);
const camel = (value) => value.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
const ownerTypeIn = { transaction: 'txn' };
const ownerTypeOut = { txn: 'transaction' };

// ---------- shared helpers ----------
/** Phone-style default title (transactions_repo.dart TxnView.title). */
function fallbackTitle(d) {
  if (d.isTransfer) {
    const other = d.counterpartySuffix ? ` ••${d.counterpartySuffix}` : '';
    return d.direction === 'credit'
      ? `Transfer in${other}`
      : `Transfer out${other}`;
  }
  return d.note ?? (d.direction === 'credit' ? 'Money received' : 'Payment');
}
const stamps = (rec, d) => ({
  createdAt: iso(d.createdAt ?? rec.updatedAt),
  updatedAt: iso(d.updatedAt ?? rec.updatedAt),
});
/** A day change keeps the stored time of day; a new value starts at local noon. */
function dayToMs(date, prevMs, ctx) {
  const msOfDay = prevMs == null ? NOON : localParts(prevMs, ctx.tz).msOfDay;
  return localToMs(date, msOfDay, ctx.tz);
}

// ---------- codecs ----------
const txns = {
  col: 'txn',
  stamped: true,
  blank: (row, ctx) => ({
    accountId: null,
    amountPaise: row.amountMinor,
    direction: row.direction,
    channel: 'other',
    status: 'cleared',
    source: 'manual',
    occurredAt: ctx.now,
    merchantId: null,
    merchantRaw: null,
    categoryId: null,
    upiId: null,
    reference: null,
    accountSuffix: null,
    counterpartySuffix: null,
    bankName: null,
    note: null,
    confidence: 100,
    needsReview: false,
    reviewReason: null,
    isVerified: ['manual', 'khata'].includes(row.source ?? 'manual'),
    isTransfer: false,
    transferGroupId: null,
    isRefund: false,
    refundOfId: null,
    possibleDuplicateOfId: null,
    hasSmsSource: false,
    hasNotificationSource: false,
    createdAt: ctx.now,
    updatedAt: ctx.now,
    peerTag: null,
    peerSharePaise: 0,
    reimburseTag: null,
    reimbursePaise: 0,
    reimbursedById: null,
  }),
  read(rec, ctx) {
    const d = rec.data;
    const x = rec.ext ?? {};
    const { date, time, msOfDay } = localParts(d.occurredAt, ctx.tz);
    const merchant = d.merchantId ? ctx.merchant(d.merchantId) : null;
    const khata = d.reference === PAID_FOR_ME;
    const peerTag = d.peerTag ?? null;
    const source = khata ? 'khata' : (sourceIn[d.source] ?? 'manual');
    const parts = ctx.splits(rec.id);
    const row = {
      id: rec.id,
      date,
      time: x.timeless && msOfDay === NOON ? null : time,
      amountMinor: d.amountPaise,
      direction: d.direction,
      title: merchant?.displayName ?? d.merchantRaw ?? fallbackTitle(d),
      category: ctx.categoryName(d.categoryId),
      purpose: x.purpose ?? '',
      channel: channelIn[d.channel] ?? 'Other',
      accountId: d.accountId ?? null,
      note: d.note ?? '',
      status: statusIn[d.status] ?? 'cleared',
      needsReview: Boolean(d.needsReview),
      source,
      sources: x.sources ?? [
        ...new Set([
          source,
          ...(d.hasSmsSource ? ['sms'] : []),
          ...(d.hasNotificationSource ? ['notification'] : []),
        ]),
      ],
      sourceKeys: x.sourceKeys ?? [],
      utr: khata ? null : (d.reference ?? null),
      sourceApp: x.sourceApp ?? '',
      bank: d.bankName ?? '',
      last4: d.accountSuffix ?? '',
      counterparty:
        'counterparty' in x ? x.counterparty : (d.upiId ?? d.merchantRaw ?? ''),
      counterpartyLast4: d.counterpartySuffix ?? '',
      merchantKey:
        merchant?.normalizedKey ??
        x.merchantKey ??
        normalizeMerchant(d.merchantRaw ?? ''),
      isPerson: x.isPerson ?? false,
      confidence: d.confidence == null ? null : d.confidence / 100,
      peerTag,
      peerShareMinor: d.peerSharePaise ?? 0,
      splitPeople: peerTag === 'split' ? (x.splitPeople ?? null) : null,
      contactId: peerTag
        ? (ctx.linkedEntry(rec.id)?.contactId ?? x.contactId ?? null)
        : null,
      isTransfer: Boolean(d.isTransfer),
      transferId: d.transferGroupId ?? null,
      refundOfId: d.refundOfId ?? null,
      isRefund: Boolean(d.isRefund),
      possibleDuplicateOf: d.possibleDuplicateOfId ?? null,
      reimburseTag: d.reimburseTag ?? null,
      reimburseMinor: d.reimbursePaise ?? 0,
      reimbursedById: d.reimbursedById ?? null,
      deleted: false,
      ...stamps(rec, d),
    };
    if (x.sourceKey !== undefined) row.sourceKey = x.sourceKey;
    if (parts?.length)
      row.splits = parts.map((part) => ({
        category: ctx.categoryName(part.categoryId),
        amountMinor: part.amountPaise,
      }));
    return row;
  },
  fields: {
    amountMinor: (v, d) => (d.amountPaise = v),
    direction: (v, d) => (d.direction = v),
    date: READONLY, // with time, in finish()
    time: READONLY,
    title(v, d, _x, _row, ctx) {
      d.merchantRaw = v;
      // The phone shows the merchant's name first: unlink a merchant that would hide the edit.
      if (d.merchantId && ctx.merchant(d.merchantId)?.displayName !== v)
        d.merchantId = null;
    },
    category: (v, d, _x, _row, ctx) => (d.categoryId = ctx.categoryId(v)),
    channel: (v, d) => (d.channel = channelOut[v] ?? 'other'),
    accountId: (v, d) => (d.accountId = v ?? null),
    note: (v, d) => (d.note = nullIfEmpty(v)),
    status: (v, d) => (d.status = v),
    needsReview: (v, d) => (d.needsReview = Boolean(v)),
    source(v, d, _x, row) {
      d.source = sourceOut[v] ?? 'manual';
      if (v === 'khata') d.reference = PAID_FOR_ME;
      else if (d.reference === PAID_FOR_ME) d.reference = row.utr ?? null;
    },
    utr(v, d, _x, row) {
      if (row.source !== 'khata') d.reference = v ?? null;
    },
    sources(v, d, x) {
      x.sources = v;
      d.hasSmsSource = v.includes('sms');
      d.hasNotificationSource = v.includes('notification');
    },
    bank: (v, d) => (d.bankName = nullIfEmpty(v)),
    last4: (v, d) => (d.accountSuffix = nullIfEmpty(v)),
    counterpartyLast4: (v, d) => (d.counterpartySuffix = nullIfEmpty(v)),
    confidence: (v, d) =>
      (d.confidence = v == null ? 100 : Math.round(v * 100)),
    peerTag: (v, d) => (d.peerTag = v ?? null),
    peerShareMinor: (v, d) => (d.peerSharePaise = v ?? 0),
    isTransfer: (v, d) => (d.isTransfer = Boolean(v)),
    transferId: (v, d) => (d.transferGroupId = v ?? null),
    refundOfId(v, d) {
      d.refundOfId = v ?? null;
      d.isRefund = v != null;
    },
    isRefund: (v, d) => (d.isRefund = Boolean(v)),
    possibleDuplicateOf: (v, d) => (d.possibleDuplicateOfId = v ?? null),
    reimburseTag: (v, d) => (d.reimburseTag = v ?? null),
    reimburseMinor: (v, d) => (d.reimbursePaise = v ?? 0),
    reimbursedById: (v, d) => (d.reimbursedById = v ?? null),
    deleted: READONLY,
    splits: READONLY,
    ownMinor: READONLY,
  },
  finish(d, x, row, changed, ctx, prev) {
    if (!prev || changed.has('date') || changed.has('time')) {
      let msOfDay;
      if (row.time == null) msOfDay = NOON;
      else if (!prev || changed.has('time')) msOfDay = timeMs(row.time);
      else msOfDay = localParts(prev.rec.data.occurredAt, ctx.tz).msOfDay;
      if (row.time == null) x.timeless = true;
      else delete x.timeless;
      d.occurredAt = localToMs(row.date, msOfDay, ctx.tz);
    }
  },
};

const accounts = {
  col: 'account',
  blank: (row, ctx) => ({
    bankName: row.bank || row.name,
    nickname: row.name,
    suffix: null,
    accountType: 'savings',
    openingBalancePaise: 0,
    currency: 'INR',
    isActive: true,
    colorValue: null,
    createdAt: ctx.now,
    needsConfirm: false,
    ownerName: null,
    followBankBalance: true,
  }),
  read(rec, ctx) {
    const d = rec.data;
    const card = ctx.card(rec.id)?.data;
    const snap = ctx.snapshot(rec.id);
    return {
      id: rec.id,
      name: d.nickname,
      type: accountTypeIn(d.accountType),
      // A website account without a bank got its name as the phone's bank name (see `bank`).
      bank:
        rec.ext?.bankFiller != null && d.bankName === rec.ext.bankFiller
          ? ''
          : (d.bankName ?? ''),
      last4: d.suffix ?? '',
      openingMinor: d.openingBalancePaise ?? 0,
      ownerName: d.ownerName ?? null,
      followBank: d.followBankBalance ?? true,
      bankBalanceMinor: snap?.balancePaise ?? null,
      bankBalanceAt: snap ? iso(snap.at) : null,
      creditLimitMinor: card?.creditLimitPaise ?? 0,
      billMinor: card?.lastStatementPaise ?? 0,
      minDueMinor: card?.lastMinDuePaise ?? 0,
      dueDate:
        card?.lastDueDate != null ? localDay(card.lastDueDate, ctx.tz) : null,
      statementDay: card?.statementDay ?? null,
      billPaidAt:
        card?.billPaidAt != null ? localDay(card.billPaidAt, ctx.tz) : null,
      needsConfirm: Boolean(d.needsConfirm),
      archived: d.isActive === false,
      ...stamps(rec, d),
    };
  },
  fields: {
    name: (v, d) => (d.nickname = v),
    type: (v, d) => (d.accountType = accountTypeOut(v)),
    // The phone needs a bank name: an empty one becomes the account's name (read back as '').
    bank(v, d, x, row) {
      d.bankName = v || row.name;
      if (v) delete x.bankFiller;
      else x.bankFiller = d.bankName;
    },
    last4: (v, d) => (d.suffix = nullIfEmpty(v)),
    openingMinor: (v, d) => (d.openingBalancePaise = v ?? 0),
    ownerName: (v, d) => (d.ownerName = v || null),
    followBank: (v, d) => (d.followBankBalance = Boolean(v)),
    needsConfirm: (v, d) => (d.needsConfirm = Boolean(v)),
    archived: (v, d) => (d.isActive = !v),
    // Card settings and the bank's balance live in their own records (finish()).
    creditLimitMinor: READONLY,
    billMinor: READONLY,
    minDueMinor: READONLY,
    dueDate: READONLY,
    statementDay: READONLY,
    billPaidAt: READONLY,
    bankBalanceMinor: READONLY,
    bankBalanceAt: READONLY,
    balanceMinor: READONLY,
    bankSaidMinor: READONLY,
    card: READONLY,
  },
  finish(_d, _x, row, changed, ctx, prev, extra) {
    const cardFields = [
      'creditLimitMinor',
      'billMinor',
      'minDueMinor',
      'dueDate',
      'statementDay',
      'billPaidAt',
    ].filter((field) => changed.has(field));
    const blankCard = (field) => [0, null, undefined].includes(row[field]);
    if (cardFields.length && (prev || !cardFields.every(blankCard))) {
      const existing = ctx.card(row.id);
      const c = existing
        ? structuredClone(existing.data)
        : {
            uid: null,
            accountId: row.id,
            creditLimitPaise: null,
            statementDay: null,
            dueDay: null,
            lastStatementPaise: null,
            lastMinDuePaise: null,
            lastStatementAt: null,
            lastDueDate: null,
            billPaidAt: null,
            updatedAt: ctx.now,
          };
      const id = existing?.id ?? ctx.newId();
      c.uid = id;
      for (const field of cardFields) {
        const v = row[field];
        if (field === 'creditLimitMinor') c.creditLimitPaise = v || null;
        if (field === 'billMinor') c.lastStatementPaise = v || null;
        if (field === 'minDueMinor') c.lastMinDuePaise = v || null;
        if (field === 'statementDay') c.statementDay = v ?? null;
        if (field === 'dueDate') {
          c.lastDueDate = v ? dayStartMs(v, ctx.tz) : null;
          c.dueDay = v ? Number(v.slice(8, 10)) : null;
        }
        if (field === 'billPaidAt')
          c.billPaidAt = v ? dayStartMs(v, ctx.tz) : null;
      }
      c.updatedAt = ctx.now;
      extra.push({ col: 'card', id, data: c, ext: existing?.ext ?? {} });
    }
    if (
      (changed.has('bankBalanceMinor') || changed.has('bankBalanceAt')) &&
      row.bankBalanceMinor != null
    ) {
      const id = ctx.newId();
      const at = Date.parse(row.bankBalanceAt ?? '');
      extra.push({
        col: 'snapshot',
        id,
        data: {
          uid: id,
          accountId: row.id,
          balancePaise: row.bankBalanceMinor,
          kind: 'balance',
          at: Number.isNaN(at) ? ctx.now : at,
          source: 'sms',
        },
        ext: {},
      });
    }
  },
};

const contacts = {
  col: 'contact',
  blank: (row, ctx) => ({
    name: row.name,
    phone: null,
    note: null,
    isArchived: false,
    createdAt: ctx.now,
  }),
  read: (rec) => ({
    id: rec.id,
    name: rec.data.name,
    key: contactKey(rec.data.name),
    phone: rec.data.phone ?? '',
    note: rec.data.note ?? '',
    archived: Boolean(rec.data.isArchived),
    ...stamps(rec, rec.data),
  }),
  fields: {
    name: (v, d) => (d.name = v),
    key: READONLY,
    phone: (v, d) => (d.phone = nullIfEmpty(v)),
    note: (v, d) => (d.note = nullIfEmpty(v)),
    archived: (v, d) => (d.isArchived = Boolean(v)),
  },
};

const entries = {
  col: 'entry',
  stamped: true,
  blank: (row, ctx) => ({
    contactId: row.contactId,
    direction: row.direction,
    amountPaise: row.amountMinor,
    occurredAt: ctx.now,
    dueDate: null,
    note: null,
    linkedTransactionId: null,
    createdAt: ctx.now,
    updatedAt: ctx.now,
    isOpening: false,
  }),
  read(rec, ctx) {
    const d = rec.data;
    const linked = d.linkedTransactionId
      ? ctx.txn(d.linkedTransactionId)
      : null;
    return {
      id: rec.id,
      contactId: d.contactId,
      direction: d.direction,
      amountMinor: d.amountPaise,
      date: localDay(d.occurredAt, ctx.tz),
      note: d.note ?? '',
      dueDate: d.dueDate != null ? localDay(d.dueDate, ctx.tz) : null,
      isOpening: Boolean(d.isOpening),
      linkedTxnId: d.linkedTransactionId ?? null,
      paidForMe: linked?.data?.reference === PAID_FOR_ME,
      ...stamps(rec, d),
    };
  },
  fields: {
    contactId: (v, d) => (d.contactId = v),
    direction: (v, d) => (d.direction = v),
    amountMinor: (v, d) => (d.amountPaise = v),
    date: (v, d, _x, _row, ctx, prev) =>
      (d.occurredAt = dayToMs(v, prev ? d.occurredAt : null, ctx)),
    note: (v, d) => (d.note = nullIfEmpty(v)),
    dueDate: (v, d, _x, _row, ctx) =>
      (d.dueDate = v ? dayStartMs(v, ctx.tz) : null),
    isOpening: (v, d) => (d.isOpening = Boolean(v)),
    linkedTxnId: (v, d) => (d.linkedTransactionId = v ?? null),
    paidForMe: READONLY, // from the linked payment's marker
    runningMinor: READONLY,
  },
};

const adjustments = {
  col: 'adjustment',
  stamped: true,
  blank: (row, ctx) => ({
    contactId: row.contactId,
    entryId: null,
    type: 'custom',
    label: null,
    deltaPaise: row.deltaMinor,
    note: null,
    isActive: true,
    createdAt: ctx.now,
    updatedAt: ctx.now,
    reversedAt: null,
  }),
  read: (rec) => ({
    id: rec.id,
    contactId: rec.data.contactId,
    type: snake(rec.data.type ?? 'custom'),
    deltaMinor: rec.data.deltaPaise,
    note: rec.data.note ?? '',
    active: rec.data.isActive !== false,
    ...stamps(rec, rec.data),
  }),
  fields: {
    contactId: (v, d) => (d.contactId = v),
    type: (v, d) => (d.type = camel(v)),
    deltaMinor: (v, d) => (d.deltaPaise = v),
    note: (v, d) => (d.note = nullIfEmpty(v)),
    active(v, d, _x, _row, ctx) {
      d.isActive = Boolean(v);
      d.reversedAt = v ? null : ctx.now;
    },
  },
};

const settlements = {
  col: 'settlement',
  blank: (row, ctx) => ({
    contactId: row.contactId,
    entryId: null,
    amountPaise: row.amountMinor,
    direction: row.direction,
    balanceBeforePaise: 0,
    balanceAfterPaise: 0,
    settledAt: ctx.now,
    note: null,
  }),
  read: (rec, ctx) => ({
    id: rec.id,
    contactId: rec.data.contactId,
    entryId: rec.data.entryId ?? null,
    amountMinor: rec.data.amountPaise,
    direction: rec.data.direction ?? null,
    balanceBeforeMinor: rec.data.balanceBeforePaise ?? 0,
    balanceAfterMinor: rec.data.balanceAfterPaise ?? 0,
    date: localDay(rec.data.settledAt, ctx.tz),
    note: rec.data.note ?? '',
    createdAt: iso(rec.data.settledAt),
    updatedAt: iso(rec.updatedAt),
  }),
  fields: {
    contactId: (v, d) => (d.contactId = v),
    entryId: (v, d) => (d.entryId = v ?? null),
    amountMinor: (v, d) => (d.amountPaise = v),
    direction: (v, d) => (d.direction = v),
    balanceBeforeMinor: (v, d) => (d.balanceBeforePaise = v),
    balanceAfterMinor: (v, d) => (d.balanceAfterPaise = v),
    date: (v, d, _x, _row, ctx, prev) =>
      (d.settledAt = dayToMs(v, prev ? d.settledAt : null, ctx)),
    note: (v, d) => (d.note = nullIfEmpty(v)),
  },
};

const photos = {
  col: 'attachment',
  blank: (row, ctx) => ({
    ownerType: ownerTypeOut[row.ownerType] ?? row.ownerType,
    ownerId: row.ownerId,
    mimeType: row.mime,
    createdAt: ctx.now,
    blob: null,
  }),
  read: (rec) => ({
    id: rec.id,
    ownerType: ownerTypeIn[rec.data.ownerType] ?? rec.data.ownerType,
    ownerId: rec.data.ownerId,
    mime: rec.data.mimeType ?? 'image/jpeg',
    caption: rec.ext?.caption ?? '',
    ...stamps(rec, rec.data),
  }),
  fields: {
    ownerType: (v, d) => (d.ownerType = ownerTypeOut[v] ?? v),
    ownerId: (v, d) => (d.ownerId = v),
    mime: (v, d) => (d.mimeType = v),
    caption: (v, _d, x) => (x.caption = v ?? ''),
    data: READONLY, // bytes live in moneyblobs
    claimed: READONLY,
  },
};

/** Phone budgets repeat every month: a row is "this budget in the month you asked for". */
const budgets = {
  col: 'budget',
  blank: (row, ctx) => ({
    categoryId: null,
    monthlyLimitPaise: row.limitMinor,
    isActive: true,
    createdAt: ctx.now,
  }),
  read: (rec, ctx, month) => ({
    id: rec.id,
    month,
    category: rec.data.categoryId ? ctx.categoryName(rec.data.categoryId) : '*',
    limitMinor: rec.data.monthlyLimitPaise,
    ...stamps(rec, rec.data),
  }),
  fields: {
    month: READONLY,
    category: (v, d, _x, _row, ctx) =>
      (d.categoryId = v === '*' ? null : ctx.categoryId(v)),
    limitMinor: (v, d) => (d.monthlyLimitPaise = v),
    usedMinor: READONLY,
  },
};

const merchants = {
  col: 'merchant',
  stamped: true,
  blank: (row, ctx) => ({
    displayName: row.title || row.key,
    normalizedKey: row.key,
    categoryId: null,
    upiId: null,
    notes: null,
    createdAt: ctx.now,
    updatedAt: ctx.now,
  }),
  read: (rec, ctx) => ({
    id: rec.id,
    key: rec.data.normalizedKey,
    title: rec.data.displayName ?? '',
    category: rec.data.categoryId
      ? ctx.categoryName(rec.data.categoryId)
      : null,
    isPerson: rec.ext?.isPerson ?? false,
    ...stamps(rec, rec.data),
  }),
  fields: {
    key: (v, d) => (d.normalizedKey = v),
    title: (v, d, _x, row) => (d.displayName = v || row.key),
    category: (v, d, _x, _row, ctx) =>
      (d.categoryId = v == null ? null : ctx.categoryId(v)),
  },
};

export const codecs = {
  txns,
  accounts,
  contacts,
  entries,
  adjustments,
  settlements,
  photos,
  budgets,
  merchants,
};
/** Server collection → record col. */
export const colOf = Object.fromEntries(
  Object.entries(codecs).map(([name, codec]) => [name, codec.col]),
);

const skip = new Set(['id', 'createdAt', 'updatedAt', 'userId']);
const same = (a, b) =>
  a === b ||
  (a != null &&
    b != null &&
    typeof a === 'object' &&
    JSON.stringify(a) === JSON.stringify(b));

/** Record → server row. `month` is only for budgets. */
export const readRecord = (collection, rec, ctx, month) =>
  codecs[collection].read(rec, ctx, month);

/**
 * Server row (new, or changed from `prev = {rec, row}`) → `{ data, ext, extra }`, where `extra` are
 * other records the change touches (an account's card or a new balance snapshot).
 */
export function writeRow(collection, id, row, prev, ctx) {
  const codec = codecs[collection];
  const d = prev ? structuredClone(prev.rec.data) : codec.blank(row, ctx);
  const x = prev ? structuredClone(prev.rec.ext ?? {}) : {};
  const changed = new Set();
  for (const [field, value] of Object.entries(row)) {
    if (skip.has(field) || value === undefined) continue;
    if (prev && same(value, prev.row[field])) continue;
    changed.add(field);
    const writer = codec.fields[field];
    if (writer === READONLY) continue;
    if (writer) writer(value, d, x, row, ctx, prev);
    // A field the phone has no column for: server-only, kept in ext.
    else x[field] = value;
  }
  const extra = [];
  codec.finish?.(d, x, row, changed, ctx, prev, extra);
  if (!prev) d.uid = id;
  // The phone's own updatedAt column moves only when the data really changed.
  if (
    codec.stamped &&
    prev &&
    JSON.stringify(d) !== JSON.stringify(prev.rec.data)
  )
    d.updatedAt = ctx.now;
  return { data: d, ext: x, extra, changed };
}
