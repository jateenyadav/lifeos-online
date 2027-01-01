import assert from 'node:assert/strict';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { test } from 'node:test';
import bcrypt from 'bcryptjs';
import mongoose from 'mongoose';
import request from 'supertest';
import {
  Client,
  StreamableHTTPClientTransport,
} from '@modelcontextprotocol/client';
import { createApp } from '../src/app.js';
import { hashToken } from '../src/auth.js';
import { User, Session, mongoUsers, mongoSessions } from '../src/models.js';
import { workspaceModels, mongoWorkspaces } from '../src/workspace-models.js';
import { AiKnowledge, mongoAiKnowledge } from '../src/ai-models.js';
import {
  MoneyArchive,
  moneyModels,
  mongoMoney,
} from '../src/money/store-mongo.js';
import { createAccountDeletion } from '../src/account-deletion.js';
import { gymModels, mongoGym } from '../src/gym/store-mongo.js';
import {
  moneyRecordModels,
  mongoMoneyRecords,
} from '../src/money/records-mongo.js';
import { connectModels, mongoConnect } from '../src/mcp/models.js';
import { mongoOAuth, OAuthClient } from '../src/mcp/oauth-models.js';

test('password login, shared sessions, expiry and logout against real MongoDB', async () => {
  const uri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/lifeos_test';
  const databaseName = new URL(uri).pathname.slice(1);
  if (!databaseName.endsWith('_test'))
    throw new Error(
      'Integration tests require a database name ending in _test.',
    );
  let user;
  let registeredUser;
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 10000 });
    await Promise.all(
      [User, Session, ...Object.values(workspaceModels)].map((model) =>
        model.createIndexes(),
      ),
    );
    const loginId = `test-${randomUUID()}`;
    user = await User.create({
      loginId,
      name: 'Integration Learner',
      email: `${loginId}@example.com`,
      passwordHash: await bcrypt.hash('integration-password', 12),
    });
    const app = createApp({
      config: {
        webOrigins: ['http://localhost:5173'],
        sessionDays: 7,
        cookieSameSite: 'lax',
        production: false,
        trustProxyHops: 0,
      },
      users: mongoUsers,
      sessions: mongoSessions,
      workspaces: mongoWorkspaces,
      verifyGoogle: async () => {
        throw new Error(
          'Google is not mocked into the database integration test.',
        );
      },
    });
    const login = await request(app)
      .post('/api/auth/login')
      .set('X-Client-Type', 'mobile')
      .send({ identifier: loginId, password: 'integration-password' })
      .expect(200);
    const token = login.body.token;
    const persisted = await Session.findOne({
      tokenHash: hashToken(token),
    }).lean();
    assert.equal(String(persisted.userId), String(user._id));
    assert.notEqual(persisted.tokenHash, token);
    const website = await request(app)
      .post('/api/auth/login')
      .set('Origin', 'http://localhost:5173')
      .send({ identifier: user.email, password: 'integration-password' })
      .expect(200);
    assert.equal(website.body.user.id, login.body.user.id);
    const webCookie = website.headers['set-cookie'];
    const savedNote = await request(app)
      .post('/api/workspaces/notes')
      .set('Cookie', webCookie)
      .set('Origin', 'http://localhost:5173')
      .send({
        title: 'Cross-device note',
        body: 'Saved in real MongoDB',
        tag: 'Integration',
      })
      .expect(201);
    const snapshot = await request(app)
      .get('/api/workspaces')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    assert.equal(snapshot.body.notes[0].id, savedNote.body.entry.id);
    assert.equal(snapshot.body.notes[0].body, 'Saved in real MongoDB');
    assert.equal(snapshot.body.notes[0].userId, undefined);
    const pinned = await request(app)
      .patch(`/api/workspaces/notes/${savedNote.body.entry.id}`)
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .send({ pinned: true })
      .expect(200);
    assert.equal(pinned.body.entry.body, 'Saved in real MongoDB');
    assert.equal(pinned.body.entry.tag, 'Integration');
    const savedRoutine = await request(app)
      .post('/api/workspaces/routines')
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .send({
        title: 'A test routine',
        category: 'Other',
        time: 'Morning',
        days: [0, 1, 2, 3, 4, 5, 6],
      })
      .expect(201);
    await Promise.all(
      [0, 1].map(() =>
        request(app)
          .post(`/api/workspaces/routines/${savedRoutine.body.entry.id}/check`)
          .set('X-Client-Type', 'mobile')
          .set('Authorization', `Bearer ${token}`)
          .send({ date: '2026-10-07', completed: true })
          .expect(200),
      ),
    );
    const routineRecord = await workspaceModels.routines
      .findById(savedRoutine.body.entry.id)
      .lean();
    assert.deepEqual(routineRecord.completedDates, ['2026-10-07']);
    const savedWorkout = await request(app)
      .post('/api/workspaces/workouts')
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .send({
        title: 'Test walk',
        type: 'Cardio',
        date: '2026-10-07',
        duration: 20,
      })
      .expect(201);
    assert.equal(
      (
        await workspaceModels.workouts
          .findById(savedWorkout.body.entry.id)
          .lean()
      ).duration,
      20,
    );
    const savedExpense = await request(app)
      .post('/api/workspaces/expenses')
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .send({
        title: 'Test lunch',
        category: 'Food',
        date: '2026-10-07',
        amountMinor: 12505,
      })
      .expect(201);
    assert.equal(
      (
        await workspaceModels.expenses
          .findById(savedExpense.body.entry.id)
          .lean()
      ).amountMinor,
      12505,
    );
    const notification = {
      title: 'Notification lunch',
      category: 'Other',
      date: '2026-10-07',
      amountMinor: 12505,
      notificationKey: 'f'.repeat(64),
      sourceApp: 'com.example.bank',
      currency: 'INR',
    };
    const importNotification = () =>
      request(app)
        .post('/api/workspaces/notification-expenses')
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`)
        .send(notification)
        .expect(200);
    const notifications = await Promise.all(
      Array.from({ length: 5 }, importNotification),
    );
    const notificationId = notifications[0].body.entry.id;
    assert.ok(
      notifications.every((result) => result.body.entry.id === notificationId),
    );
    assert.equal(
      await workspaceModels.expenses.countDocuments({
        userId: user._id,
        source: 'notification',
      }),
      1,
    );
    await request(app)
      .patch(`/api/workspaces/expenses/${notificationId}`)
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .send({ category: 'Food' })
      .expect(200);
    assert.equal((await importNotification()).body.entry.category, 'Food');
    const fromWeb = await request(app)
      .get('/api/workspaces')
      .set('Cookie', webCookie)
      .expect(200);
    assert.ok(
      fromWeb.body.expenses.some(
        (entry) =>
          entry.id === notificationId && entry.source === 'notification',
      ),
    );
    await request(app)
      .delete(`/api/workspaces/expenses/${notificationId}`)
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    assert.equal((await importNotification()).body.entry, null);
    await request(app)
      .patch(`/api/workspaces/expenses/${notificationId}`)
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .send({ title: 'Must not restore' })
      .expect(404);
    const paymentAlert = {
      ...notification,
      notificationKey: 'e'.repeat(64),
      recipientKey: 'lunch@upi',
      direction: 'outgoing',
      payment: 'Wallet',
    };
    const capturePayment = () =>
      request(app)
        .post('/api/workspaces/money/notifications')
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`)
        .send(paymentAlert)
        .expect(200);
    const captures = await Promise.all(
      Array.from({ length: 5 }, capturePayment),
    );
    const paymentId = captures[0].body.entry.id;
    assert.ok(captures.every((result) => result.body.entry.id === paymentId));
    assert.equal(captures[0].body.entry.status, 'pending');
    assert.equal(
      await workspaceModels.expenses.countDocuments({
        userId: user._id,
        source: 'payment',
      }),
      0,
    );
    const reviewed = {
      title: 'Lunch',
      date: '2026-10-07',
      amountMinor: 12505,
      kind: 'expense',
      person: 'Lunch shop',
      recipientKey: 'lunch@upi',
      category: 'Food',
      payment: 'Wallet',
      note: '',
      remember: true,
    };
    const confirmPayment = () =>
      request(app)
        .post(`/api/workspaces/money/payments/${paymentId}/confirm`)
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`)
        .send(reviewed)
        .expect(200);
    const confirmations = await Promise.all(
      Array.from({ length: 5 }, confirmPayment),
    );
    assert.ok(
      confirmations.every(
        (result) =>
          result.body.entry.status === 'confirmed' &&
          result.body.entry.notificationKey === undefined,
      ),
    );
    assert.equal(
      await workspaceModels.expenses.countDocuments({
        userId: user._id,
        source: 'payment',
      }),
      1,
    );
    assert.equal(
      await workspaceModels.payees.countDocuments({
        userId: user._id,
        recipientKey: 'lunch@upi',
      }),
      1,
    );
    const remembered = await request(app)
      .post('/api/workspaces/money/notifications')
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .send({
        ...paymentAlert,
        notificationKey: 'd'.repeat(64),
        amountMinor: 25000,
      })
      .expect(200);
    assert.equal(remembered.body.entry.suggested, true);
    assert.equal(remembered.body.entry.title, 'Lunch');
    assert.equal(remembered.body.entry.amountMinor, 25000);
    const reviewedExpense = await workspaceModels.expenses
      .findOne({ userId: user._id, source: 'payment' })
      .lean();
    await request(app)
      .delete(`/api/workspaces/expenses/${reviewedExpense._id}`)
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    await confirmPayment();
    assert.equal(
      await workspaceModels.expenses.countDocuments({
        userId: user._id,
        source: 'payment',
        deleted: { $ne: true },
      }),
      0,
    );
    const moneySnapshot = await request(app)
      .get('/api/workspaces')
      .set('Cookie', webCookie)
      .expect(200);
    assert.equal(moneySnapshot.body.payments.length, 2);
    assert.equal(moneySnapshot.body.payees[0].recipientKey, 'lunch@upi');
    for (const limitMinor of [10000, 20000])
      await request(app)
        .post('/api/workspaces/budgets')
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`)
        .send({ month: '2026-10', limitMinor })
        .expect(201);
    const budgets = await workspaceModels.budgets
      .find({ userId: user._id })
      .lean();
    assert.equal(budgets.length, 1);
    assert.equal(budgets[0].limitMinor, 20000);
    await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    await Session.updateOne(
      { tokenHash: hashToken(token) },
      { expiresAt: new Date(0) },
    );
    await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${token}`)
      .expect(401);
    await request(app)
      .get('/api/workspaces')
      .set('Authorization', `Bearer ${token}`)
      .expect(401);
    await request(app)
      .post('/api/auth/logout')
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    assert.equal(
      await Session.countDocuments({ tokenHash: hashToken(token) }),
      0,
    );
    const email = `registration-${randomUUID()}@example.com`;
    const created = await request(app)
      .post('/api/auth/register')
      .set('X-Client-Type', 'mobile')
      .send({
        name: 'Registered Learner',
        email,
        password: 'registration-password',
        confirmPassword: 'registration-password',
      })
      .expect(201);
    registeredUser = await User.findById(created.body.user.id)
      .select('+passwordHash')
      .lean();
    assert.ok(
      await bcrypt.compare(
        'registration-password',
        registeredUser.passwordHash,
      ),
    );
    assert.equal(registeredUser.loginId, undefined);
    assert.equal(created.body.user.passwordHash, undefined);
    await request(app)
      .post('/api/auth/register')
      .set('X-Client-Type', 'mobile')
      .send({
        name: 'Duplicate',
        email: email.toUpperCase(),
        password: 'registration-password',
        confirmPassword: 'registration-password',
      })
      .expect(409);
    const registeredWebsite = request.agent(app);
    const registeredLogin = await registeredWebsite
      .post('/api/auth/login')
      .set('Origin', 'http://localhost:5173')
      .send({ identifier: email, password: 'registration-password' })
      .expect(200);
    assert.equal(registeredLogin.body.user.id, created.body.user.id);
    await registeredWebsite.get('/api/auth/me').expect(200);
    await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${created.body.token}`)
      .expect(200);
    await registeredWebsite
      .post('/api/auth/logout')
      .set('Origin', 'http://localhost:5173')
      .expect(204);
    await registeredWebsite.get('/api/auth/me').expect(401);
    await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${created.body.token}`)
      .expect(200);
  } finally {
    if (user) {
      await Promise.all(
        Object.values(workspaceModels).map((model) =>
          model.deleteMany({ userId: user._id }),
        ),
      );
      await Session.deleteMany({ userId: user._id });
      await User.deleteOne({ _id: user._id });
    }
    if (registeredUser) {
      await Session.deleteMany({ userId: registeredUser._id });
      await User.deleteOne({ _id: registeredUser._id });
    }
    await mongoose.disconnect();
  }
});

test('AI knowledge persists privately and reads fresh tracker data from MongoDB', async () => {
  const uri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/lifeos_test';
  if (!new URL(uri).pathname.slice(1).endsWith('_test'))
    throw new Error(
      'Integration tests require a database name ending in _test.',
    );
  const owners = [];
  const tokens = [];
  const calls = [];
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 10000 });
    await AiKnowledge.createIndexes();
    for (const name of ['AI learner', 'Other AI learner']) {
      const owner = await User.create({
        name,
        email: `${randomUUID()}@example.com`,
      });
      owners.push(owner);
      const token = randomBytes(32).toString('base64url');
      tokens.push(token);
      await Session.create({
        userId: owner._id,
        tokenHash: hashToken(token),
        expiresAt: new Date(Date.now() + 60000),
      });
    }
    const app = createApp({
      config: {
        webOrigins: ['http://localhost:5173'],
        sessionDays: 7,
        cookieSameSite: 'lax',
        production: false,
        trustProxyHops: 0,
      },
      users: mongoUsers,
      sessions: mongoSessions,
      workspaces: mongoWorkspaces,
      aiKnowledge: mongoAiKnowledge,
      verifyGoogle: async () => {},
      cloudAi: {
        available: () => true,
        status: () => ({
          available: true,
          providers: ['test'],
          dailyLimit: 30,
          message: '',
        }),
        spend: async () => ({ used: 1, remaining: 29 }),
        ai: {},
        answer: async (values) => {
          calls.push(values);
          return {
            text: 'Personal answer [S1]',
            provider: 'test',
            quota: { remaining: 29 },
          };
        },
      },
    });
    const call = (method, path, owner = 0) => {
      const agent = request(app);
      return agent[method](`/api/ai${path}`)
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${tokens[owner]}`);
    };
    const created = await call('post', '/knowledge')
      .send({
        title: 'Skin plan',
        topic: 'routines',
        content: 'My saved product is Example Cream.',
      })
      .expect(201);
    const persisted = await AiKnowledge.findById(
      created.body.document.id,
    ).lean();
    assert.equal(String(persisted.userId), String(owners[0]._id));
    assert.equal(persisted.content, 'My saved product is Example Cream.');
    assert.equal(created.body.document.userId, undefined);
    assert.equal(
      (await call('get', '/knowledge', 1).expect(200)).body.documents.length,
      0,
    );
    await call('delete', `/knowledge/${created.body.document.id}`, 1).expect(
      404,
    );
    const routine = await mongoWorkspaces.create(
      'routines',
      String(owners[0]._id),
      {
        title: 'Morning care',
        category: 'Skin care',
        time: 'Morning',
        days: [1, 2],
      },
    );
    const question = {
      provider: 'lifeos',
      cloudConsent: true,
      question: 'What skin care did I save?',
      topics: ['routines'],
    };
    await call('post', '/chat').send(question).expect(200);
    assert.match(calls[0].system, /Morning care/);
    assert.match(calls[0].system, /Example Cream/);
    await mongoWorkspaces.update(
      'routines',
      String(owners[0]._id),
      routine.id,
      { title: 'Evening care' },
    );
    await call('delete', `/knowledge/${created.body.document.id}`).expect(204);
    await call('post', '/chat').send(question).expect(200);
    assert.match(calls[1].system, /Evening care/);
    assert.doesNotMatch(calls[1].system, /Example Cream|Morning care/);
    await call('post', '/chat', 1).send(question).expect(200);
    assert.doesNotMatch(calls[2].system, /Evening care/);
  } finally {
    for (const owner of owners) {
      await AiKnowledge.deleteMany({ userId: owner._id });
      await workspaceModels.routines.deleteMany({ userId: owner._id });
      await Session.deleteMany({ userId: owner._id });
      await User.deleteOne({ _id: owner._id });
    }
    await mongoose.disconnect();
  }
});

