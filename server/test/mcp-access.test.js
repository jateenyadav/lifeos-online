/** Who may connect an AI app, with what, and what it can never reach (docs/CONNECT_AI.md). */
import assert from 'node:assert/strict';
import { after, before, describe, test } from 'node:test';
import { hashToken } from '../src/auth.js';
import { createKeyService, keyLimits } from '../src/mcp/keys.js';
import { createMemoryConnectStore } from '../src/mcp/memory-store.js';
import { tools } from '../src/mcp/toolbox.js';
import { connectFixture } from './support/connect-fixture.js';

const hello = JSON.stringify({
  jsonrpc: '2.0',
  id: 1,
  method: 'initialize',
  params: {
    protocolVersion: '2025-06-18',
    capabilities: {},
    clientInfo: { name: 'raw', version: '1' },
  },
});
const headers = (key) => ({
  'Content-Type': 'application/json',
  Accept: 'application/json, text/event-stream',
  ...(key ? { Authorization: `Bearer ${key}` } : {}),
});

describe('AI connection', () => {
  let app;
  before(async () => (app = await connectFixture()));
  after(() => app.close());
  const post = (init, path = '/api/mcp') =>
    fetch(`${app.url}${path}`, { method: 'POST', body: hello, ...init });

  test('newest and older AI apps connect with the same key', async () => {
    const { key } = await app.newKey();
    const versions = [];
    for (const protocol of ['auto', 'legacy']) {
      const client = await app.open(key, { protocol });
      versions.push(client.getNegotiatedProtocolVersion());
      assert.match(client.getInstructions(), /life tracker/);
      assert.equal((await client.listTools()).tools.length, tools.length);
    }
    assert.deepEqual(versions, ['2026-07-28', '2025-11-25']);
  });

  test('a key is shown once, stored only as a hash and listed without it', async () => {
    const { key, item } = await app.newKey(0, 'add', { name: 'My laptop' });
    assert.match(key, /^lifeos_[A-Za-z0-9_-]{43}$/);
    assert.equal(item.hint, key.slice(-4));
    const stored = app.connect._keys.get(item.id);
    assert.equal(stored.keyHash, hashToken(key));
    assert.ok(!JSON.stringify(stored).includes(key));
    const view = (await app.site(0, 'get', '/connect').expect(200)).body;
    assert.equal(view.address, 'https://api.example.com/api/mcp');
    assert.ok(!JSON.stringify(view).includes(stored.keyHash));
    assert.ok(!JSON.stringify(view).includes(key));
    assert.deepEqual(
      view.keys
        .filter((row) => row.id === item.id)
        .map((row) => [row.name, row.access, row.lastUsedAt]),
      [['My laptop', 'add', null]],
    );
  });

  test('no key, a wrong key, a website sign-in and a cookie are all refused', async () => {
    const attempts = [
      {},
      { headers: headers(`lifeos_${'x'.repeat(43)}`) },
      { headers: headers(app.tokens[0]) },
      {
        headers: { ...headers(), Cookie: `lifeos_session=${app.tokens[0]}` },
      },
    ];
    for (const init of attempts) {
      const response = await post({ headers: headers(), ...init });
      assert.equal(response.status, 401);
      // It also says where an app without a key can sign in (mcp-oauth.test.js).
      assert.match(
        response.headers.get('www-authenticate'),
        /^Bearer realm="LifeOS",.* resource_metadata="https:\/\/api\.example\.com\//,
      );
      assert.equal((await response.json()).error, 'invalid_key');
    }
  });

  test('an AI key opens nothing else: not the data, not the settings', async () => {
    const { key } = await app.newKey();
    for (const path of [
      '/api/workspaces',
      '/api/money/overview',
      '/api/auth/me',
      '/api/connect',
    ])
      assert.equal(
        (await fetch(app.url + path, { headers: headers(key) })).status,
        401,
        path,
      );
  });

  test('switching a key off stops it at once, and only its owner can', async () => {
    const { key, item } = await app.newKey(0);
    assert.equal((await post({ headers: headers(key) })).status, 200);
    await app.site(1, 'delete', `/connect/keys/${item.id}`).expect(404);
    assert.equal((await post({ headers: headers(key) })).status, 200);
    await app.site(0, 'delete', `/connect/keys/${item.id}`).expect(204);
    assert.equal((await post({ headers: headers(key) })).status, 401);
    await app.site(0, 'delete', '/connect/keys/not-an-id').expect(400);
  });

  test('other websites are refused, Claude and our own are not', async () => {
    const { key } = await app.newKey();
    const from = async (origin) =>
      (await post({ headers: { ...headers(key), Origin: origin } })).status;
    assert.equal(await from('https://evil.example'), 403);
    assert.equal(await from('null'), 403);
    assert.equal(await from('https://claude.ai'), 200);
    assert.equal(await from('http://localhost:5173'), 200);
  });

  test('bad requests get clear answers', async () => {
    const { key } = await app.newKey();
    const status = async (init) =>
      (await post({ headers: headers(key), ...init })).status;
    assert.equal(await status({ body: 'hello' }), 400);
    assert.equal(await status({ body: 'x'.repeat(300 * 1024) }), 413);
    for (const method of ['GET', 'DELETE'])
      assert.equal(
        (await fetch(`${app.url}/api/mcp`, { method, headers: headers(key) }))
          .status,
        405,
      );
  });

  test('the settings routes need the normal sign-in and check what is sent', async () => {
    assert.equal((await fetch(`${app.url}/api/connect`)).status, 401);
    const create = (body) => app.site(0, 'post', '/connect/keys', body);
    await create({ name: '  ', access: 'read' }).expect(400);
    await create({ name: 'x', access: 'delete' }).expect(400);
    await create({ name: 'x', access: 'read', admin: true }).expect(400);
  });
});

