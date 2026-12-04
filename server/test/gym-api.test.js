import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import request from 'supertest';
import { moneyFixture } from './support/money-fixture.js';
import { gymDemoChanges, seedGymDemo } from '../src/demo-data.js';
import { gymLimits, parseChange } from '../src/gym/schemas.js';
import { createMemoryGymStore } from '../src/gym/memory-store.js';

const t0 = 1764825600000;

function gymFixture() {
  const fixture = moneyFixture();
  const as =
    (index) =>
    (body, { phone = false } = {}) => {
      const call = request(fixture.app)
        .post('/api/gym/sync')
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${fixture.tokens[index]}`);
      if (phone) call.set('X-LifeOS-Client', 'mobile');
      return call.send(body);
    };
  return { ...fixture, sync: as(0), otherSync: as(1) };
}

const set = (values = {}) => ({
  reps: 5,
  weightKg: 60,
  durationSec: null,
  distanceM: null,
  warmup: false,
  done: true,
  ...values,
});
const session = (values = {}) => ({
  date: '2026-12-01',
  title: 'Full body',
  type: 'Strength',
  entries: [{ exerciseId: 'Barbell_Squat', sets: [set()] }],
  ...values,
});
const change = (col, data, values = {}) => ({
  col,
  id: randomUUID(),
  updatedAt: t0,
  deleted: false,
  data,
  ...values,
});

test('gym sync needs a session', async () => {
  const { app } = gymFixture();
  const response = await request(app)
    .post('/api/gym/sync')
    .set('X-Client-Type', 'mobile')
    .send({ cursor: 0, changes: [] })
    .expect(401);
  assert.match(response.body.error, /sign in/i);
});

test('an empty sync returns cursor 0 and no changes', async () => {
  const { sync } = gymFixture();
  const { body } = await sync({}).expect(200);
  assert.deepEqual(body, { cursor: 0, more: false, changes: [] });
});

test('valid records are saved with defaults and come back in seq order', async () => {
  const { sync } = gymFixture();
  const workout = change('session', session());
  const profile = change(
    'profile',
    { sex: 'male', weightKg: 70.04 },
    { id: 'me' },
  );
  const meal = change('meal', {
    date: '2026-12-01',
    time: '13:30',
    slot: 'lunch',
    foodId: 'in:dal_tadka',
    name: 'Dal tadka',
    qty: 1.5,
    kcal: 270,
    proteinG: 13.5,
    carbsG: 33,
    fatG: 9,
  });
  const day = change('day', { gym: true }, { id: '2026-12-01' });
  const { body } = await sync({
    cursor: 0,
    changes: [workout, profile, meal, day],
  }).expect(200);
  assert.equal(body.cursor, 4);
  assert.equal(body.more, false);
  assert.deepEqual(
    body.changes.map((row) => [row.col, row.id]),
    [
      ['session', workout.id],
      ['profile', 'me'],
      ['meal', meal.id],
      ['day', '2026-12-01'],
    ],
  );
  const [savedSession, savedProfile, , savedDay] = body.changes;
  assert.deepEqual(savedSession.data.entries[0].note, '');
  assert.equal(savedSession.data.quick, false);
  assert.equal(savedSession.data.startedAt, null);
  assert.equal(savedProfile.data.weightKg, 70);
  assert.equal(savedProfile.data.activity, 'light');
  assert.equal(savedProfile.data.stepGoal, 8000);
  assert.equal(savedProfile.data.nudge, 'firm');
  assert.deepEqual(savedDay.data, {
    gym: true,
    food: false,
    steps: false,
    note: '',
  });
  // Nothing new after the cursor.
  const again = (await sync({ cursor: 4 }).expect(200)).body;
  assert.deepEqual(again, { cursor: 4, more: false, changes: [] });
});

test('one bad change gives 400 with its index and nothing is saved', async () => {
  const { sync, gym } = gymFixture();
  const good = change('session', session());
  const cases = [
    [change('session', session({ extra: 1 })), /data/],
    [change('session', session({ date: '2026-02-30' })), /data\.date/],
    [
      change(
        'session',
        session({
          entries: [{ exerciseId: 'Pullups', sets: [set({ reps: 201 })] }],
        }),
      ),
      /data\.entries\[0\]\.sets\[0\]\.reps/,
    ],
    [change('meal', { date: '2026-12-01', time: '25:00' }), /data\.time/],
    [change('profile', {}, { id: 'someone' }), /id/],
    [change('day', {}, { id: 'today' }), /id/],
    [change('session', session(), { id: 'not-a-uuid' }), /UUID/],
    [change('session', session(), { id: randomUUID().toUpperCase() }), /UUID/],
    [change('nope', {}), /col/],
    [change('session', session(), { updatedAt: -1 }), /updatedAt/],
    [{ ...change('session', session()), extra: true }, /./],
    [change('exercise', { name: ' ', category: 'strength' }), /name/],
    [change('exercise', { name: 'Curl', category: 'arms' }), /category/],
    [change('session', session({ startedAt: 'yesterday' })), /data\.startedAt/],
    [
      change(
        'profile',
        { birthYear: new Date().getFullYear() - 5 },
        { id: 'me' },
      ),
      /birthYear/,
    ],
  ];
  for (const [bad, pattern] of cases) {
    const response = await sync({ changes: [good, good, bad] }).expect(400);
    assert.equal(response.body.index, 2, JSON.stringify(bad));
    assert.match(response.body.error, pattern, response.body.error);
    assert.equal(response.body.message, response.body.error);
  }
  assert.equal(gym._rows().length, 0);
});

test('tombstones skip the data schema and are stored with empty data', async () => {
  const { sync } = gymFixture();
  const workout = change('session', session());
  await sync({ changes: [workout] }).expect(200);
  const { body } = await sync({
    cursor: 1,
    changes: [
      { ...workout, updatedAt: t0 + 1, deleted: true, data: { junk: true } },
    ],
  }).expect(200);
  assert.deepEqual(body.changes, [
    {
      col: 'session',
      id: workout.id,
      updatedAt: t0 + 1,
      deleted: true,
      data: {},
    },
  ]);
  // A tombstone without data and for a record the server never saw is also kept.
  const unseen = {
    col: 'meal',
    id: randomUUID(),
    updatedAt: t0,
    deleted: true,
  };
  const later = (await sync({ cursor: 2, changes: [unseen] }).expect(200)).body;
  assert.equal(later.changes[0].deleted, true);
  assert.deepEqual(later.changes[0].data, {});
});

test('last write wins in both directions; a tie keeps the stored record', async () => {
  const { sync } = gymFixture();
  const id = randomUUID();
  const at = (updatedAt, title) =>
    change('session', session({ title }), { id, updatedAt });
  await sync({ changes: [at(t0 + 10, 'Ten')] }).expect(200);
  // Older: kept as stored, no new seq.
  let body = (
    await sync({ cursor: 1, changes: [at(t0 + 5, 'Five')] }).expect(200)
  ).body;
  assert.deepEqual(body, { cursor: 1, more: false, changes: [] });
  // Same updatedAt: stored wins.
  body = (await sync({ cursor: 1, changes: [at(t0 + 10, 'Tie')] }).expect(200))
    .body;
  assert.equal(body.changes.length, 0);
  // Newer: saved with the next seq.
  body = (
    await sync({ cursor: 1, changes: [at(t0 + 20, 'Twenty')] }).expect(200)
  ).body;
  assert.equal(body.cursor, 2);
  assert.equal(body.changes[0].data.title, 'Twenty');
  // Inside one call the newest also wins, whatever the order.
  body = (
    await sync({
      cursor: 2,
      changes: [at(t0 + 40, 'Forty'), at(t0 + 30, 'Thirty')],
    }).expect(200)
  ).body;
  assert.deepEqual(
    body.changes.map((row) => row.data.title),
    ['Forty'],
  );
  const all = (await sync({ cursor: 0 }).expect(200)).body;
  assert.equal(all.changes.length, 1);
  assert.equal(all.changes[0].data.title, 'Forty');
});

test('cursor paging returns at most 1000 per page with more', async () => {
  const { sync, gym } = gymFixture();
  const changes = Array.from({ length: 2300 }, (_, index) =>
    parseChange(
      change('body', { date: '2026-12-01', weightKg: 70 + (index % 10) / 10 }),
      index,
    ),
  );
  await gym.apply('owner-1', changes);
  const seen = [];
  let cursor = 0;
  const pages = [];
  for (;;) {
    const { body } = await sync({ cursor }).expect(200);
    pages.push(body.changes.length);
    seen.push(...body.changes.map((row) => row.id));
    assert.ok(body.cursor >= cursor);
    cursor = body.cursor;
    if (!body.more) break;
  }
  assert.deepEqual(pages, [1000, 1000, 300]);
  assert.equal(cursor, 2300);
  assert.deepEqual(
    seen,
    changes.map((row) => row.id),
  );
});

test('health records are accepted only from the phone app', async () => {
  const { sync } = gymFixture();
  const health = change(
    'health',
    {
      steps: 8200,
      activeKcal: null,
      totalKcal: null,
      avgHr: null,
      restingHr: 62,
      maxHr: null,
      distanceM: 6100,
      source: 'health_connect',
      syncedAt: '2026-12-01T20:00:00.000Z',
    },
    { id: '2026-12-01' },
  );
  const web = await sync({
    changes: [change('session', session()), health],
  }).expect(400);
  assert.equal(web.body.index, 1);
  assert.match(web.body.error, /phone/i);
  const tombstone = await sync({
    changes: [{ ...health, deleted: true, data: {} }],
  }).expect(400);
  assert.equal(tombstone.body.index, 0);
  const phone = await sync({ changes: [health] }, { phone: true }).expect(200);
  assert.equal(phone.body.changes[0].col, 'health');
  assert.equal(phone.body.changes[0].data.steps, 8200);
  // The website can still read it.
  const read = (await sync({ cursor: 0 }).expect(200)).body;
  assert.equal(read.changes.length, 1);
});

test('each user only sees and changes their own records', async () => {
  const { sync, otherSync } = gymFixture();
  const mine = change('session', session({ title: 'Mine' }));
  await sync({ changes: [mine] }).expect(200);
  // Same id from another user is a separate record with its own seq.
  const theirs = {
    ...mine,
    updatedAt: t0 + 100,
    data: session({ title: 'Theirs' }),
  };
  const other = (await otherSync({ changes: [theirs] }).expect(200)).body;
  assert.equal(other.cursor, 1);
  assert.deepEqual(
    other.changes.map((row) => row.data.title),
    ['Theirs'],
  );
  const me = (await sync({ cursor: 0 }).expect(200)).body;
  assert.deepEqual(
    me.changes.map((row) => row.data.title),
    ['Mine'],
  );
});

test('limits: 500 changes per call, 64 KB per record, 20,000 records per collection', async () => {
  const { sync, gym } = gymFixture();
  const many = Array.from({ length: gymLimits.changesPerCall + 1 }, () =>
    change('day', {}, { id: '2026-12-01' }),
  );
  const tooMany = await sync({ changes: many }).expect(400);
  assert.match(tooMany.body.error, /500/);
  await sync({ changes: many.slice(1) }).expect(200);

  // A session at the shape limits with long notes is over 64 KB.
  const big = session({
    note: 'x'.repeat(2000),
    entries: Array.from({ length: 40 }, () => ({
      exerciseId: 'Barbell_Squat',
      note: 'y'.repeat(500),
      sets: Array.from({ length: 30 }, () => set()),
    })),
  });
  const large = await sync({ changes: [change('session', big)] }).expect(400);
  assert.equal(large.body.index, 0);
  assert.match(large.body.error, /64 KB/);

  const fresh = gymFixture();
  await fresh.gym.apply(
    'owner-1',
    Array.from({ length: gymLimits.recordsPerCollection - 1 }, (_, index) =>
      parseChange(change('body', { date: '2026-12-01', weightKg: 70 }), index),
    ),
  );
  const before = fresh.gym._rows().length;
  const full = await fresh
    .sync({
      changes: [
        change('session', session()),
        change('body', { date: '2026-12-02', weightKg: 70 }),
        change('body', { date: '2026-12-03', weightKg: 70 }),
      ],
    })
    .expect(400);
  assert.equal(full.body.index, 2);
  assert.match(full.body.error, /20000 body/);
  assert.equal(fresh.gym._rows().length, before);
  // Updating an existing record is fine at the limit.
  const [existing] = fresh.gym._rows();
  await fresh
    .sync({
      changes: [
        change(
          'body',
          { date: '2026-12-01', weightKg: 71 },
          {
            id: existing.id,
            updatedAt: t0 + 1,
          },
        ),
        change('body', { date: '2026-12-02', weightKg: 70 }),
      ],
    })
    .expect(200);
  // The other user is not affected by this user's count.
  await fresh
    .otherSync({
      changes: [change('body', { date: '2026-12-02', weightKg: 70 })],
    })
    .expect(200);
  void gym;
});

test('the sync body may be larger than the usual 16 KB', async () => {
  const { sync } = gymFixture();
  const changes = Array.from({ length: 200 }, () =>
    change('session', session({ note: 'n'.repeat(500) })),
  );
  const { body } = await sync({ changes }).expect(200);
  assert.equal(body.changes.length, 200);
});

test('deleting a user removes their gym records and counter only', async () => {
  const { sync, otherSync, gym } = gymFixture();
  await sync({ changes: [change('session', session())] }).expect(200);
  await otherSync({ changes: [change('session', session())] }).expect(200);
  await gym.deleteUser('owner-1');
  assert.deepEqual(
    gym._rows().map((row) => row.userId),
    ['owner-2'],
  );
  assert.deepEqual([...gym._counters().keys()], ['owner-2']);
  const { body } = await sync({
    changes: [change('session', session())],
  }).expect(200);
  assert.equal(body.cursor, 1);
});

test('old tombstones can be purged; live records stay', async () => {
  const gym = createMemoryGymStore();
  await gym.apply('u', [
    parseChange(change('session', {}, { deleted: true, updatedAt: 10 }), 0),
    parseChange(change('session', session(), { updatedAt: 10 }), 1),
    parseChange(change('session', {}, { deleted: true, updatedAt: 1000 }), 2),
  ]);
  assert.equal(await gym.purgeTombstones(500), 1);
  assert.equal(gym._rows().length, 2);
});

test('demo gym history is valid and uses dataset ids', async () => {
  const gym = createMemoryGymStore();
  await seedGymDemo(gym, 'demo');
  const rows = gym._rows();
  assert.equal(rows.length, gymDemoChanges().length);
  const cols = new Set(rows.map((row) => row.col));
  for (const col of ['profile', 'session', 'meal', 'day', 'template'])
    assert.ok(cols.has(col), col);
  const exerciseIds = rows
    .filter((row) => row.col === 'session')
    .flatMap((row) => row.data.entries.map((entry) => entry.exerciseId));
  assert.ok(exerciseIds.includes('Barbell_Squat'));
  assert.ok(exerciseIds.includes('Barbell_Bench_Press_-_Medium_Grip'));
  assert.ok(exerciseIds.includes('Pullups'));
  // Every id the demo uses exists in the shared data.
  const shared = (name) =>
    readFile(new URL(`../../shared/gym/${name}`, import.meta.url), 'utf8')
      .then(JSON.parse)
      .catch(() => null);
  const [exercises, foods] = await Promise.all([
    shared('exercises.json'),
    shared('foods-in.json'),
  ]);
  if (exercises) {
    const known = new Set(exercises.exercises.map((row) => row.id));
    const used = rows.flatMap((row) =>
      row.col === 'session'
        ? row.data.entries.map((entry) => entry.exerciseId)
        : row.col === 'template'
          ? row.data.items.map((item) => item.exerciseId)
          : [],
    );
    for (const id of used) assert.ok(known.has(id), id);
  }
  if (foods) {
    const known = new Map(foods.foods.map((row) => [row.id, row]));
    for (const meal of rows.filter((row) => row.col === 'meal')) {
      const food = known.get(meal.data.foodId);
      assert.ok(food, meal.data.foodId);
      assert.equal(meal.data.name, food.name);
    }
  }
});