test('Money v2 against real MongoDB: migration, ingest, khata, reimbursement, deletion', async () => {
  const uri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/lifeos_test';
  if (!new URL(uri).pathname.slice(1).endsWith('_test'))
    throw new Error(
      'Integration tests require a database name ending in _test.',
    );
  let owner;
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 10000 });
    await Promise.all(
      [
        User,
        Session,
        ...Object.values(workspaceModels),
        ...Object.values(moneyModels),
      ].map((model) => model.createIndexes()),
    );
    owner = await User.create({
      name: 'Money learner',
      email: `${randomUUID()}@example.com`,
    });
    const userId = String(owner._id);
    const token = randomBytes(32).toString('base64url');
    await Session.create({
      userId: owner._id,
      tokenHash: hashToken(token),
      expiresAt: new Date(Date.now() + 60000),
    });
    // Old spending space rows that the lazy migration copies.
    await mongoWorkspaces.create('expenses', userId, {
      title: 'Old groceries',
      date: '2026-10-03',
      amountMinor: 128050,
      category: 'Food',
      payment: 'Card',
      note: '',
    });
    await mongoWorkspaces.create('budgets', userId, {
      month: '2026-10',
      limitMinor: 2500000,
    });
    const app = createApp({
      config: {
        webOrigins: ['http://localhost:5173'],
        sessionDays: 7,
        cookieSameSite: 'lax',
        production: false,
        trustProxyHops: 0,
      },
      users: mongoUsers,
      sessions: mongoSessions,
      workspaces: mongoWorkspaces,
      money: mongoMoney,
      verifyGoogle: async () => {},
    });
    const call = (method, path, body) => {
      const agent = request(app)[method](`/api/money${path}`);
      const authed = agent
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`);
      return body === undefined ? authed : authed.send(body);
    };

    const october = (await call('get', '/overview?month=2026-10').expect(200))
      .body;
    assert.equal(october.spentMinor, 128050);
    assert.deepEqual(october.budget, {
      limitMinor: 2500000,
      usedMinor: 128050,
    });
    assert.ok((await User.findById(owner._id).lean()).moneyMigratedAt);
    await call('get', '/overview').expect(200);
    assert.equal(
      await moneyModels.txns.countDocuments({ userId: owner._id }),
      1,
    );

    // Old khata as opening balance, then Rohan's add-on card through phone capture.
    await call('post', '/khata/import/save', {
      people: [
        { name: 'Rohan', choice: 'totalOnly', statedMinor: 3000000, lines: [] },
      ],
    }).expect(201);
    await call('post', '/accounts', {
      name: "Rohan's add-on card",
      type: 'credit_card',
      last4: '9191',
      ownerName: 'Rohan',
    }).expect(201);
    const day = new Date().toISOString().slice(0, 10);
    const item = {
      sourceKey: `it-${randomUUID()}`,
      source: 'sms',
      date: day,
      time: '10:00',
      amountMinor: 1186400,
      direction: 'debit',
      title: 'IndiGo',
      channel: 'Card',
      last4: '9191',
      utr: '987654321012',
      confidence: 0.9,
    };
    const [created] = (
      await call('post', '/txns/ingest', { items: [item] }).expect(200)
    ).body.items;
    assert.equal(created.status, 'created');
    assert.equal(created.txn.peerTag, 'owe_owner');
    const [again] = (
      await call('post', '/txns/ingest', { items: [item] }).expect(200)
    ).body.items;
    assert.equal(again.status, 'duplicate');
    const [merged] = (
      await call('post', '/txns/ingest', {
        items: [
          {
            ...item,
            sourceKey: `it-${randomUUID()}`,
            source: 'notification',
            time: '10:01',
          },
        ],
      }).expect(200)
    ).body.items;
    assert.deepEqual(
      [merged.status, merged.txn.id],
      ['merged', created.txn.id],
    );
    // The unique index keeps one row per sourceKey in MongoDB too.
    await assert.rejects(
      moneyModels.txns.create({
        userId: owner._id,
        date: day,
        amountMinor: 1,
        direction: 'debit',
        sourceKey: item.sourceKey,
      }),
      (error) => error.code === 11000,
    );

    const khata = (await call('get', '/khata').expect(200)).body;
    const rohan = khata.contacts.find((row) => row.contact.name === 'Rohan');
    assert.equal(rohan.balance.actualMinor, -(3000000 + 1186400));
    const detail = (
      await call('get', `/khata/contacts/${rohan.contact.id}`).expect(200)
    ).body;
    assert.deepEqual(
      detail.entries.map((entry) => entry.isOpening),
      [false, true],
    );

    // Reimbursement: claim, office pays ₹15,000, only ₹3,136 is income.
    await call('post', `/txns/${created.txn.id}/reimburse/claim`, {}).expect(
      200,
    );
    const office = (
      await call('post', '/txns', {
        date: day,
        amountMinor: 1500000,
        direction: 'credit',
        title: 'ACME',
        category: 'Other income',
      }).expect(201)
    ).body.txn;
    const received = (
      await call('post', `/txns/${office.id}/reimburse/received`, {
        claimIds: [created.txn.id],
      }).expect(200)
    ).body;
    assert.deepEqual(
      [received.matchedMinor, received.extraMinor],
      [1186400, 313600],
    );
    const now = (await call('get', '/overview').expect(200)).body;
    assert.deepEqual([now.spentMinor, now.incomeMinor], [0, 313600]);

    // Photos are stored privately and come back as bytes.
    const photo = (
      await call('post', '/photos', {
        ownerType: 'khata_contact',
        ownerId: rohan.contact.id,
        mime: 'image/jpeg',
        data: Buffer.concat([
          Buffer.from([0xff, 0xd8, 0xff]),
          Buffer.alloc(30000),
        ]).toString('base64'),
      }).expect(201)
    ).body;
    const image = await call('get', `/photos/${photo.id}`).expect(200);
    assert.equal(image.headers['content-type'], 'image/jpeg');

    // Account deletion removes every Money v2 collection (needs a replica set for transactions).
    const replicaSet = Boolean(
      (await mongoose.connection.db.admin().command({ hello: 1 })).setName,
    );
    if (replicaSet) {
      await createAccountDeletion()(owner._id);
      for (const model of Object.values(moneyModels))
        assert.equal(
          await model.countDocuments({ userId: owner._id }),
          0,
          model.modelName,
        );
      owner = null;
    }
  } finally {
    if (owner) {
      for (const model of [
        ...Object.values(moneyModels),
        ...Object.values(workspaceModels),
      ])
        await model.deleteMany({ userId: owner._id });
      await Session.deleteMany({ userId: owner._id });
      await User.deleteOne({ _id: owner._id });
    }
    await mongoose.disconnect();
  }
});

test('Gym sync against real MongoDB: last write wins, seq paging, limits, deletion', async () => {
  const uri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/lifeos_test';
  if (!new URL(uri).pathname.slice(1).endsWith('_test'))
    throw new Error(
      'Integration tests require a database name ending in _test.',
    );
  let owner;
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 10000 });
    await Promise.all(
      [User, Session, ...Object.values(gymModels)].map((model) =>
        model.createIndexes(),
      ),
    );
    owner = await User.create({
      name: 'Gym learner',
      email: `${randomUUID()}@example.com`,
    });
    const token = randomBytes(32).toString('base64url');
    await Session.create({
      userId: owner._id,
      tokenHash: hashToken(token),
      expiresAt: new Date(Date.now() + 60000),
    });
    const app = createApp({
      config: {
        webOrigins: ['http://localhost:5173'],
        sessionDays: 7,
        cookieSameSite: 'lax',
        production: false,
        trustProxyHops: 0,
      },
      users: mongoUsers,
      sessions: mongoSessions,
      gym: mongoGym,
      verifyGoogle: async () => {},
    });
    const sync = (body, phone = false) => {
      const call = request(app)
        .post('/api/gym/sync')
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`);
      if (phone) call.set('X-LifeOS-Client', 'mobile');
      return call.send(body);
    };
    const session = (updatedAt, title, id = randomUUID()) => ({
      col: 'session',
      id,
      updatedAt,
      data: { date: '2026-12-01', title, type: 'Strength' },
    });

    const first = session(100, 'First');
    const saved = (
      await sync(
        {
          changes: [
            first,
            { col: 'day', id: '2026-12-01', updatedAt: 100, data: {} },
            {
              col: 'health',
              id: '2026-12-01',
              updatedAt: 100,
              data: {
                steps: 9000,
                source: 'phone',
                syncedAt: '2026-12-01T20:00:00.000Z',
              },
            },
          ],
        },
        true,
      ).expect(200)
    ).body;
    assert.equal(saved.cursor, 3);
    assert.deepEqual(saved.changes[1].data, {
      gym: false,
      food: false,
      steps: false,
      note: '',
    });

    // Older and tied changes keep the stored record; newer ones get the next seq.
    const kept = (
      await sync({
        cursor: 3,
        changes: [session(50, 'Old', first.id), session(100, 'Tie', first.id)],
      }).expect(200)
    ).body;
    assert.deepEqual(kept.changes, []);
    const newer = (
      await sync({
        cursor: 3,
        changes: [{ ...session(200, 'Gone', first.id), deleted: true }],
      }).expect(200)
    ).body;
    assert.equal(newer.cursor, 4);
    assert.deepEqual(newer.changes[0], {
      col: 'session',
      id: first.id,
      updatedAt: 200,
      deleted: true,
      data: {},
    });
    assert.equal(
      await gymModels.records.countDocuments({ userId: owner._id }),
      3,
    );

    // Paging: 1200 more records come back in two pages ordered by seq.
    for (let batch = 0; batch < 3; batch += 1)
      await sync({
        changes: Array.from({ length: 400 }, (_, index) =>
          session(1000 + index, `S${batch}-${index}`),
        ),
      }).expect(200);
    const page1 = (await sync({ cursor: 4 }).expect(200)).body;
    assert.equal(page1.changes.length, 1000);
    assert.equal(page1.more, true);
    const page2 = (await sync({ cursor: page1.cursor }).expect(200)).body;
    assert.equal(page2.changes.length, 200);
    assert.equal(page2.more, false);
    assert.equal(page2.cursor, 1204);
    assert.equal(page2.changes.at(-1).data.title, 'S2-399');

    // The unique index keeps one record per user, collection and id.
    await assert.rejects(
      gymModels.records.create({
        userId: owner._id,
        col: 'session',
        id: first.id,
        updatedAt: 1,
        seq: 9999,
      }),
      (error) => error.code === 11000,
    );

    // Tombstones older than the cut-off are purged.
    assert.ok((await mongoGym.purgeTombstones(201)) >= 1);
    assert.equal(
      await gymModels.records.countDocuments({
        userId: owner._id,
        deleted: true,
      }),
      0,
    );

    const replicaSet = Boolean(
      (await mongoose.connection.db.admin().command({ hello: 1 })).setName,
    );
    if (replicaSet) {
      await createAccountDeletion()(owner._id);
      for (const model of Object.values(gymModels))
        assert.equal(
          await model.countDocuments({ userId: owner._id }),
          0,
          model.modelName,
        );
      owner = null;
    }
  } finally {
    if (owner) {
      await mongoGym.deleteUser(owner._id);
      await Session.deleteMany({ userId: owner._id });
      await User.deleteOne({ _id: owner._id });
    }
    await mongoose.disconnect();
  }
});

