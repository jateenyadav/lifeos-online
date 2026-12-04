/**
 * Money sync (docs/MONEY_SYNC.md §7): link, records ⇄ rows per collection, last write wins,
 * tombstones, paging, `ext`, clamp, photos, stop-sync, a parity fixture and a 20k-transaction
 * performance check. The whole Money API suite also runs on the record store
 * (money-api-records.test.js).
 */
import assert from 'node:assert/strict';
import { createHash, randomBytes } from 'node:crypto';
import { test } from 'node:test';
import request from 'supertest';
import { moneyFixture, systemUid } from './support/money-fixture.js';
import { moneySyncLimits, parseChange } from '../src/money/sync-schemas.js';
import { localToMs, timeMs } from '../src/money/tz.js';

const uid = () => randomBytes(12).toString('hex');
const t0 = 1764825600000;
/** Epoch ms of a local Asia/Kolkata day + time. */
const ist = (date, time = '12:00') =>
  localToMs(date, timeMs(time), 'Asia/Kolkata');
const jpeg = (size = 64) =>
  Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(size, 7)]);

function syncFixture() {
  const fixture = moneyFixture({ mode: 'mongo' });
  const phone = (method, path, body) => {
    const agent = request(fixture.app);
    const call = agent[method](`/api/money${path}`)
      .set('X-Client-Type', 'mobile')
      .set('X-LifeOS-Client', 'mobile')
      .set('Authorization', `Bearer ${fixture.tokens[0]}`);
    return body === undefined ? call : call.send(body);
  };
  const sync = (changes = [], cursor = 0) =>
    phone('post', '/sync', { cursor, changes });
  /** Every record the phone would pull now. */
  const pullAll = async () => {
    const out = new Map();
    let cursor = 0;
    for (;;) {
      const page = (await sync([], cursor).expect(200)).body;
      for (const change of page.changes)
        out.set(`${change.col}:${change.id}`, change);
      cursor = page.cursor;
      if (!page.more) return out;
    }
  };
  return { ...fixture, phone, sync, pullAll, userId: 'owner-1' };
}

const rec = (col, data, values = {}) => {
  const id = values.id ?? uid();
  return {
    col,
    id,
    updatedAt: t0,
    deleted: false,
    ...values,
    data: { uid: id, ...data },
  };
};
const category = (name, kind = 'expense', sortOrder = 0) =>
  rec(
    'category',
    {
      name,
      iconCode: 57400,
      colorValue: 0xff2196f3,
      kind,
      isSystem: true,
      sortOrder,
    },
    { id: systemUid(name) },
  );
const account = (values = {}) =>
  rec('account', {
    bankName: 'HDFC Bank',
    nickname: 'HDFC Savings',
    suffix: '4821',
    accountType: 'savings',
    openingBalancePaise: 0,
    currency: 'INR',
    isActive: true,
    colorValue: null,
    createdAt: t0,
    needsConfirm: false,
    ownerName: null,
    followBankBalance: true,
    ...values,
  });
const txn = (values = {}) =>
  rec('txn', {
    accountId: null,
    amountPaise: 10000,
    direction: 'debit',
    channel: 'upi',
    status: 'cleared',
    source: 'sms',
    occurredAt: ist('2026-10-03', '13:45'),
    merchantId: null,
    merchantRaw: 'Swiggy',
    categoryId: null,
    upiId: null,
    reference: null,
    accountSuffix: null,
    counterpartySuffix: null,
    bankName: null,
    note: null,
    confidence: 95,
    needsReview: false,
    reviewReason: null,
    isVerified: false,
    isTransfer: false,
    transferGroupId: null,
    isRefund: false,
    refundOfId: null,
    possibleDuplicateOfId: null,
    hasSmsSource: true,
    hasNotificationSource: false,
    createdAt: t0,
    updatedAt: t0,
    peerTag: null,
    peerSharePaise: 0,
    reimburseTag: null,
    reimbursePaise: 0,
    reimbursedById: null,
    ...values,
  });
const contact = (name, values = {}) =>
  rec('contact', {
    name,
    phone: null,
    note: null,
    isArchived: false,
    createdAt: t0,
    ...values,
  });
const entry = (contactId, values = {}) =>
  rec('entry', {
    contactId,
    direction: 'gave',
    amountPaise: 10000,
    occurredAt: ist('2026-10-10', '09:00'),
    dueDate: null,
    note: null,
    linkedTransactionId: null,
    createdAt: t0,
    updatedAt: t0,
    isOpening: false,
    ...values,
  });

async function linked() {
  const fixture = syncFixture();
  await fixture.phone('post', '/link', {}).expect(200);
  return fixture;
}

