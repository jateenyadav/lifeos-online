/**
 * Payments an AI app finds in e-mails (docs/CONNECT_AI.md, money/mail-import.js): saved once, also
 * when it runs every day and when the phone saw the same payment in a bank SMS.
 */
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { afterEach, beforeEach, test } from 'node:test';
import { matchPayment, readAgainFrom } from '../src/money/mail-import.js';
import { localToMs, timeMs } from '../src/money/tz.js';
import { connectFixture, dayBack, today } from './support/connect-fixture.js';

let app;
let ai;
beforeEach(async () => {
  app = await connectFixture({ linked: true });
  ai = await app.ai(0, 'add');
});
afterEach(() => app.close());

const uid = () => randomBytes(12).toString('hex');
/** A payment the phone saved from a bank SMS. */
const sms = (values = {}, day = dayBack(1), time = '13:45') => {
  const id = uid();
  const at = localToMs(day, timeMs(time), 'Asia/Kolkata');
  return {
    col: 'txn',
    id,
    updatedAt: Date.now(),
    deleted: false,
    data: {
      uid: id,
      accountId: null,
      amountPaise: 25000,
      direction: 'debit',
      channel: 'upi',
      status: 'cleared',
      source: 'sms',
      occurredAt: at,
      merchantId: null,
      merchantRaw: 'SWIGGY LTD',
      categoryId: null,
      reference: null,
      accountSuffix: null,
      note: null,
      confidence: 95,
      needsReview: false,
      isTransfer: false,
      hasSmsSource: true,
      hasNotificationSource: false,
      createdAt: at,
      updatedAt: at,
      ...values,
    },
  };
};
let cursor = 0;
/** What the phone does: sends its changes and gets everything new. */
const phone = async (...changes) => {
  const { body } = await app
    .site(0, 'post', '/money/sync', { cursor, changes })
    .set('X-LifeOS-Client', 'mobile')
    .expect(200);
  return body.changes;
};
const mail = (values = {}) => ({
  ids: [`gmail-${uid()}`],
  title: 'Swiggy',
  amount: 250,
  type: 'expense',
  date: dayBack(1),
  time: '13:46',
  ...values,
});
const send = (...payments) => ai('import_payments', { app: 'Gmail', payments });
const all = async () => (await ai('list_transactions')).payments;

test('a payment from an e-mail is saved and reaches the phone', async () => {
  const result = await send(
    mail({ category: 'Food', reference: '412345678901', paidWith: 'UPI' }),
  );
  assert.equal(result.saved.length, 1);
  assert.equal(result.saved[0].category, 'Food');
  const rows = (await phone()).filter((change) => change.col === 'txn');
  assert.equal(rows.length, 1);
  assert.equal(rows[0].data.amountPaise, 25000);
  assert.equal(rows[0].data.reference, '412345678901');
  assert.equal(rows[0].data.source, 'statement', 'a source the phone knows');
});

test('running it again every day saves nothing twice', async () => {
  const payments = [
    mail(),
    mail({ amount: 99, title: 'Netflix', time: undefined }),
  ];
  assert.equal((await send(...payments)).saved.length, 2);
  const again = await send(...payments);
  assert.deepEqual(again, { saved: [], alreadyInLifeOS: 2 });
  assert.equal((await all()).length, 2);
  // The same e-mail twice in one list, too.
  const twin = mail({ amount: 42 });
  assert.equal((await send(twin, twin)).saved.length, 1);
});

test('a payment the phone already has from an SMS is not added', async () => {
  await phone(sms());
  const payment = mail({ reference: '999' });
  assert.deepEqual(await send(payment), { saved: [], alreadyInLifeOS: 1 });
  const [only, ...rest] = await all();
  assert.equal(rest.length, 0);
  // It is remembered, so a second identical lunch is a new payment.
  const second = await send(mail());
  assert.equal(second.saved.length, 1);
  assert.notEqual(second.saved[0].id, only.id);
});

test('when the SMS arrives after the e-mail, the phone’s entry stays', async () => {
  const payment = mail({ category: 'Food', note: 'Team lunch' });
  const { saved } = await send(payment);
  const text = sms();
  const pulled = await phone(text);
  const gone = pulled.find((change) => change.id === saved[0].id);
  assert.equal(gone.deleted, true, 'the phone removes the e-mail’s entry');
  const [only, ...rest] = await all();
  assert.equal(rest.length, 0);
  assert.equal(only.id, text.id);
  assert.equal(only.category, 'Food', 'the better category moved over');
  assert.equal(only.note, 'Team lunch');
  assert.equal((await send(payment)).alreadyInLifeOS, 1);
  assert.equal((await all()).length, 1);
});

test('two equal payments stay two, one by one', async () => {
  const metro = (time) => mail({ title: 'Metro', amount: 20, time });
  const first = await send(metro('09:00'));
  const second = await send(metro('10:30'));
  assert.equal(first.saved.length + second.saved.length, 2);
  assert.equal(second.toReview.length, 1, 'a person is asked');
  // The phone saw only one of them.
  await phone(
    sms({ amountPaise: 2000, merchantRaw: 'DMRC' }, dayBack(1), '09:00'),
  );
  assert.equal((await all()).length, 2);
});