test('Money sync against real MongoDB: link, records, ext, blobs, stop syncing', async () => {
  const uri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/lifeos_test';
  if (!new URL(uri).pathname.slice(1).endsWith('_test'))
    throw new Error(
      'Integration tests require a database name ending in _test.',
    );
  let owner;
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 10000 });
    await Promise.all(
      [
        User,
        Session,
        ...Object.values(moneyModels),
        ...Object.values(moneyRecordModels),
      ].map((model) => model.createIndexes()),
    );
    owner = await User.create({
      name: 'Money sync learner',
      email: `${randomUUID()}@example.com`,
    });
    const token = randomBytes(32).toString('base64url');
    await Session.create({
      userId: owner._id,
      tokenHash: hashToken(token),
      expiresAt: new Date(Date.now() + 60000),
    });
    const app = createApp({
      config: {
        webOrigins: ['http://localhost:5173'],
        sessionDays: 7,
        cookieSameSite: 'lax',
        production: false,
        trustProxyHops: 0,
      },
      users: mongoUsers,
      sessions: mongoSessions,
      money: mongoMoney,
      moneyRecords: mongoMoneyRecords,
      verifyGoogle: async () => {},
    });
    const call = (method, path, body, phone = true) => {
      const agent = request(app);
      const pending = agent[method](`/api/money${path}`)
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`);
      if (phone) pending.set('X-LifeOS-Client', 'mobile');
      return body === undefined ? pending : pending.send(body);
    };
    const uid = () => randomBytes(12).toString('hex');
    await call('post', '/txns', {
      date: '2026-10-01',
      amountMinor: 5000,
      direction: 'debit',
      title: 'Old test data',
    }).expect(201);
    const linked = (await call('post', '/link', {}).expect(200)).body;
    assert.equal(linked.linked, true);
    assert.equal(
      await moneyModels.txns.countDocuments({ userId: owner._id }),
      0,
    );
    const category = {
      col: 'category',
      id: uid(),
      updatedAt: 1,
      deleted: false,
      data: { name: 'Food', kind: 'expense', sortOrder: 0 },
    };
    const txn = {
      col: 'txn',
      id: uid(),
      updatedAt: 10,
      deleted: false,
      data: {
        amountPaise: 25000,
        direction: 'debit',
        occurredAt: Date.parse('2026-10-03T08:15:00Z'),
        merchantRaw: 'Swiggy',
        categoryId: category.id,
        channel: 'upi',
        status: 'cleared',
        source: 'sms',
        confidence: 100,
      },
    };
    await call('post', '/sync', { cursor: 0, changes: [category, txn] }).expect(
      200,
    );
    // A website edit keeps the phone's fields and adds a server-only one.
    await call('patch', `/txns/${txn.id}`, { purpose: 'Office' }, false).expect(
      200,
    );
    // The phone's next change keeps it (ext is never sent, never lost).
    await call('post', '/sync', {
      cursor: 0,
      changes: [
        { ...txn, updatedAt: Date.now(), data: { ...txn.data, note: 'x' } },
      ],
    }).expect(200);
    const row = (await call('get', '/txns', undefined, false).expect(200)).body
      .items[0];
    assert.deepEqual(
      [row.purpose, row.note, row.category, row.date, row.time],
      ['Office', 'x', 'Food', '2026-10-03', '13:45'],
    );
    const stored = await moneyRecordModels.records
      .findOne({ userId: owner._id, col: 'txn', id: txn.id })
      .lean();
    assert.equal(stored.ext.purpose, 'Office');
    // Tie keeps the stored copy.
    const before = (await mongoMoneyRecords.status(owner._id)).seq;
    await call('post', '/sync', {
      cursor: 0,
      changes: [
        {
          ...txn,
          updatedAt: stored.updatedAt,
          data: { ...txn.data, note: 'tie' },
        },
      ],
    }).expect(200);
    assert.equal((await mongoMoneyRecords.status(owner._id)).seq, before);

    // Photo bytes round-trip through moneyblobs.
    const bytes = Buffer.concat([
      Buffer.from([0xff, 0xd8, 0xff, 0xe0]),
      Buffer.alloc(300, 9),
    ]);
    const attachment = {
      col: 'attachment',
      id: uid(),
      updatedAt: 20,
      deleted: false,
      data: {
        ownerType: 'transaction',
        ownerId: txn.id,
        mimeType: 'image/jpeg',
      },
    };
    await call('post', '/sync', { cursor: 0, changes: [attachment] }).expect(
      200,
    );
    await call('put', `/sync/blobs/${attachment.id}`)
      .set('Content-Type', 'image/jpeg')
      .send(bytes)
      .expect(200);
    const photo = await call(
      'get',
      `/photos/${attachment.id}`,
      undefined,
      false,
    ).expect(200);
    assert.ok(Buffer.from(photo.body).equals(bytes));

    const stopped = (
      await call('delete', '/link', undefined, false).expect(200)
    ).body;
    assert.equal(stopped.linked, false);
    for (const name of ['records', 'blobs'])
      assert.equal(
        await moneyRecordModels[name].countDocuments({ userId: owner._id }),
        0,
        name,
      );
    assert.ok(
      (await mongoMoneyRecords.purgeTombstones(Date.now())) >= 0,
      'purge runs',
    );
  } finally {
    if (owner) {
      await mongoMoneyRecords.deleteUser(owner._id);
      for (const model of Object.values(moneyModels))
        await model.deleteMany({ userId: owner._id });
      await Session.deleteMany({ userId: owner._id });
      await User.deleteOne({ _id: owner._id });
    }
    await mongoose.disconnect();
  }
});

test('AI apps against real MongoDB: key, saves in every space, take back, switch off, account deletion', async () => {
  const uri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/lifeos_test';
  if (!new URL(uri).pathname.slice(1).endsWith('_test'))
    throw new Error(
      'Integration tests require a database name ending in _test.',
    );
  const everything = [
    ...Object.values(workspaceModels),
    ...Object.values(moneyModels),
    ...Object.values(gymModels),
    ...Object.values(connectModels),
  ];
  let owner;
  let server;
  let client;
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 10000 });
    await Promise.all(
      [User, Session, ...everything].map((model) => model.createIndexes()),
    );
    owner = await User.create({
      name: 'AI learner',
      email: `${randomUUID()}@example.com`,
    });
    const token = randomBytes(32).toString('base64url');
    await Session.create({
      userId: owner._id,
      tokenHash: hashToken(token),
      expiresAt: new Date(Date.now() + 60000),
    });
    const app = createApp({
      config: {
        webOrigins: ['http://localhost:5173'],
        sessionDays: 7,
        cookieSameSite: 'lax',
        production: false,
        trustProxyHops: 0,
      },
      users: mongoUsers,
      sessions: mongoSessions,
      workspaces: mongoWorkspaces,
      money: mongoMoney,
      moneyRecords: mongoMoneyRecords,
      gym: mongoGym,
      connect: mongoConnect,
      verifyGoogle: async () => {},
    });
    server = app.listen(0, '127.0.0.1');
    await new Promise((resolve) => server.once('listening', resolve));
    const site = (method, path, body) => {
      const agent = request(server);
      const call = agent[method](`/api${path}`)
        .set('X-Client-Type', 'mobile')
        .set('Authorization', `Bearer ${token}`);
      return body === undefined ? call : call.send(body);
    };
    const { key, item } = (
      await site('post', '/connect/keys', {
        name: 'Claude',
        access: 'edit',
      }).expect(201)
    ).body;
    const stored = await connectModels.keys.findById(item.id).lean();
    assert.equal(stored.keyHash, hashToken(key));
    assert.ok(!JSON.stringify(stored).includes(key));

    client = new Client(
      { name: 'integration', version: '1.0.0' },
      { versionNegotiation: { mode: 'auto' } },
    );
    await client.connect(
      new StreamableHTTPClientTransport(
        new URL(`http://127.0.0.1:${server.address().port}/api/mcp`),
        { requestInit: { headers: { Authorization: `Bearer ${key}` } } },
      ),
    );
    const ai = async (name, args = {}) => {
      const result = await client.callTool({ name, arguments: args });
      assert.ok(!result.isError, `${name}: ${result.content[0].text}`);
      return JSON.parse(result.content[0].text);
    };
    const note = (await ai('add_note', { title: 'List', text: 'eggs' })).saved;
    await ai('append_to_note', { id: note.id, text: 'milk' });
    const routine = (await ai('add_routine', { title: 'Water' })).saved;
    await ai('tick_routine', { id: routine.id });
    await ai('log_workout', { title: 'Run', type: 'Cardio', minutes: 20 });
    await ai('log_gym_session', {
      minutes: 30,
      exercises: [
        { name: 'squat', sets: [{ times: 3, reps: 5, weightKg: 80 }] },
      ],
    });
    await ai('log_meal', { meal: 'lunch', foods: [{ name: 'dal' }] });
    await ai('log_body_weight', { weightKg: 70 });
    const paid = (
      await ai('add_transaction', {
        title: 'Lunch',
        amount: 120.5,
        category: 'Food',
      })
    ).saved;
    await ai('update_transaction', { id: paid.id, amount: 130 });
    await ai('set_budget', { amount: 1000 });
    await ai('add_khata_entry', {
      person: 'Asha',
      direction: 'i_gave',
      amount: 50,
    });
    const day = await ai('get_today');
    assert.deepEqual(
      [
        day.routines.done,
        day.workoutsLast7Days,
        day.eatenToday.kcal,
        day.money.spent,
        day.money.budget.left,
      ],
      [1, 2, 140, 130, 870],
    );
    assert.equal((await ai('get_note', { id: note.id })).text, 'eggs\nmilk');
    assert.equal((await ai('list_khata')).owedToUser, 50);

    // A second identical call is not a second entry, and a wrong entry can go again.
    const again = await ai('add_note', { title: 'List', text: 'eggs' });
    assert.deepEqual(again.ids, [note.id]);
    await ai('undo_add', { id: paid.id });
    assert.deepEqual((await ai('list_transactions')).payments, []);
    const meal = (await ai('get_food_and_weight')).days[0].meals[0];
    await ai('undo_add', { id: meal.id });
    assert.deepEqual((await ai('get_food_and_weight')).days, []);

    // What the user changed afterwards stays.
    const mine = (await ai('add_note', { title: 'Draft', text: 'x' })).saved;
    await site('patch', `/workspaces/notes/${mine.id}`, {
      title: 'Draft',
      body: 'my own words',
    }).expect(200);
    const refused = await client.callTool({
      name: 'undo_add',
      arguments: { id: mine.id },
    });
    assert.match(refused.content[0].text, /changed after it was added/);

    const view = (await site('get', '/connect').expect(200)).body;
    assert.ok(view.keys[0].lastUsedAt);
    assert.match(view.changes[1].summary, /^Took back: Added lunch: Plain dal/);
    assert.equal(
      view.changes.find((row) => /^Added expense/.test(row.summary)).takenBack,
      true,
    );

    await site('delete', `/connect/keys/${item.id}`).expect(204);
    await assert.rejects(client.callTool({ name: 'get_today', arguments: {} }));

    // Transactions need a replica set; the CI database is a single server.
    const { setName } = await mongoose.connection.db
      .admin()
      .command({ hello: 1 });
    if (setName) {
      await site('post', '/connect/keys', {
        name: 'Left on',
        access: 'read',
      }).expect(201);
      await createAccountDeletion()(owner._id);
      for (const model of everything)
        assert.equal(
          await model.countDocuments({ userId: owner._id }),
          0,
          model.modelName,
        );
      owner = null;
    }
  } finally {
    await client?.close().catch(() => {});
    server?.closeAllConnections();
    server?.close();
    if (owner) {
      for (const model of everything)
        await model.deleteMany({ userId: owner._id });
      await Session.deleteMany({ userId: owner._id });
      await User.deleteOne({ _id: owner._id });
    }
    await mongoose.disconnect();
  }
});