test('sync needs the phone header and a link; bad changes name their index and save nothing', async () => {
  const fixture = syncFixture();
  const notPhone = await fixture
    .me('post', '/sync', { cursor: 0, changes: [] })
    .expect(403);
  assert.equal(notPhone.body.code, 'phone_only');
  const notLinked = await fixture.sync([]).expect(409);
  assert.equal(notLinked.body.code, 'not_linked');
  assert.deepEqual((await fixture.me('get', '/sync/status').expect(200)).body, {
    linked: false,
    lastPhoneSyncAt: null,
    seq: 0,
  });
  await fixture.me('post', '/link', {}).expect(403);
  await fixture.phone('post', '/link', {}).expect(200);

  const good = txn();
  const bad = txn({ amountPaise: 0 });
  const response = await fixture.sync([good, bad]).expect(400);
  assert.equal(response.body.index, 1);
  assert.match(response.body.error, /amountPaise/);
  assert.equal(fixture.moneyRecords._rows().length, 0);
  await fixture.sync([{ ...good, id: 'not-a-uid' }]).expect(400);
  await fixture
    .sync([{ ...rec('device', { tz: 'Mars/Base' }), id: 'me' }])
    .expect(400);
  const big = txn({ note: 'x'.repeat(2000), extra: 'y'.repeat(16000) });
  assert.match((await fixture.sync([big]).expect(400)).body.error, /16 KB/);
  // Unknown keys from a newer phone are kept as they are.
  const newer = txn({ futureField: { a: 1 } });
  const saved = (await fixture.sync([newer]).expect(200)).body;
  assert.deepEqual(saved.changes[0].data, newer.data);
  const status = (await fixture.me('get', '/sync/status').expect(200)).body;
  assert.equal(status.linked, true);
  assert.equal(status.seq, 1);
  assert.ok(Date.parse(status.lastPhoneSyncAt) > 0);
});

test('linking deletes the old website money (once); stop syncing deletes the records and photos', async () => {
  const fixture = syncFixture();
  await fixture
    .me('post', '/txns', {
      date: '2026-10-01',
      amountMinor: 5000,
      direction: 'debit',
      title: 'Test',
    })
    .expect(201);
  await fixture.me('post', '/khata/contacts', { name: 'Old' }).expect(201);
  assert.ok(fixture.money._rows('txns').length > 0);
  const link = (await fixture.phone('post', '/link', {}).expect(200)).body;
  assert.equal(link.linked, true);
  assert.ok(link.removed >= 2);
  for (const name of ['txns', 'contacts', 'audit'])
    assert.equal(fixture.money._rows(name).length, 0, name);
  assert.equal(
    (await fixture.me('get', '/txns').expect(200)).body.items.length,
    0,
  );

  const attachmentId = uid();
  const t = txn();
  const bytes = jpeg();
  await fixture
    .sync([
      t,
      rec(
        'attachment',
        {
          ownerType: 'transaction',
          ownerId: t.id,
          mimeType: 'image/jpeg',
          createdAt: t0,
          blob: {
            bytes: bytes.length,
            sha256: createHash('sha256').update(bytes).digest('hex'),
          },
        },
        { id: attachmentId },
      ),
    ])
    .expect(200);
  await fixture
    .phone('put', `/sync/blobs/${attachmentId}`)
    .set('Content-Type', 'image/jpeg')
    .send(bytes)
    .expect(200);
  // Linking again changes nothing.
  assert.equal(
    (await fixture.phone('post', '/link', {}).expect(200)).body.removed,
    0,
  );
  assert.equal(
    (await fixture.me('get', '/txns').expect(200)).body.items.length,
    1,
  );

  const stopped = (await fixture.me('delete', '/link').expect(200)).body;
  assert.equal(stopped.linked, false);
  assert.equal(fixture.moneyRecords._rows().length, 0);
  assert.equal(fixture.moneyRecords._blobs().length, 0);
  assert.equal(
    (await fixture.me('get', '/txns').expect(200)).body.items.length,
    0,
  );
  await fixture.sync([]).expect(409);
  // The seq never goes back, so an old phone cursor cannot miss new records after relinking.
  assert.ok(stopped.seq >= 2);
});

