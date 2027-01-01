import { once } from 'node:events';
import { createServer } from 'node:http';
import request from 'supertest';
import {
  Client,
  StreamableHTTPClientTransport,
} from '@modelcontextprotocol/client';
import { createApp } from '../../src/app.js';
import { hashToken } from '../../src/auth.js';
import { createMemoryGymStore } from '../../src/gym/memory-store.js';
import { createMemoryConnectStore } from '../../src/mcp/memory-store.js';
import { createMemoryOAuthStore } from '../../src/mcp/oauth-memory.js';
import { createMemoryMoneyStore } from '../../src/money/memory-store.js';
import { createMemoryMoneyRecords } from '../../src/money/records-memory.js';
import { createSwitchStore } from '../../src/money/store-switch.js';
import { localParts } from '../../src/money/tz.js';
import { categoryChanges } from './money-fixture.js';

/** Notes, workouts and routines in memory, newest first like the real store. */
function memoryWorkspaces() {
  const rows = [];
  let counter = 0;
  const out = (row) => {
    if (!row) return null;
    const copy = structuredClone(row);
    delete copy.userId;
    delete copy.collection;
    return copy;
  };
  const own = (collection, userId) =>
    rows.filter(
      (row) => row.collection === collection && row.userId === userId,
    );
  const get = (collection, userId, id) =>
    own(collection, userId).find((row) => row.id === id);
  return {
    _rows: rows,
    list: async (collection, userId) =>
      own(collection, userId).toReversed().map(out),
    find: async (collection, userId, id) => out(get(collection, userId, id)),
    async create(collection, userId, values) {
      const row = {
        ...(collection === 'routines' ? { completedDates: [] } : {}),
        ...values,
        // Real ids never repeat between collections: start unlike the money store's.
        id: `a${(++counter).toString(16).padStart(23, '0')}`,
        collection,
        userId,
      };
      rows.push(row);
      return out(row);
    },
    async update(collection, userId, id, values) {
      const row = get(collection, userId, id);
      return row ? out(Object.assign(row, values)) : null;
    },
    async checkRoutine(userId, id, date, completed) {
      const row = get('routines', userId, id);
      if (!row) return null;
      row.completedDates = row.completedDates.filter((day) => day !== date);
      if (completed) row.completedDates.push(date);
      return out(row);
    },
    async remove(collection, userId, id) {
      const index = rows.indexOf(get(collection, userId, id));
      return index >= 0 && Boolean(rows.splice(index, 1));
    },
  };
}

/** The day in India, which is what a key without another time zone uses. */
export const today = () => localParts(Date.now()).date;
export const dayBack = (days) => localParts(Date.now() - days * 86400000).date;

/**
 * A running server with two signed-in people and nothing saved, plus real AI clients.
 * `linked: true` puts both people's Money in the phone's records (docs/MONEY_SYNC.md).
 */
export async function connectFixture({
  linked = false,
  without = [],
  ownAddress = false,
} = {}) {
  const connect = createMemoryConnectStore();
  const oauthStore = createMemoryOAuthStore();
  const workspaces = memoryWorkspaces();
  const gym = createMemoryGymStore();
  const baseMoney = createMemoryMoneyStore();
  const moneyRecords = createMemoryMoneyRecords();
  const money = createSwitchStore({ base: baseMoney, records: moneyRecords });
  const tokens = ['a'.repeat(43), 'b'.repeat(43)];
  const owners = [
    { _id: 'owner-1', name: 'First', email: 'first@example.com' },
    { _id: 'owner-2', name: 'Second', email: 'second@example.com' },
  ];
  if (linked)
    for (const owner of owners) {
      await baseMoney.setStoreMode(owner._id, 'records');
      await moneyRecords.apply(owner._id, categoryChanges(), {
        fromPhone: true,
      });
    }
  const parts = { workspaces, money, gym, connect, oauthStore };
  for (const name of without) delete parts[name];
  /** Waits here when a test sets it, like a slow database. */
  const slow = { deletion: null, deletionStarted: () => {} };
  // Started first, because apps that sign in must be told the server's real address.
  const server = createServer((req, res) => app(req, res));
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  const url = `http://127.0.0.1:${server.address().port}`;
  const app = createApp({
    config: {
      webOrigins: ['http://localhost:5173'],
      sessionDays: 7,
      production: false,
      cookieSameSite: 'lax',
      trustProxyHops: 0,
      publicUrl: ownAddress ? url : 'https://api.example.com',
    },
    users: { findById: async (id) => owners.find((owner) => owner._id === id) },
    sessions: {
      findActive: async (hash) => {
        const index = tokens.findIndex((token) => hashToken(token) === hash);
        return index < 0
          ? null
          : {
              userId: owners[index]._id,
              expiresAt: new Date(Date.now() + 60000),
            };
      },
    },
    verifyGoogle: async () => {},
    deleteAccountData: async (userId) => {
      slow.deletionStarted();
      await slow.deletion;
      for (const row of await connect.listKeys(userId, new Date()))
        await connect.removeKey(userId, row.id);
      owners.splice(
        owners.findIndex((owner) => owner._id === userId),
        1,
      );
    },
    ...parts,
  });
  const clients = [];

  /** The website, signed in as person 0 or 1. */
  const site = (person, method, path, body) => {
    const agent = request(server);
    const call = agent[method](`/api${path}`)
      .set('X-Client-Type', 'mobile')
      .set('Authorization', `Bearer ${tokens[person]}`);
    return body === undefined ? call : call.send(body);
  };
  const newKey = async (person = 0, access = 'edit', extra = {}) =>
    (
      await site(person, 'post', '/connect/keys', {
        name: 'Test AI',
        access,
        ...extra,
      }).expect(201)
    ).body;
  /** A real AI client. `protocol`: 'auto' (newest) or 'legacy' (what older apps speak). */
  async function open(key, { protocol = 'auto' } = {}) {
    const client = new Client(
      { name: 'test-ai', version: '1.0.0' },
      { versionNegotiation: { mode: protocol } },
    );
    await client.connect(
      new StreamableHTTPClientTransport(new URL(`${url}/api/mcp`), {
        requestInit: { headers: { Authorization: `Bearer ${key}` } },
      }),
    );
    clients.push(client);
    return client;
  }
  /** `ai(tool, args)` → the parsed answer; `ai.fails(tool, args)` → the words of a refusal. */
  async function ai(person = 0, access = 'edit', options = {}) {
    const { key } = await newKey(person, access, options.key);
    const client = await open(key, options);
    const call = async (name, args = {}) => {
      const result = await client.callTool({ name, arguments: args });
      const text = result.content[0].text;
      if (result.isError) throw new Error(`${name}: ${text}`);
      return JSON.parse(text);
    };
    call.fails = async (name, args = {}) => {
      const result = await client.callTool({ name, arguments: args });
      if (!result.isError)
        throw new Error(
          `${name} should have been refused, got ${result.content[0].text}`,
        );
      return result.content[0].text;
    };
    call.client = client;
    call.key = key;
    return call;
  }
  return {
    url,
    app,
    server,
    site,
    newKey,
    open,
    ai,
    connect,
    oauthStore,
    workspaces,
    money,
    moneyRecords,
    gym,
    tokens,
    owners,
    slow,
    async close() {
      await Promise.all(clients.map((client) => client.close()));
      server.closeAllConnections();
      server.close();
    },
  };
}