test('different bank references are never one payment', async () => {
  await phone(sms({ reference: 'UPI/111' }));
  assert.equal((await send(mail({ reference: '222' }))).saved.length, 1);
  assert.equal((await all()).length, 2);
});

test('what the user worked on is never merged away', async () => {
  const { saved } = await send(mail());
  await app
    .site(0, 'post', `/money/txns/${saved[0].id}/peer`, {
      peerTag: 'split',
      contactName: 'Rahul',
      splitPeople: 2,
    })
    .then((response) => assert.ok(response.status < 300, response.text));
  await phone(sms());
  assert.equal((await all()).length, 2);
  const row = await app.money.find('txns', 'owner-1', saved[0].id);
  assert.equal(row.needsReview, true);
});

test('a payment the user deleted does not come back', async () => {
  const payment = mail();
  const { saved } = await send(payment);
  await app.site(0, 'delete', `/money/txns/${saved[0].id}`).expect(204);
  assert.equal((await send(payment)).saved.length, 0);
  // Deleted on the phone: the same.
  const other = mail({ amount: 77 });
  const row = (await send(other)).saved[0];
  await phone({
    col: 'txn',
    id: row.id,
    updatedAt: Date.now() + 1000,
    deleted: true,
    data: {},
  });
  assert.equal((await send(other)).saved.length, 0);
  assert.equal((await all()).length, 0);
});

test('a card bill or own transfer does not count as spending', async () => {
  await send(
    mail({ amount: 9000, title: 'Credit card bill', ownTransfer: true }),
    mail({ amount: 100, title: 'Tea' }),
  );
  const view = await ai('spending_summary', { from: dayBack(3), to: today() });
  assert.equal(view.spent, 100);
});

test('undo takes an imported payment back for good', async () => {
  const payment = mail();
  const { saved } = await send(payment);
  await ai('undo_add', { id: saved[0].id });
  assert.equal((await all()).length, 0);
  assert.equal((await send(payment)).saved.length, 0);
});

test('bad lists save nothing; an unknown category does not lose the payment', async () => {
  const tomorrow = dayBack(-1);
  const words = await ai.fails('import_payments', {
    app: 'Gmail',
    payments: [mail(), mail({ date: tomorrow })],
  });
  assert.match(words, /not come yet/);
  assert.equal((await all()).length, 0);
  assert.equal((await send(mail({ category: 'Nonsense' }))).saved.length, 1);
  const reader = await app.ai(0, 'read');
  await assert.rejects(
    reader('import_payments', { app: 'x', payments: [mail()] }),
  );
});

test('before the phone is linked nothing is saved and the AI says why', async () => {
  const other = await connectFixture();
  try {
    const muse = await other.ai(0, 'add');
    const status = await muse('payment_import_status');
    assert.equal(status.ready, false);
    assert.match(status.why, /Money sync/);
    const words = await muse.fails('import_payments', {
      app: 'Gmail',
      payments: [mail()],
    });
    assert.match(words, /Nothing was saved/);
    assert.match(
      (await muse('add_transaction', { title: 'Tea', amount: 10 }))
        .onlyOnWebsite,
      /Money sync/,
    );
  } finally {
    await other.close();
  }
});

test('linking the phone sets website-only money aside instead of losing it', async () => {
  const other = await connectFixture();
  try {
    const muse = await other.ai(0, 'add');
    await muse('add_transaction', { title: 'Website tea', amount: 10 });
    await other
      .site(0, 'post', '/money/link', {})
      .set('X-LifeOS-Client', 'mobile')
      .expect(200);
    const kept = other.money.base._archive.filter(
      (item) => item.collectionName === 'txns',
    );
    assert.equal(kept.length, 1);
    assert.equal(kept[0].row.title, 'Website tea');
  } finally {
    await other.close();
  }
});

test('the status says from which day to read', async () => {
  const fresh = await ai('payment_import_status');
  assert.equal(fresh.ready, true);
  assert.equal(fresh.readFrom, dayBack(30));
  await send(mail({ date: dayBack(2) }));
  const later = await ai('payment_import_status');
  assert.equal(later.lastImportedPayment, dayBack(2));
  assert.equal(later.readFrom, dayBack(5));
  assert.equal(readAgainFrom('2026-01-01', '2027-01-01'), '2026-12-02');
});

test('matching: nearest one wins, account digits and days count', () => {
  const row = (values) => ({
    amountMinor: 100,
    direction: 'debit',
    date: '2027-01-01',
    time: '12:00',
    ...values,
  });
  const near = row({ id: 'near', time: '12:10' });
  const far = row({ id: 'far', time: '13:30' });
  assert.equal(matchPayment(row(), [far, near]).match.id, 'near');
  assert.equal(
    matchPayment(row({ last4: '1234' }), [row({ last4: '9876' })]).kind,
    'none',
  );
  assert.equal(matchPayment(row(), [row({ time: '20:00' })]).kind, 'maybe');
  assert.equal(
    matchPayment(row({ time: null }), [row({ date: '2026-12-31' })]).kind,
    'maybe',
  );
  assert.equal(matchPayment(row(), [row({ date: '2026-12-29' })]).kind, 'none');
  assert.equal(
    matchPayment(row({ utr: 'AB-12' }), [
      row({ utr: 'ab12', date: '2026-10-01' }),
    ]).kind,
    'same',
  );
});