test('phone records read as Money rows; website edits go back as phone fields (no-op keeps the record)', async () => {
  const fixture = await linked();
  const food = category('Food & Dining', 'expense', 1);
  const shopping = category('Shopping', 'expense', 2);
  const salary = category('Salary', 'income', 3);
  const bank = account({ openingBalancePaise: 100000 });
  const card = account({
    nickname: 'Axis Card',
    bankName: 'Axis Bank',
    suffix: '7712',
    accountType: 'creditCard',
  });
  const lite = account({
    nickname: 'UPI Lite · PhonePe',
    bankName: 'PhonePe',
    suffix: null,
    accountType: 'upiLite',
  });
  const cardDetail = rec('card', {
    accountId: card.id,
    creditLimitPaise: 15000000,
    statementDay: 5,
    dueDay: 25,
    lastStatementPaise: 420000,
    lastMinDuePaise: 21000,
    lastStatementAt: ist('2026-10-05', '00:00'),
    lastDueDate: ist('2026-10-25', '00:00'),
    billPaidAt: null,
    updatedAt: t0,
  });
  const snapOld = rec('snapshot', {
    accountId: bank.id,
    balancePaise: 90000,
    kind: 'balance',
    at: ist('2026-10-01', '08:00'),
    source: 'sms',
  });
  const snapNew = rec('snapshot', {
    accountId: bank.id,
    balancePaise: 95000,
    kind: 'balance',
    at: ist('2026-10-02', '08:00'),
    source: 'sms',
  });
  const merchant = rec('merchant', {
    displayName: 'Swiggy',
    normalizedKey: 'SWIGGY',
    categoryId: food.id,
    upiId: null,
    notes: null,
    createdAt: t0,
    updatedAt: t0,
  });
  const swiggy = txn({
    accountId: bank.id,
    merchantId: merchant.id,
    merchantRaw: 'SWIGGY BLR',
    categoryId: food.id,
    channel: 'imps',
    reference: '412345678901',
    accountSuffix: '4821',
    bankName: 'HDFC Bank',
    occurredAt: ist('2026-10-03', '13:45') + 17000,
  });
  const reversed = txn({ status: 'reversed', source: 'statement' });
  const rahul = contact('Rahul', { phone: '98xxxxxx01' });
  const lent = txn({
    accountId: bank.id,
    amountPaise: 90000,
    merchantRaw: 'Dinner',
    peerTag: 'split',
    peerSharePaise: 60000,
    categoryId: food.id,
  });
  const lentLine = entry(rahul.id, {
    amountPaise: 60000,
    linkedTransactionId: lent.id,
  });
  const paidForMe = txn({
    source: 'manual',
    reference: 'khata:paid_for_me',
    merchantRaw: 'Movie',
    peerTag: 'owe_owner',
    channel: 'other',
  });
  const paidLine = entry(rahul.id, {
    direction: 'got',
    amountPaise: 10000,
    linkedTransactionId: paidForMe.id,
    dueDate: ist('2026-11-01', '00:00'),
  });
  const adjustment = rec('adjustment', {
    contactId: rahul.id,
    entryId: null,
    type: 'pendingConfirmation',
    label: 'Waiting',
    deltaPaise: -5000,
    note: null,
    isActive: true,
    createdAt: t0,
    updatedAt: t0,
    reversedAt: null,
  });
  const budget = rec('budget', {
    categoryId: food.id,
    monthlyLimitPaise: 600000,
    isActive: true,
    createdAt: t0,
  });
  const overall = rec('budget', {
    categoryId: null,
    monthlyLimitPaise: 4000000,
    isActive: true,
    createdAt: t0,
  });
  const all = [
    food,
    shopping,
    salary,
    bank,
    card,
    lite,
    cardDetail,
    snapOld,
    snapNew,
    merchant,
    swiggy,
    reversed,
    rahul,
    lent,
    lentLine,
    paidForMe,
    paidLine,
    adjustment,
    budget,
    overall,
  ];
  await fixture.sync(all).expect(200);

  const txns = (await fixture.me('get', '/txns?limit=500').expect(200)).body
    .items;
  const row = txns.find((item) => item.id === swiggy.id);
  assert.deepEqual(
    [
      row.date,
      row.time,
      row.title,
      row.category,
      row.channel,
      row.utr,
      row.bank,
      row.last4,
      row.confidence,
      row.source,
      row.sources,
      row.merchantKey,
    ],
    [
      '2026-10-03',
      '13:45',
      'Swiggy',
      'Food & Dining',
      'NetBanking',
      '412345678901',
      'HDFC Bank',
      '4821',
      0.95,
      'sms',
      ['sms'],
      'SWIGGY',
    ],
  );
  const reversedRow = txns.find((item) => item.id === reversed.id);
  assert.deepEqual(
    [reversedRow.status, reversedRow.source, reversedRow.category],
    ['failed', 'import', 'Uncategorized'],
  );
  const lentRow = txns.find((item) => item.id === lent.id);
  assert.deepEqual(
    [lentRow.contactId, lentRow.ownMinor, lentRow.peerShareMinor],
    [rahul.id, 30000, 60000],
  );
  const paidRow = txns.find((item) => item.id === paidForMe.id);
  assert.deepEqual([paidRow.source, paidRow.utr], ['khata', null]);

  const accounts = (await fixture.me('get', '/accounts').expect(200)).body
    .items;
  const bankRow = accounts.find((item) => item.id === bank.id);
  assert.deepEqual(
    [bankRow.bankBalanceMinor, bankRow.bankSaidMinor, bankRow.openingMinor],
    [95000, 95000, 100000],
  );
  const cardRow = accounts.find((item) => item.id === card.id);
  assert.deepEqual(
    [
      cardRow.type,
      cardRow.creditLimitMinor,
      cardRow.billMinor,
      cardRow.minDueMinor,
      cardRow.dueDate,
      cardRow.statementDay,
    ],
    ['credit_card', 15000000, 420000, 21000, '2026-10-25', 5],
  );
  assert.equal(accounts.find((item) => item.id === lite.id).type, 'wallet');

  const khata = (await fixture.me('get', '/khata').expect(200)).body;
  assert.equal(khata.contacts[0].balance.actualMinor, 50000);
  assert.equal(khata.contacts[0].balance.adjustedMinor, 45000);
  const detail = (
    await fixture.me('get', `/khata/contacts/${rahul.id}`).expect(200)
  ).body;
  const paid = detail.entries.find((item) => item.id === paidLine.id);
  assert.deepEqual([paid.paidForMe, paid.dueDate], [true, '2026-11-01']);
  assert.equal(detail.adjustments[0].type, 'pending_confirmation');

  const budgets = (
    await fixture.me('get', '/budgets?month=2027-02').expect(200)
  ).body.items;
  assert.deepEqual(
    budgets.map((item) => [item.month, item.category, item.limitMinor]),
    [
      ['2027-02', '*', 4000000],
      ['2027-02', 'Food & Dining', 600000],
    ],
  );
  const merchants = (await fixture.me('get', '/merchants').expect(200)).body
    .items;
  assert.deepEqual(
    merchants.map((item) => [item.key, item.title, item.category]),
    [['SWIGGY', 'Swiggy', 'Food & Dining']],
  );
  const categories = (await fixture.me('get', '/categories').expect(200)).body;
  assert.equal(categories.source, 'records');
  assert.deepEqual(
    categories.items.map((item) => [item.name, item.kind, item.color]),
    [
      ['Food & Dining', 'expense', '#2196f3'],
      ['Shopping', 'expense', '#2196f3'],
      ['Salary', 'income', '#2196f3'],
    ],
  );

  // A no-op write of every row (all fields as read) creates no new version.
  const { store, userId, moneyRecords } = fixture;
  const before = JSON.stringify(moneyRecords._rows());
  const seq = await moneyRecords.seq(userId);
  for (const collection of [
    'txns',
    'accounts',
    'contacts',
    'entries',
    'adjustments',
    'merchants',
    'budgets',
  ])
    for (const item of await store.list(collection, userId)) {
      await store.update(collection, userId, item.id, { ...item });
      await store.update(collection, userId, item.id, {});
    }
  assert.equal(await moneyRecords.seq(userId), seq);
  assert.equal(JSON.stringify(moneyRecords._rows()), before);

  // Website edits come back as phone fields; untouched fields keep the phone's values.
  const patched = (
    await fixture
      .me('patch', `/txns/${swiggy.id}`, {
        date: '2026-10-04',
        title: 'Swiggy Instamart',
        category: 'shopping',
        purpose: 'Home',
      })
      .expect(200)
  ).body.txn;
  assert.deepEqual(
    [
      patched.date,
      patched.time,
      patched.title,
      patched.category,
      patched.purpose,
    ],
    ['2026-10-04', '13:45', 'Swiggy Instamart', 'Shopping', 'Home'],
  );
  await fixture
    .me('patch', `/txns/${swiggy.id}`, { category: 'Crypto' })
    .expect(400);
  await fixture
    .me('patch', `/txns/${swiggy.id}`, { category: 'Uncategorized' })
    .expect(200);
  await fixture
    .me('patch', `/accounts/${card.id}`, {
      billMinor: 500000,
      dueDate: '2026-11-25',
    })
    .expect(200);
  const pulled = await fixture.pullAll();
  const back = pulled.get(`txn:${swiggy.id}`);
  assert.equal(
    back.data.occurredAt,
    ist('2026-10-04', '13:45') + 17000,
    'time of day kept',
  );
  assert.deepEqual(
    [
      back.data.merchantRaw,
      back.data.merchantId,
      back.data.categoryId,
      back.data.channel,
      back.data.reference,
      back.data.confidence,
    ],
    ['Swiggy Instamart', null, null, 'imps', '412345678901', 95],
  );
  assert.ok(back.data.updatedAt > t0);
  assert.equal(back.ext, undefined, 'ext never goes to the phone');
  const cardBack = pulled.get(`card:${cardDetail.id}`).data;
  assert.deepEqual(
    [
      cardBack.lastStatementPaise,
      cardBack.lastDueDate,
      cardBack.dueDay,
      cardBack.lastMinDuePaise,
    ],
    [500000, ist('2026-11-25', '00:00'), 25, 21000],
  );

  // The phone changes the same txn later: the website's purpose (ext) stays.
  const phoneEdit = {
    ...back,
    updatedAt: back.updatedAt + 1000,
    data: { ...back.data, note: 'from phone' },
  };
  await fixture.sync([phoneEdit]).expect(200);
  const after = (await fixture.me('get', `/txns?q=from%20phone`).expect(200))
    .body.items[0];
  assert.deepEqual([after.note, after.purpose], ['from phone', 'Home']);
});

