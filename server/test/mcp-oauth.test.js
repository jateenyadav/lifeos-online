/**
 * "Sign in with LifeOS" for AI apps such as Meta Muse (docs/CONNECT_AI.md, mcp/oauth.js). The
 * official MCP client goes through the whole sign-in by itself, as Muse does.
 */
import assert from 'node:assert/strict';
import { createHash, randomBytes } from 'node:crypto';
import { after, before, describe, test } from 'node:test';
import {
  Client,
  StreamableHTTPClientTransport,
} from '@modelcontextprotocol/client';
import { createMemoryConnectStore } from '../src/mcp/memory-store.js';
import { createKeyService } from '../src/mcp/keys.js';
import { createMemoryOAuthStore } from '../src/mcp/oauth-memory.js';
import {
  createOAuth,
  createRedirectRules,
  oauthTimes,
} from '../src/mcp/oauth.js';
import { hashToken } from '../src/auth.js';
import { connectFixture } from './support/connect-fixture.js';

const muse = 'https://agent.meta.ai/api/hatch/oauth/callback';
const pkce = () => {
  const verifier = randomBytes(32).toString('base64url');
  return {
    verifier,
    challenge: createHash('sha256').update(verifier).digest('base64url'),
  };
};

describe('an AI app signs in', () => {
  let app;
  before(async () => {
    app = await connectFixture({ linked: true, ownAddress: true });
  });
  after(() => app.close());

  const register = async (extra = {}) => {
    const response = await fetch(`${app.url}/oauth/register`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        client_name: 'Muse',
        redirect_uris: [muse],
        ...extra,
      }),
    });
    return { status: response.status, body: await response.json() };
  };
  const authorize = (values) =>
    fetch(`${app.url}/oauth/authorize?${new URLSearchParams(values)}`, {
      redirect: 'manual',
    });
  const token = async (values, headers = {}) => {
    const response = await fetch(`${app.url}/oauth/token`, {
      method: 'POST',
      headers,
      body: new URLSearchParams(values),
    });
    return { status: response.status, body: await response.json() };
  };
  const mcp = (accessToken) =>
    fetch(`${app.url}/api/mcp`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Accept: 'application/json, text/event-stream',
        ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
      },
      body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'tools/list' }),
    });
  /** From "connect" to the code, with person 0 pressing Allow. */
  const allow = async ({ client, access = 'add', person = 0 } = {}) => {
    const { verifier, challenge } = pkce();
    const made = client ?? (await register()).body;
    const sent = await authorize({
      client_id: made.client_id,
      redirect_uri: muse,
      response_type: 'code',
      code_challenge: challenge,
      code_challenge_method: 'S256',
      state: 'muse-state',
    });
    const page = new URL(sent.headers.get('location'));
    const request = page.searchParams.get('connect');
    const { body } = await app
      .site(person, 'post', `/connect/requests/${request}`, {
        allow: true,
        access,
      })
      .expect(200);
    const back = new URL(body.redirectTo);
    return { client: made, page, request, back, verifier };
  };
  const signIn = async (options) => {
    const step = await allow(options);
    const values = {
      grant_type: 'authorization_code',
      code: step.back.searchParams.get('code'),
      code_verifier: step.verifier,
      redirect_uri: muse,
      client_id: step.client.client_id,
    };
    return { ...step, values, tokens: (await token(values)).body };
  };

  test('the official client finds everything, signs in and uses the tools', async () => {
    const saved = {};
    const provider = {
      redirectUrl: muse,
      clientMetadata: { client_name: 'Muse', redirect_uris: [muse] },
      state: () => 'state-1',
      clientInformation: () => saved.client,
      saveClientInformation: (value) => void (saved.client = value),
      tokens: () => saved.tokens,
      saveTokens: (value) => void (saved.tokens = value),
      saveCodeVerifier: (value) => void (saved.verifier = value),
      codeVerifier: () => saved.verifier,
      redirectToAuthorization: (url) => void (saved.url = url),
    };
    const open = () => {
      const client = new Client({ name: 'muse', version: '1.0.0' });
      const transport = new StreamableHTTPClientTransport(
        new URL(`${app.url}/api/mcp`),
        { authProvider: provider },
      );
      return { client, transport };
    };
    const first = open();
    await assert.rejects(first.client.connect(first.transport));
    // The person lands on the website and presses Allow.
    const page = await fetch(saved.url, { redirect: 'manual' });
    const website = new URL(page.headers.get('location'));
    assert.equal(website.origin, 'http://localhost:5173');
    const id = website.searchParams.get('connect');
    const shown = await app
      .site(0, 'get', `/connect/requests/${id}`)
      .expect(200);
    assert.deepEqual(shown.body, { name: 'Muse', host: 'agent.meta.ai' });
    const { body } = await app
      .site(0, 'post', `/connect/requests/${id}`, {
        allow: true,
        access: 'add',
      })
      .expect(200);
    const back = new URL(body.redirectTo);
    assert.equal(back.origin + back.pathname, muse);
    assert.equal(back.searchParams.get('state'), 'state-1');
    await first.transport.finishAuth(back.searchParams);

    const second = open();
    await second.client.connect(second.transport);
    const { tools } = await second.client.listTools();
    const names = tools.map((tool) => tool.name);
    assert.ok(names.includes('import_payments'));
    assert.ok(!names.includes('update_note'), 'only what was allowed');
    const added = await second.client.callTool({
      name: 'add_note',
      arguments: { title: 'From Muse' },
    });
    assert.ok(!added.isError);
    await second.client.close();
    // It is listed in Settings like every other connection.
    const view = (await app.site(0, 'get', '/connect').expect(200)).body;
    assert.equal(view.keys[0].name, 'Muse');
    assert.equal(view.keys[0].access, 'add');
    assert.equal(view.changes[0].app, 'Muse');
  });

  test('a request without a token says where to sign in', async () => {
    const response = await mcp();
    assert.equal(response.status, 401);
    const where = response.headers
      .get('www-authenticate')
      .match(/resource_metadata="([^"]+)"/)[1];
    const resource = await (await fetch(where)).json();
    assert.equal(resource.resource, `${app.url}/api/mcp`);
    const server = await (
      await fetch(
        `${resource.authorization_servers[0]}/.well-known/oauth-authorization-server`,
      )
    ).json();
    assert.deepEqual(server.code_challenge_methods_supported, ['S256']);
    assert.ok(server.registration_endpoint);
  });

  test('unknown addresses cannot register as an AI app', async () => {
    for (const uri of [
      'https://evil.example/callback',
      'https://agent.meta.ai.evil.example/x',
      'https://evilmeta.ai/x',
      'http://agent.meta.ai/x',
      'https://user@agent.meta.ai/x',
      'javascript:alert(1)',
    ]) {
      const { status, body } = await register({ redirect_uris: [uri] });
      assert.equal(status, 400, uri);
      assert.equal(body.error, 'invalid_redirect_uri');
    }
    const more = createRedirectRules(['example.org']);
    assert.ok(more.allowed('https://app.example.org/back'));
    assert.ok(
      more.matches(['http://localhost:1/cb'], 'http://localhost:54321/cb'),
    );
    assert.ok(!more.matches([muse], `${muse}/other`));
  });

  test('a wrong return address never gets a code, and never a redirect', async () => {
    const { body: client } = await register();
    const { challenge } = pkce();
    const values = {
      client_id: client.client_id,
      redirect_uri: 'https://agent.meta.ai/somewhere-else',
      response_type: 'code',
      code_challenge: challenge,
      code_challenge_method: 'S256',
    };
    assert.equal((await authorize(values)).status, 400);
    assert.equal(
      (await authorize({ ...values, client_id: 'nobody' })).status,
      400,
    );
    // Without PKCE the app is told so at its own address.
    const plain = await authorize({
      ...values,
      redirect_uri: muse,
      code_challenge_method: 'plain',
      state: 's',
    });
    const back = new URL(plain.headers.get('location'));
    assert.equal(back.searchParams.get('error'), 'invalid_request');
    assert.equal(back.searchParams.get('state'), 's');
    const other = await authorize({
      ...values,
      redirect_uri: muse,
      resource: 'https://other.example/mcp',
    });
    assert.match(other.headers.get('location'), /error=invalid_target/);
  });

  test('Allow needs a sign-in, works once, and No sends the app a no', async () => {
    const step = await allow();
    await fetch(`${app.url}/api/connect/requests/${step.request}`).then(
      (response) => assert.equal(response.status, 401),
    );
    await app
      .site(0, 'post', `/connect/requests/${step.request}`, {
        allow: true,
        access: 'edit',
      })
      .expect(404);
    const { body: client } = await register();
    const sent = await authorize({
      client_id: client.client_id,
      redirect_uri: muse,
      response_type: 'code',
      code_challenge: pkce().challenge,
      code_challenge_method: 'S256',
    });
    const id = new URL(sent.headers.get('location')).searchParams.get(
      'connect',
    );
    const { body } = await app
      .site(0, 'post', `/connect/requests/${id}`, { allow: false })
      .expect(200);
    assert.match(body.redirectTo, /error=access_denied/);
    assert.doesNotMatch(body.redirectTo, /[?&]code=/);
  });

  test('a code works once, only for its app and its PKCE secret', async () => {
    const step = await allow();
    const values = {
      grant_type: 'authorization_code',
      code: step.back.searchParams.get('code'),
      code_verifier: pkce().verifier,
      redirect_uri: muse,
      client_id: step.client.client_id,
    };
    assert.equal((await token(values)).body.error, 'invalid_grant');
    // One wrong try burns it.
    assert.equal(
      (await token({ ...values, code_verifier: step.verifier })).body.error,
      'invalid_grant',
    );
    const good = await signIn();
    assert.equal((await mcp(good.tokens.access_token)).status, 200);
    // The same code again: somebody copied it, so the connection ends.
    assert.equal((await token(good.values)).body.error, 'invalid_grant');
    assert.equal((await mcp(good.tokens.access_token)).status, 401);
  });

  test('apps that ask for a secret get one and must use it', async () => {
    const { body: client } = await register({
      token_endpoint_auth_method: 'client_secret_basic',
    });
    assert.ok(client.client_secret);
    const step = await allow({ client });
    const values = {
      grant_type: 'authorization_code',
      code: step.back.searchParams.get('code'),
      code_verifier: step.verifier,
      redirect_uri: muse,
    };
    const basic = (secret) => ({
      Authorization: `Basic ${Buffer.from(`${client.client_id}:${secret}`).toString('base64')}`,
    });
    const wrong = await token(values, basic('wrong'));
    assert.equal(wrong.status, 401);
    assert.equal(wrong.body.error, 'invalid_client');
    assert.equal(
      (await token(values, basic(client.client_secret))).status,
      200,
    );
  });

  test('renewing: a lost answer never disconnects, an old copy does', async () => {
    const { client, tokens } = await signIn();
    const renew = (refresh) =>
      token({
        grant_type: 'refresh_token',
        refresh_token: refresh,
        client_id: client.client_id,
      });
    // The answer to the first try is lost, so the app asks again with the same token.
    assert.equal((await renew(tokens.refresh_token)).status, 200);
    const again = await renew(tokens.refresh_token);
    assert.equal(again.status, 200);
    assert.equal((await mcp(again.body.access_token)).status, 200);
    // Now the new pair is in use. Much later, the old one is a stolen copy.
    const old = app.oauthStore._grants.get(hashToken(tokens.refresh_token));
    assert.ok(old.usedAt);
    old.usedAt = new Date(Date.now() - oauthTimes.grace - 1000);
    assert.equal(
      (await renew(tokens.refresh_token)).body.error,
      'invalid_grant',
    );
    assert.equal((await mcp(again.body.access_token)).status, 401);
  });

  test('Switch off in Settings ends the tokens at once, other people cannot', async () => {
    const { client, tokens } = await signIn({ person: 1 });
    const { keys } = (await app.site(1, 'get', '/connect').expect(200)).body;
    await app.site(0, 'delete', `/connect/keys/${keys[0].id}`).expect(404);
    assert.equal((await mcp(tokens.access_token)).status, 200);
    await app.site(1, 'delete', `/connect/keys/${keys[0].id}`).expect(204);
    assert.equal((await mcp(tokens.access_token)).status, 401);
    const renewed = await token({
      grant_type: 'refresh_token',
      refresh_token: tokens.refresh_token,
      client_id: client.client_id,
    });
    assert.equal(renewed.body.error, 'invalid_grant');
  });

  test('a token opens only the AI address, and is stored only as a fingerprint', async () => {
    const { tokens } = await signIn();
    const response = await fetch(`${app.url}/api/workspaces`, {
      headers: { Authorization: `Bearer ${tokens.access_token}` },
    });
    assert.equal(response.status, 401);
    // A refresh token is not an access token.
    assert.equal((await mcp(tokens.refresh_token)).status, 401);
    const stored = JSON.stringify([...app.oauthStore._grants.values()]);
    assert.ok(!stored.includes(tokens.access_token));
    assert.ok(!stored.includes(tokens.refresh_token));
  });
});

test('a connection used every day lasts; a quiet one ends after 90 days', async () => {
  let at = Date.parse('2027-01-01T06:00:00Z');
  const now = () => new Date(at);
  const keys = createKeyService({
    store: createMemoryConnectStore(),
    users: { findById: async () => ({ _id: 'u' }) },
    now,
  });
  const store = createMemoryOAuthStore();
  const oauth = createOAuth({
    store,
    keys,
    publicUrl: 'https://api.example.com',
    website: 'https://app.example.com',
    now,
  });
  const key = await keys.createForApp('u', { name: 'Muse', access: 'add' });
  const access = `lifeos_at_${'a'.repeat(43)}`;
  const give = () =>
    store.addGrant({
      type: 'access',
      hash: hashToken(access),
      clientId: 'c',
      userId: 'u',
      keyId: key.id,
      expiresAt: new Date(at + oauthTimes.access),
    });
  for (let day = 0; day < 200; day += 1) {
    await give();
    assert.ok(await oauth.keyOf(access), `day ${day}`);
    at += 86400000;
    assert.equal(await oauth.keyOf(access), null, 'an hour is over');
  }
  at += 91 * 86400000;
  await give();
  assert.equal(await oauth.keyOf(access), null);
});