describe('what each kind of key can do', () => {
  let app;
  before(async () => (app = await connectFixture()));
  after(() => app.close());

  for (const [access, levels] of [
    ['read', ['read']],
    ['add', ['read', 'add']],
    ['edit', ['read', 'add', 'edit']],
  ])
    test(`a "${access}" key sees only its own tools and is told so`, async () => {
      const ai = await app.ai(0, access);
      const listed = (await ai.client.listTools()).tools;
      assert.deepEqual(
        listed.map((tool) => tool.name).sort(),
        tools
          .filter((tool) => levels.includes(tool.access))
          .map((tool) => tool.name)
          .sort(),
      );
      assert.match(
        ai.client.getInstructions(),
        {
          read: /can only read/,
          add: /read and add, but not change/,
          edit: /read, add and change/,
        }[access],
      );
      for (const tool of tools.filter((item) => !levels.includes(item.access)))
        await assert.rejects(
          ai.client.callTool({ name: tool.name, arguments: {} }),
          /not found/i,
          tool.name,
        );
    });

  test('every tool says honestly whether it reads, adds or changes', async () => {
    const ai = await app.ai();
    for (const tool of (await ai.client.listTools()).tools) {
      const { access } = tools.find((item) => item.name === tool.name);
      assert.ok(tool.title && tool.description.length > 20, tool.name);
      assert.match(tool.name, /^[a-z_]{3,64}$/);
      assert.equal(tool.annotations.readOnlyHint, access === 'read');
      assert.equal(
        tool.annotations.destructiveHint,
        access === 'edit' || tool.name === 'undo_add',
        tool.name,
      );
    }
  });
});

test('keys: ten for each person, alive while used, gone after 90 quiet days or with the account', async () => {
  const store = createMemoryConnectStore();
  const people = new Set(['me', 'you']);
  let at = new Date('2026-12-24T06:00:00Z');
  const later = (days) => (at = new Date(at.getTime() + days * 86400000));
  const keys = createKeyService({
    store,
    users: { findById: async (id) => people.has(id) && { _id: id } },
    now: () => at,
  });
  const values = { name: 'AI', access: 'read', timeZone: 'Mars/Base' };
  const { key, item } = await keys.create('me', values);
  assert.equal((await keys.authenticate(key)).timeZone, 'Asia/Kolkata');

  // Used once more on day 80, so it still works on day 160, and is gone 90 days after that.
  later(80);
  assert.ok(await keys.authenticate(key));
  later(80);
  const used = await keys.authenticate(key);
  assert.equal(used.id, item.id);
  later(keyLimits.idleDays);
  assert.equal(await keys.authenticate(key), null);
  assert.deepEqual(await keys.list('me'), []);

  for (let count = 0; count < keyLimits.perUser; count++)
    await keys.create('me', values);
  await assert.rejects(
    keys.create('me', values),
    /already have 10 connected apps/,
  );
  const yours = await keys.create('you', values);
  people.delete('you');
  assert.equal(await keys.authenticate(yours.key), null);
});