test('last write wins, ties keep the stored copy, future times are clamped, tombstones and paging', async () => {
  const fixture = await linked();
  const first = txn({ merchantRaw: 'A' });
  await fixture.sync([first]).expect(200);
  await fixture
    .sync([{ ...first, data: { ...first.data, merchantRaw: 'tie' } }])
    .expect(200);
  await fixture
    .sync([
      {
        ...first,
        updatedAt: t0 - 1,
        data: { ...first.data, merchantRaw: 'older' },
      },
    ])
    .expect(200);
  const titles = async () =>
    (await fixture.me('get', '/txns').expect(200)).body.items.map(
      (item) => item.title,
    );
  assert.deepEqual(await titles(), ['A']);
  await fixture
    .sync([
      {
        ...first,
        updatedAt: t0 + 1,
        data: { ...first.data, merchantRaw: 'newer' },
      },
    ])
    .expect(200);
  assert.deepEqual(await titles(), ['newer']);

  const future = txn();
  const now = Date.now();
  const reply = (
    await fixture
      .sync([{ ...future, updatedAt: now + 365 * 86400000 }])
      .expect(200)
  ).body;
  const stored = reply.changes.find((change) => change.id === future.id);
  assert.ok(stored.updatedAt <= Date.now() + moneySyncLimits.clampMs);
  assert.ok(stored.updatedAt >= now + moneySyncLimits.clampMs - 1000);

  // Phone delete → gone from the website; website delete → a tombstone for the phone.
  await fixture
    .sync([
      { col: 'txn', id: first.id, updatedAt: t0 + 2, deleted: true, data: {} },
    ])
    .expect(200);
  await fixture.me('patch', `/txns/${first.id}`, { title: 'x' }).expect(404);
  await fixture.me('delete', `/txns/${future.id}`).expect(204);
  const pulled = await fixture.pullAll();
  assert.deepEqual(pulled.get(`txn:${future.id}`).data, {});
  assert.equal(pulled.get(`txn:${future.id}`).deleted, true);

  // Paging: 1000 per page with `more`.
  const many = Array.from({ length: 1200 }, () => txn());
  for (let index = 0; index < many.length; index += 500)
    await fixture.sync(many.slice(index, index + 500)).expect(200);
  const page = (await fixture.sync([], 0).expect(200)).body;
  assert.equal(page.changes.length, 1000);
  assert.equal(page.more, true);
  const rest = (await fixture.sync([], page.cursor).expect(200)).body;
  assert.equal(rest.more, false);
  // Every record once (at its newest seq): the 1200 plus the two from above.
  assert.equal(page.changes.length + rest.changes.length, 1202);
});