test('an AI app signs in and saves e-mail payments against real MongoDB', async () => {
  const uri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/lifeos_test';
  assert.ok(new URL(uri).pathname.endsWith('_test'));
  let user;
  try {
    await mongoose.connect(uri, { serverSelectionTimeoutMS: 10000 });
    await Promise.all(
      [
        User,
        Session,
        MoneyArchive,
        OAuthClient,
        ...Object.values(moneyModels),
        ...Object.values(moneyRecordModels),
        ...Object.values(connectModels),
      ].map((model) => model.createIndexes()),
    );
    const loginId = `test-${randomUUID()}`;
    user = await User.create({
      loginId,
      name: 'Sign-in Learner',
      email: `${loginId}@example.com`,
      passwordHash: await bcrypt.hash('integration-password', 12),
    });
    const userId = String(user._id);
    const start = () =>
      createApp({
        config: {
          webOrigins: ['http://localhost:5173'],
          sessionDays: 60,
          mobileSessionDays: 90,
          production: false,
          cookieSameSite: 'lax',
          trustProxyHops: 0,
          publicUrl: 'https://api.example.com',
        },
        users: mongoUsers,
        sessions: mongoSessions,
        workspaces: mongoWorkspaces,
        money: mongoMoney,
        moneyRecords: mongoMoneyRecords,
        gym: mongoGym,
        connect: mongoConnect,
        oauthStore: mongoOAuth,
        deleteAccountData: createAccountDeletion(),
        verifyGoogle: async () => {},
      });
    let app = start();
    const signedIn = await request(app)
      .post('/api/auth/login')
      .set('X-Client-Type', 'mobile')
      .send({ identifier: loginId, password: 'integration-password' })
      .expect(200);
    const phone = (method, path, body) => {
      const agent = request(app);
      const call = agent[method](`/api${path}`)
        .set('X-Client-Type', 'mobile')
        .set('X-LifeOS-Client', 'mobile')
        .set('Authorization', `Bearer ${signedIn.body.token}`);
      return body ? call.send(body) : call;
    };
    // A session in use is renewed in the database.
    await Session.updateOne(
      { userId },
      { $set: { expiresAt: new Date(Date.now() + 86400000) } },
    );
    await phone('get', '/auth/me').expect(200);
    const session = await Session.findOne({ userId }).lean();
    assert.ok(session.expiresAt - Date.now() > 89 * 86400000);

    // The website had a payment before the phone linked: it is set aside, not lost.
    await phone('post', '/money/txns', {
      title: 'Website tea',
      amountMinor: 1000,
      direction: 'debit',
      date: new Date(Date.now() - 86400000).toISOString().slice(0, 10),
    }).expect(201);
    await phone('post', '/money/link', {}).expect(200);
    const aside = await MoneyArchive.find({
      userId,
      collectionName: 'txns',
    }).lean();
    assert.equal(aside[0].row.title, 'Website tea');

    const redirect = 'https://agent.meta.ai/api/hatch/oauth/callback';
    const verifier = randomBytes(32).toString('base64url');
    const { body: client } = await request(app)
      .post('/oauth/register')
      .send({ client_name: 'Muse', redirect_uris: [redirect] })
      .expect(201);
    const sent = await request(app)
      .get('/oauth/authorize')
      .query({
        client_id: client.client_id,
        redirect_uri: redirect,
        response_type: 'code',
        code_challenge: createHash('sha256')
          .update(verifier)
          .digest('base64url'),
        code_challenge_method: 'S256',
      })
      .expect(302);
    const id = new URL(sent.headers.location).searchParams.get('connect');
    const allowed = await phone('post', `/connect/requests/${id}`, {
      allow: true,
      access: 'add',
    }).expect(200);
    const token = (values) =>
      request(app)
        .post('/oauth/token')
        .type('form')
        .send({ client_id: client.client_id, ...values });
    const first = await token({
      grant_type: 'authorization_code',
      code: new URL(allowed.body.redirectTo).searchParams.get('code'),
      code_verifier: verifier,
    }).expect(200);
    // The server restarts (a deploy): the connection is still there.
    app = start();
    const second = await token({
      grant_type: 'refresh_token',
      refresh_token: first.body.refresh_token,
    }).expect(200);
    const call = async (name, args = {}) => {
      const { body, text } = await request(app)
        .post('/api/mcp')
        .set('Authorization', `Bearer ${second.body.access_token}`)
        .set('Accept', 'application/json, text/event-stream')
        .set('MCP-Protocol-Version', '2025-06-18')
        .send({
          jsonrpc: '2.0',
          id: 1,
          method: 'tools/call',
          params: { name, arguments: args },
        })
        .expect(200);
      const reply = body?.result
        ? body
        : JSON.parse(text.match(/^data: (.+)$/m)[1]);
      return JSON.parse(reply.result.content[0].text);
    };
    const status = await call('payment_import_status');
    assert.equal(status.ready, true);
    const payments = [
      {
        ids: ['gmail-1', 'gmail-2'],
        title: 'Swiggy',
        amount: 250,
        type: 'expense',
        date: status.today,
        reference: '412345678901',
      },
    ];
    const saved = await call('import_payments', { app: 'Gmail', payments });
    assert.equal(saved.saved.length, 1);
    const again = await call('import_payments', {
      app: 'Gmail',
      payments: [{ ...payments[0], ids: ['gmail-2'] }],
    });
    assert.deepEqual(again, { saved: [], alreadyInLifeOS: 1 });
    const pulled = await phone('post', '/money/sync', {
      cursor: 0,
      changes: [],
    }).expect(200);
    assert.equal(
      pulled.body.changes.filter((change) => change.col === 'txn').length,
      1,
    );

    // Deleting the account leaves nothing of it behind, but other apps stay known.
    // (Transactions need a replica set; the CI database is a single server.)
    const { setName } = await mongoose.connection.db
      .admin()
      .command({ hello: 1 });
    if (setName) {
      await phone('delete', '/auth/account', {
        confirmation: 'DELETE',
        password: 'integration-password',
      }).expect(204);
      for (const model of [
        MoneyArchive,
        Session,
        ...Object.values(connectModels),
        ...Object.values(moneyRecordModels),
      ])
        assert.equal(
          await model.countDocuments({ userId }),
          0,
          model.modelName,
        );
      assert.equal(
        await OAuthClient.countDocuments({ clientId: client.client_id }),
        1,
      );
    }
    await OAuthClient.deleteOne({ clientId: client.client_id });
  } finally {
    if (user) {
      for (const model of [
        MoneyArchive,
        Session,
        ...Object.values(moneyModels),
        ...Object.values(moneyRecordModels),
        ...Object.values(connectModels),
      ])
        await model.deleteMany({ userId: user._id });
      await User.deleteOne({ _id: user._id });
    }
    await mongoose.disconnect();
  }
});