test('keys: the limit holds for requests at the same moment, and a finished demo stops its key', async () => {
  const demo = { _id: 'demo', demoExpiresAt: new Date('2026-12-24T07:00:00Z') };
  let at = new Date('2026-12-24T06:00:00Z');
  const keys = createKeyService({
    store: createMemoryConnectStore(),
    users: { findById: async () => demo },
    now: () => at,
  });
  const values = { name: 'AI', access: 'edit' };
  const asked = await Promise.allSettled(
    Array.from({ length: keyLimits.perUser + 5 }, () =>
      keys.create('demo', values),
    ),
  );
  const made = asked.filter((row) => row.status === 'fulfilled');
  assert.equal(made.length, keyLimits.perUser);
  const { key } = made[0].value;
  const row = await keys.authenticate(key);
  assert.equal(await keys.stillWorks(row), true);
  at = demo.demoExpiresAt;
  assert.equal(await keys.authenticate(key), null);
  assert.equal(await keys.stillWorks(row), false);
});

test('many calls in one request still count one by one, over all keys of a person', async () => {
  const app = await connectFixture();
  try {
    const ask = async (ai, count) =>
      (
        await Promise.all(
          Array.from({ length: count }, () =>
            ai.client.callTool({ name: 'list_routines', arguments: {} }),
          ),
        )
      ).filter((result) => result.isError).length;
    const first = await app.ai();
    const second = await app.ai();
    const other = await app.ai(1);
    const refused = (await ask(first, 70)) + (await ask(second, 70));
    // A new minute can start in between, never more than once.
    assert.ok(refused === 20 || refused < 20);
    if (new Date().getSeconds() > 5) assert.equal(refused, 20);
    assert.equal(await ask(other, 1), 0);
  } finally {
    await app.close();
  }
});

test('no line is kept open for an AI app', async () => {
  const app = await connectFixture();
  try {
    const { key } = await app.newKey();
    const client = await app.open(key);
    await assert.rejects(
      client.listen({ toolsListChanged: true }, { timeout: 3000 }),
      /limit reached/i,
    );
    assert.ok((await client.listTools()).tools.length);
  } finally {
    await app.close();
  }
});

test('too many wrong keys from one network are slowed down, a working key is not', async () => {
  const app = await connectFixture();
  try {
    const { key } = await app.newKey();
    const send = async (value) =>
      (
        await fetch(`${app.url}/api/mcp`, {
          method: 'POST',
          body: hello,
          headers: headers(value),
        })
      ).status;
    for (let count = 0; count < 40; count++)
      assert.equal(await send(key), 200, `call ${count}`);
    const wrong = [];
    for (let count = 0; count < 32; count++)
      wrong.push(await send(`lifeos_${String(count).padStart(43, 'x')}`));
    assert.deepEqual(
      [wrong.slice(0, 30).every((status) => status === 401), wrong.at(-1)],
      [true, 429],
    );
    assert.equal(await send(key), 200);
  } finally {
    await app.close();
  }
});

test('one key can send 120 requests a minute', async () => {
  const app = await connectFixture();
  try {
    const { key } = await app.newKey();
    const other = (await app.newKey()).key;
    const send = async (value) =>
      (
        await fetch(`${app.url}/api/mcp`, {
          method: 'GET',
          headers: headers(value),
        })
      ).status;
    for (let count = 0; count < 120; count++)
      assert.equal(await send(key), 405);
    assert.equal(await send(key), 429);
    assert.equal(await send(other), 405);
  } finally {
    await app.close();
  }
});

test('a server without this feature says so', async () => {
  const app = await connectFixture({ without: ['connect'] });
  try {
    await app.site(0, 'get', '/connect').expect(503);
    const response = await fetch(`${app.url}/api/mcp`, {
      method: 'POST',
      body: hello,
      headers: headers('lifeos_x'),
    });
    assert.equal(response.status, 503);
  } finally {
    await app.close();
  }
});