test('parseChange keeps data exactly and clamps updatedAt', () => {
  const at = 1764825600000;
  const change = parseChange({ ...txn(), updatedAt: at + 3600000 }, 0, at);
  assert.equal(change.updatedAt, at + moneySyncLimits.clampMs);
  const tomb = parseChange(
    { col: 'txn', id: uid(), updatedAt: 5, deleted: true, data: { a: 1 } },
    0,
    at,
  );
  assert.deepEqual(tomb.data, {});
});

test('photos: phone uploads bytes for an attachment record; website uploads become records too', async () => {
  const fixture = await linked();
  const t = txn();
  const bytes = jpeg(100);
  const sha256 = createHash('sha256').update(bytes).digest('hex');
  const attachment = rec('attachment', {
    ownerType: 'transaction',
    ownerId: t.id,
    mimeType: 'image/jpeg',
    createdAt: t0,
    blob: { bytes: bytes.length, sha256 },
  });
  const put = (id, body, type = 'image/jpeg') =>
    fixture
      .phone('put', `/sync/blobs/${id}`)
      .set('Content-Type', type)
      .send(body);
  assert.equal(
    (await put(attachment.id, bytes).expect(404)).body.code,
    'no_record',
  );
  await fixture.sync([t, attachment]).expect(200);
  await fixture.me('get', `/photos/${attachment.id}`).expect(404);
  assert.equal(
    (await put(attachment.id, jpeg(10)).expect(409)).body.code,
    'hash_mismatch',
  );
  assert.equal(
    (await put(attachment.id, Buffer.from('not an image at all')).expect(400))
      .body.code,
    'bad_image',
  );
  await put(attachment.id, bytes).expect(200);
  const served = await fixture
    .me('get', `/photos/${attachment.id}`)
    .expect(200);
  assert.equal(served.headers['content-type'], 'image/jpeg');
  assert.ok(Buffer.from(served.body).equals(bytes));

  const web = (
    await fixture
      .me('post', '/photos', {
        ownerType: 'txn',
        ownerId: t.id,
        mime: 'image/jpeg',
        data: jpeg(50).toString('base64'),
        caption: 'bill',
      })
      .expect(201)
  ).body;
  const pulled = await fixture.pullAll();
  const made = pulled.get(`attachment:${web.id}`).data;
  assert.deepEqual(
    [made.ownerType, made.ownerId, made.mimeType, made.blob.bytes],
    ['transaction', t.id, 'image/jpeg', 54],
  );
  await fixture.me('get', `/photos/${web.id}`).expect(200);
  // Deleting the payment on the website takes its photos with it.
  await fixture.me('delete', `/txns/${t.id}`).expect(204);
  await fixture.me('get', `/photos/${attachment.id}`).expect(404);
  assert.equal(fixture.moneyRecords._blobs().length, 0);
});

test('website khata settle writes the entry and a settlement record like the phone', async () => {
  const fixture = await linked();
  const priya = contact('Priya');
  await fixture
    .sync([
      priya,
      entry(priya.id, {
        direction: 'got',
        amountPaise: 300000,
        isOpening: true,
      }),
    ])
    .expect(200);
  const settled = (
    await fixture
      .me('post', `/khata/contacts/${priya.id}/settle`, {
        amountMinor: 100000,
        date: '2026-10-20',
      })
      .expect(201)
  ).body;
  assert.deepEqual(
    [
      settled.entry.direction,
      settled.balanceBeforeMinor,
      settled.balanceAfterMinor,
    ],
    ['gave', -300000, -200000],
  );
  const pulled = [...(await fixture.pullAll()).values()];
  const record = pulled.find((change) => change.col === 'settlement').data;
  assert.deepEqual(
    [
      record.contactId,
      record.entryId,
      record.amountPaise,
      record.direction,
      record.balanceBeforePaise,
      record.balanceAfterPaise,
    ],
    [priya.id, settled.entry.id, 100000, 'gave', -300000, -200000],
  );
  const detail = (
    await fixture.me('get', `/khata/contacts/${priya.id}`).expect(200)
  ).body;
  assert.equal(detail.settlements.length, 1);
  // Deleting the person removes their settlements too (the phone's cascade).
  await fixture.me('delete', `/khata/contacts/${priya.id}`).expect(204);
  const after = [...(await fixture.pullAll()).values()].filter(
    (change) => change.col === 'settlement' && !change.deleted,
  );
  assert.equal(after.length, 0);
  await fixture
    .me('post', `/khata/contacts/${priya.id}/settle`, {})
    .expect(404);
});

/**
 * Parity with the phone's Dart rules (domain/ledger/ledger.dart PeriodCalculator, providers.dart
 * MonthData.categorySpend, BalanceCalculator, khata.dart KhataCalculator). Hand-computed:
 *
 * October 2026 (Asia/Kolkata), cleared, not transfers:
 *   income  = salary 50,000.00                                            = 5,000,000
 *   expense = swiggy 600 + amazon 2,000 + dinner own 300 (900 − 600 split share)
 *             + claim own 0 (1,500 fully claimed) + split bill 1,000 + Oct 31 23:30 IST 200
 *             + uncategorised 50                                           =   415,000
 *   refunds = amazon refund 500                                            =    50,000
 *   spent   = 415,000 − 50,000                                             =   365,000
 *   (pending 300, reversed 400, the transfer 1,000 and Nov 1 01:00 IST 100 do not count)
 * Categories: Shopping 2,000 − 500 + split part 700 = 2,200; Food & Dining 600 + 300 + split
 *   part 300 + 200 = 1,400; Uncategorized 50.
 * Balances (all time, cleared, transfers count): HDFC 1,00,000 + 50,000 − 900 − 1,000 − 1,500
 *   = 1,46,600; Axis card −600 − 2,000 + 500 + 1,000 = −1,100; Cash 5,000 − 1,000 − 200 − 100 − 50
 *   = 3,650. Net worth = 1,49,150.
 * Khata: Rahul +600 (dinner share) − 200 (got back) = owes me 400; Priya opening −3,000 + waived
 *   500 (the 1,000 one is reversed) = I owe 2,500.
 */
test('parity fixture: same totals as the phone', async () => {
  const fixture = await linked();
  const food = category('Food & Dining', 'expense', 0);
  const shopping = category('Shopping', 'expense', 1);
  const other = category('Other', 'expense', 2);
  const salary = category('Salary', 'income', 3);
  const hdfc = account({ openingBalancePaise: 10000000 });
  const axis = account({
    nickname: 'Axis Card',
    bankName: 'Axis',
    suffix: '7712',
    accountType: 'creditCard',
  });
  const cash = account({
    nickname: 'Cash',
    bankName: 'Cash',
    suffix: null,
    accountType: 'cash',
    openingBalancePaise: 500000,
  });
  const on = (date, time, values) =>
    txn({ occurredAt: ist(date, time), ...values });
  const amazon = on('2026-10-05', '11:00', {
    accountId: axis.id,
    amountPaise: 200000,
    merchantRaw: 'Amazon',
    categoryId: shopping.id,
  });
  const dinner = on('2026-10-10', '21:00', {
    accountId: hdfc.id,
    amountPaise: 90000,
    merchantRaw: 'Dinner',
    categoryId: food.id,
    peerTag: 'split',
    peerSharePaise: 60000,
  });
  const splitBill = on('2026-10-20', '18:00', {
    accountId: cash.id,
    amountPaise: 100000,
    merchantRaw: 'DMart',
  });
  const rahul = contact('Rahul');
  const priya = contact('Priya');
  const records = [
    food,
    shopping,
    other,
    salary,
    hdfc,
    axis,
    cash,
    on('2026-10-01', '10:00', {
      accountId: hdfc.id,
      amountPaise: 5000000,
      direction: 'credit',
      merchantRaw: 'Salary',
      categoryId: salary.id,
    }),
    on('2026-10-03', '13:00', {
      accountId: axis.id,
      amountPaise: 60000,
      merchantRaw: 'Swiggy',
      categoryId: food.id,
    }),
    amazon,
    on('2026-10-08', '10:00', {
      accountId: axis.id,
      amountPaise: 50000,
      direction: 'credit',
      merchantRaw: 'Amazon refund',
      categoryId: shopping.id,
      isRefund: true,
      refundOfId: amazon.id,
    }),
    dinner,
    on('2026-10-15', '09:00', {
      accountId: hdfc.id,
      amountPaise: 100000,
      isTransfer: true,
      transferGroupId: 'g1',
      merchantRaw: null,
    }),
    on('2026-10-15', '09:01', {
      accountId: axis.id,
      amountPaise: 100000,
      direction: 'credit',
      isTransfer: true,
      transferGroupId: 'g1',
      merchantRaw: null,
    }),
    on('2026-10-16', '09:00', {
      accountId: hdfc.id,
      amountPaise: 30000,
      status: 'pending',
      categoryId: food.id,
    }),
    on('2026-10-17', '09:00', {
      accountId: hdfc.id,
      amountPaise: 40000,
      status: 'reversed',
      categoryId: food.id,
    }),
    on('2026-10-18', '09:00', {
      accountId: hdfc.id,
      amountPaise: 150000,
      categoryId: other.id,
      reimburseTag: 'claim',
      reimbursePaise: 150000,
    }),
    splitBill,
    rec('split', {
      transactionId: splitBill.id,
      categoryId: food.id,
      amountPaise: 30000,
      note: null,
    }),
    rec('split', {
      transactionId: splitBill.id,
      categoryId: shopping.id,
      amountPaise: 70000,
      note: null,
    }),
    on('2026-10-31', '23:30', {
      accountId: cash.id,
      amountPaise: 20000,
      categoryId: food.id,
    }),
    on('2026-11-01', '01:00', {
      accountId: cash.id,
      amountPaise: 10000,
      categoryId: food.id,
    }),
    on('2026-10-21', '12:00', {
      accountId: cash.id,
      amountPaise: 5000,
      categoryId: null,
    }),
    rahul,
    priya,
    entry(rahul.id, { amountPaise: 60000, linkedTransactionId: dinner.id }),
    entry(rahul.id, {
      direction: 'got',
      amountPaise: 20000,
      occurredAt: ist('2026-10-25'),
    }),
    entry(priya.id, { direction: 'got', amountPaise: 300000, isOpening: true }),
    rec('adjustment', {
      contactId: priya.id,
      type: 'waived',
      deltaPaise: 50000,
      isActive: true,
    }),
    rec('adjustment', {
      contactId: priya.id,
      type: 'onMe',
      deltaPaise: 100000,
      isActive: false,
    }),
  ];
  await fixture.sync(records).expect(200);
  const october = (
    await fixture.me('get', '/overview?month=2026-10').expect(200)
  ).body;
  assert.deepEqual(
    [october.spentMinor, october.incomeMinor, october.netMinor],
    [365000, 5000000, 5000000 - 365000],
  );
  assert.deepEqual(october.byCategory, [
    { category: 'Shopping', minor: 220000 },
    { category: 'Food & Dining', minor: 140000 },
    { category: 'Uncategorized', minor: 5000 },
  ]);
  assert.equal(october.netWorthMinor, 14915000);
  assert.deepEqual(october.khata, {
    owedToMeMinor: 40000,
    iOweMinor: 250000,
    netMinor: -210000,
  });
  const balances = Object.fromEntries(
    (await fixture.me('get', '/accounts').expect(200)).body.items.map(
      (item) => [item.name, item.balanceMinor],
    ),
  );
  assert.deepEqual(balances, {
    'HDFC Savings': 14660000,
    'Axis Card': -110000,
    Cash: 365000,
  });
  const november = (
    await fixture.me('get', '/overview?month=2026-11').expect(200)
  ).body;
  assert.equal(november.spentMinor, 10000);
});

test('refunds, split with 3 people and "left" work on the record store', async () => {
  // The second half of money-api.test.js "f" (that test stops early on a date edge case).
  const fixture = await linked();
  await fixture
    .sync([
      category('Shopping'),
      category('Food'),
      category('Refund', 'income'),
    ])
    .expect(200);
  const { me } = fixture;
  const spend = (values) => ({
    date: '2026-10-05',
    amountMinor: 200000,
    direction: 'debit',
    title: 'Myntra',
    category: 'Shopping',
    ...values,
  });
  const shoes = (await me('post', '/txns', spend({})).expect(201)).body.txn;
  const refund = (
    await me(
      'post',
      '/txns',
      spend({
        amountMinor: 50000,
        direction: 'credit',
        title: 'Myntra refund',
        category: 'Refund',
      }),
    ).expect(201)
  ).body.txn;
  const marked = (
    await me('post', `/txns/${refund.id}/refund-of`, {
      originalId: shoes.id,
    }).expect(200)
  ).body.txn;
  assert.deepEqual(
    [marked.refundOfId, marked.category, marked.isRefund],
    [shoes.id, 'Shopping', true],
  );
  let october = (await me('get', '/overview?month=2026-10').expect(200)).body;
  assert.deepEqual([october.spentMinor, october.incomeMinor], [150000, 0]);
  await me('post', `/txns/${refund.id}/refund-of`, { originalId: null }).expect(
    200,
  );
  october = (await me('get', '/overview?month=2026-10').expect(200)).body;
  assert.equal(october.incomeMinor, 50000);
  const dinner = (
    await me(
      'post',
      '/txns',
      spend({ amountMinor: 90000, title: 'Dinner', category: 'Food' }),
    ).expect(201)
  ).body.txn;
  const split = (
    await me('post', `/txns/${dinner.id}/peer`, {
      peerTag: 'split',
      splitPeople: 3,
      contactName: 'Rahul',
    }).expect(200)
  ).body.txn;
  assert.deepEqual(
    [split.peerShareMinor, split.ownMinor, split.splitPeople],
    [60000, 30000, 3],
  );
  const pulled = await fixture.pullAll();
  const back = pulled.get(`txn:${dinner.id}`).data;
  assert.deepEqual([back.peerTag, back.peerSharePaise], ['split', 60000]);
  const line = [...pulled.values()].find(
    (change) =>
      change.col === 'entry' && change.data.linkedTransactionId === dinner.id,
  );
  assert.deepEqual(
    [line.data.direction, line.data.amountPaise],
    ['gave', 60000],
  );
  await me('post', `/txns/${dinner.id}/peer`, { peerTag: 'left' }).expect(200);
  const khata = (await me('get', '/khata').expect(200)).body;
  assert.deepEqual(
    khata.left.map((row) => row.id),
    [dinner.id],
  );
  assert.equal(
    khata.contacts.find((row) => row.contact.name === 'Rahul').balance
      .actualMinor,
    0,
  );
});

test('performance: 20,000 phone transactions, one overview stays fast', async () => {
  const fixture = await linked();
  const { moneyRecords, userId } = fixture;
  const cats = [
    category('Food & Dining'),
    category('Shopping'),
    category('Salary', 'income'),
  ];
  const accounts = [
    account(),
    account({ nickname: 'Card', accountType: 'creditCard' }),
  ];
  const start = Date.parse('2025-01-01T00:00:00Z');
  const txns = Array.from({ length: 20000 }, (_, index) =>
    txn({
      accountId: accounts[index % 2].id,
      amountPaise: 1000 + (index % 5000),
      direction: index % 10 === 0 ? 'credit' : 'debit',
      categoryId: cats[index % 3].id,
      merchantRaw: `Shop ${index % 400}`,
      occurredAt: start + index * 3600000,
    }),
  );
  await moneyRecords.apply(userId, [...cats, ...accounts, ...txns], {
    fromPhone: true,
  });
  const time = async (path) => {
    const began = performance.now();
    const body = (await fixture.me('get', path).expect(200)).body;
    return { ms: performance.now() - began, body };
  };
  const cold = await time('/overview?month=2026-01');
  const warm = await time('/overview?month=2026-01');
  const list = await time('/txns?limit=100');
  console.log(
    `money perf (20k txns): overview cold ${Math.round(cold.ms)} ms, warm ${Math.round(warm.ms)} ms, list ${Math.round(list.ms)} ms`,
  );
  assert.ok(cold.body.spentMinor > 0);
  assert.equal(list.body.items.length, 100);
  assert.ok(cold.ms < 1500, `cold overview took ${cold.ms} ms`);
  assert.ok(warm.ms < 1500, `warm overview took ${warm.ms} ms`);
  // A website edit after that only re-reads what changed.
  const one = list.body.items[0];
  const began = performance.now();
  await fixture.me('patch', `/txns/${one.id}`, { title: 'Edited' }).expect(200);
  const edit = performance.now() - began;
  console.log(`money perf (20k txns): one edit ${Math.round(edit)} ms`);
  assert.ok(edit < 1500);
});
