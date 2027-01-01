/**
 * "Sign in with LifeOS" for AI apps that do not take a key, such as Meta Muse and Claude
 * (docs/CONNECT_AI.md). This is OAuth 2.1 as MCP asks for it:
 *
 *   1. The app asks /api/mcp without a token and is pointed to the addresses below.
 *   2. It introduces itself at /oauth/register (RFC 7591) and sends the person to /oauth/authorize.
 *   3. The website shows who is asking. The person signs in, picks what it may do, presses Allow.
 *   4. The app swaps the one-time code for tokens at /oauth/token (PKCE S256 is required).
 *
 * What the person allowed is a normal AI key row (keys.js): it is listed in Settings, has one of
 * the same three levels, and switching it off ends its tokens at once.
 */
import express, { Router } from 'express';
import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import { ipKeyGenerator, rateLimit } from 'express-rate-limit';
import { z } from 'zod';
import { ApiError, hashToken } from '../auth.js';
import { accessLevels } from './keys.js';

const MINUTE = 60000;
const DAY = 86400000;
export const oauthTimes = {
  client: DAY, // an app nobody allowed is forgotten after a day
  allowedClient: 400 * DAY,
  request: 15 * MINUTE, // time to sign in and press Allow
  code: 5 * MINUTE,
  access: 60 * MINUTE,
  refresh: 90 * DAY, // starts again with each renewal
  grace: 2 * MINUTE, // an app that renews twice at the same moment keeps working
};
/**
 * Where a code may be sent: the apps' own web addresses (and their subdomains), or this computer.
 * Without this list anyone could register as "Muse" with their own address and collect codes.
 */
const appHosts = [
  'meta.ai',
  'muse.ai',
  'claude.ai',
  'claude.com',
  'chatgpt.com',
];
const loopback = new Set(['localhost', '127.0.0.1', '[::1]']);

const random = () => randomBytes(32).toString('base64url');
const tokenPattern = /^lifeos_(at|rt)_[A-Za-z0-9_-]{43}$/;
export const isAccessToken = (value) =>
  tokenPattern.test(value ?? '') && value.startsWith('lifeos_at_');
const same = (a, b) => {
  const [x, y] = [Buffer.from(String(a)), Buffer.from(String(b))];
  return x.length === y.length && timingSafeEqual(x, y);
};
const parsed = (value) => {
  try {
    return new URL(value);
  } catch {
    return null;
  }
};

export function createRedirectRules(extraHosts = []) {
  const hosts = [...appHosts, ...extraHosts];
  return {
    allowed(value) {
      const url = parsed(value);
      if (!url || url.hash || url.username || url.password) return false;
      if (loopback.has(url.hostname)) return url.protocol === 'http:';
      return (
        url.protocol === 'https:' &&
        !url.port &&
        hosts.some(
          (host) => url.hostname === host || url.hostname.endsWith(`.${host}`),
        )
      );
    },
    /** Exactly the registered address. On this computer the port may differ (RFC 8252). */
    matches(registered, value) {
      if (registered.includes(value)) return true;
      const url = parsed(value);
      if (!url || !loopback.has(url.hostname)) return false;
      url.port = '';
      return registered.some((item) => {
        const own = parsed(item);
        if (!own || !loopback.has(own.hostname)) return false;
        own.port = '';
        return own.href === url.href;
      });
    },
  };
}

class OAuthError extends Error {
  constructor(code, message, status = 400) {
    super(message);
    this.code = code;
    this.status = status;
  }
}

const registerSchema = z.object({
  redirect_uris: z.array(z.string().max(2000)).min(1).max(10),
  client_name: z.string().trim().max(200).optional(),
  token_endpoint_auth_method: z.string().max(60).optional(),
});
const authMethods = ['none', 'client_secret_post', 'client_secret_basic'];
/** Any written form of our own address is fine; another server's is not (RFC 8707). */
const ours = (resource, publicUrl) =>
  !resource || parsed(resource)?.origin === publicUrl;

export function createOAuth({
  store,
  keys,
  publicUrl,
  website,
  extraHosts,
  now = () => new Date(),
}) {
  const rules = createRedirectRules(extraHosts);
  const later = (ms) => new Date(now().getTime() + ms);

  // ---------- what the addresses are ----------
  const resource = `${publicUrl}/api/mcp`;
  const resourceMetadata = {
    resource,
    resource_name: 'LifeOS',
    authorization_servers: [publicUrl],
    scopes_supported: accessLevels,
    bearer_methods_supported: ['header'],
  };
  const serverMetadata = {
    issuer: publicUrl,
    authorization_endpoint: `${publicUrl}/oauth/authorize`,
    token_endpoint: `${publicUrl}/oauth/token`,
    registration_endpoint: `${publicUrl}/oauth/register`,
    revocation_endpoint: `${publicUrl}/oauth/revoke`,
    scopes_supported: accessLevels,
    response_types_supported: ['code'],
    response_modes_supported: ['query'],
    grant_types_supported: ['authorization_code', 'refresh_token'],
    token_endpoint_auth_methods_supported: authMethods,
    revocation_endpoint_auth_methods_supported: authMethods,
    code_challenge_methods_supported: ['S256'],
    authorization_response_iss_parameter_supported: true,
  };

  // ---------- tokens ----------
  async function newTokens({ clientId, userId, keyId, replaces }) {
    const [access, refresh] = [
      `lifeos_at_${random()}`,
      `lifeos_rt_${random()}`,
    ];
    const shared = { clientId, userId, keyId, ...(replaces && { replaces }) };
    await store.addGrant({
      ...shared,
      type: 'refresh',
      hash: hashToken(refresh),
      expiresAt: later(oauthTimes.refresh),
    });
    await store.addGrant({
      ...shared,
      type: 'access',
      hash: hashToken(access),
      expiresAt: later(oauthTimes.access),
    });
    return { access, refresh };
  }
  /**
   * The old refresh token keeps working until the app shows it received the new pair. So a lost
   * answer (a sleeping server, a dropped line) never disconnects anyone.
   */
  async function received(grant) {
    if (!grant.replaces) return;
    const old = await store.findGrant('refresh', grant.replaces, now());
    if (old && !old.usedAt) await store.setGrant(old.hash, { usedAt: now() });
    await store.setGrant(grant.hash, { replaces: null });
  }

  /** The key row behind an access token, or null. Used by the MCP endpoint. */
  async function keyOf(token) {
    if (!isAccessToken(token)) return null;
    const grant = await store.findGrant('access', hashToken(token), now());
    if (!grant) return null;
    const key = await keys.authenticateId(grant.keyId);
    if (key) await received(grant);
    return key;
  }

  async function clientOf(request) {
    const basic = request
      .get('authorization')
      ?.match(/^Basic +([A-Za-z0-9+/=]+)$/i)?.[1];
    let { client_id: id, client_secret: secret } = request.body ?? {};
    if (basic) {
      const text = Buffer.from(basic, 'base64').toString('utf8');
      const colon = text.indexOf(':');
      try {
        id = decodeURIComponent(text.slice(0, colon));
        secret = decodeURIComponent(text.slice(colon + 1));
      } catch {
        id = undefined;
      }
    }
    const client =
      typeof id === 'string' ? await store.findClient(id, now()) : null;
    const known =
      client &&
      (client.authMethod === 'none' ||
        (typeof secret === 'string' &&
          same(hashToken(secret), client.secretHash)));
    if (!known)
      throw new OAuthError(
        'invalid_client',
        'LifeOS does not know this app. Connect it again.',
        401,
      );
    return client;
  }
  const answer = (tokens, access) => ({
    access_token: tokens.access,
    token_type: 'Bearer',
    expires_in: oauthTimes.access / 1000,
    refresh_token: tokens.refresh,
    scope: access,
  });

  async function swapCode(client, body) {
    const hash = hashToken(String(body.code ?? ''));
    const grant = await store.useGrant('code', hash, now());
    if (!grant) {
      // Used before: somebody may have copied it, so what it opened is closed again.
      const old = await store.findGrant('code', hash, now());
      if (old?.keyId) await disconnect(old.userId, old.keyId);
      throw new OAuthError(
        'invalid_grant',
        'This code was used or is too old.',
      );
    }
    const { redirectUri, challenge, access, name, timeZone } = grant.data;
    const verifier = String(body.code_verifier ?? '');
    const good =
      grant.clientId === client.clientId &&
      (body.redirect_uri === undefined || body.redirect_uri === redirectUri) &&
      /^[A-Za-z0-9\-._~]{43,128}$/.test(verifier) &&
      same(
        createHash('sha256').update(verifier).digest('base64url'),
        challenge,
      );
    if (!good)
      throw new OAuthError('invalid_grant', 'This code does not fit this app.');
    const key = await keys.createForApp(grant.userId, {
      name,
      access,
      timeZone,
    });
    await store.setGrant(hash, { keyId: key.id });
    await store.keepClient(client.clientId, later(oauthTimes.allowedClient));
    return answer(
      await newTokens({
        clientId: client.clientId,
        userId: grant.userId,
        keyId: key.id,
      }),
      access,
    );
  }

  async function renew(client, body) {
    const hash = hashToken(String(body.refresh_token ?? ''));
    const grant = await store.findGrant('refresh', hash, now());
    const gone = () =>
      new OAuthError(
        'invalid_grant',
        'This connection has ended. Connect LifeOS again.',
      );
    if (!grant || grant.clientId !== client.clientId) throw gone();
    if (
      grant.usedAt &&
      now() - new Date(grant.usedAt).getTime() > oauthTimes.grace
    ) {
      // Two holders of one token: end the connection, as OAuth 2.1 asks.
      await disconnect(grant.userId, grant.keyId);
      throw gone();
    }
    const key = await keys.authenticateId(grant.keyId);
    if (!key) throw gone();
    await received(grant);
    await store.keepClient(client.clientId, later(oauthTimes.allowedClient));
    return answer(
      await newTokens({
        clientId: client.clientId,
        userId: grant.userId,
        keyId: grant.keyId,
        replaces: hash,
      }),
      key.access,
    );
  }

  async function disconnect(userId, keyId) {
    await store.removeKeyGrants(keyId);
    await keys.remove(userId, keyId).catch((error) => {
      if (error.status !== 404) throw error;
    });
  }

  // ---------- the public addresses ----------
  const router = Router();
  const slow = (limit, minutes) =>
    rateLimit({
      windowMs: minutes * MINUTE,
      limit,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      keyGenerator: (request) => ipKeyGenerator(request.ip ?? ''),
      message: {
        error: 'temporarily_unavailable',
        error_description: 'Too many requests. Wait a minute and try again.',
      },
    });
  // These hold no secrets and no cookies, so a browser-based AI app may read them too.
  router.use(
    ['/.well-known', '/oauth/register', '/oauth/token', '/oauth/revoke'],
    (request, response, next) => {
      response.set({
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Headers':
          'Authorization, Content-Type, MCP-Protocol-Version',
        'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
        'Cross-Origin-Resource-Policy': 'cross-origin',
        'Cache-Control': 'no-store',
      });
      if (request.method === 'OPTIONS') return response.status(204).end();
      next();
    },
  );
  router.get(
    [
      '/.well-known/oauth-protected-resource',
      '/.well-known/oauth-protected-resource/api/mcp',
    ],
    (_request, response) => response.json(resourceMetadata),
  );
  router.get(
    [
      '/.well-known/oauth-authorization-server',
      '/.well-known/oauth-authorization-server/api/mcp',
    ],
    (_request, response) => response.json(serverMetadata),
  );

  router.post(
    '/oauth/register',
    slow(40, 10),
    express.json({ limit: '16kb' }),
    async (request, response) => {
      const values = registerSchema.safeParse(request.body);
      if (!values.success)
        throw new OAuthError(
          'invalid_client_metadata',
          'Send redirect_uris and a client_name.',
        );
      const { redirect_uris: uris } = values.data;
      const name = values.data.client_name?.slice(0, 60) || 'AI app';
      if (!uris.every(rules.allowed)) {
        // Only the host is logged, so a new address of a known app is easy to add.
        console.warn(
          `AI app with an unknown address: ${uris.map((uri) => parsed(uri)?.hostname ?? 'invalid').join(', ')}`,
        );
        throw new OAuthError(
          'invalid_redirect_uri',
          'LifeOS does not know this app’s address. Add its host to OAUTH_REDIRECT_HOSTS on the server.',
        );
      }
      const wanted = values.data.token_endpoint_auth_method ?? 'none';
      const method = authMethods.includes(wanted) ? wanted : 'none';
      const clientId = `lifeos_app_${random()}`;
      const secret = method === 'none' ? null : random();
      await store.createClient({
        clientId,
        name,
        redirectUris: uris,
        authMethod: method,
        ...(secret ? { secretHash: hashToken(secret) } : {}),
        expiresAt: later(oauthTimes.client),
      });
      response.status(201).json({
        client_id: clientId,
        client_id_issued_at: Math.floor(now().getTime() / 1000),
        ...(secret
          ? { client_secret: secret, client_secret_expires_at: 0 }
          : {}),
        client_name: name,
        redirect_uris: uris,
        grant_types: ['authorization_code', 'refresh_token'],
        response_types: ['code'],
        token_endpoint_auth_method: method,
      });
    },
  );

  router.get('/oauth/authorize', slow(60, 10), async (request, response) => {
    const q = Object.fromEntries(
      Object.entries(request.query).map(([name, value]) => [
        name,
        typeof value === 'string' ? value : undefined,
      ]),
    );
    response.set('Cache-Control', 'no-store');
    const client = q.client_id
      ? await store.findClient(q.client_id, now())
      : null;
    const only =
      client?.redirectUris.length === 1 ? client.redirectUris[0] : undefined;
    const redirectUri = q.redirect_uri ?? only;
    // Never send anyone to an address that was not registered.
    if (
      !client ||
      !redirectUri ||
      !rules.matches(client.redirectUris, redirectUri)
    )
      return response
        .status(400)
        .type('text/plain')
        .send(
          'LifeOS does not know this app, or the link is too old. Go back to the app and connect LifeOS again.',
        );
    const refuse = (error, description) =>
      response.redirect(
        back(redirectUri, {
          error,
          error_description: description,
          state: q.state,
        }),
      );
    if (q.response_type !== 'code')
      return refuse('unsupported_response_type', 'Use response_type=code.');
    if (
      q.code_challenge_method !== 'S256' ||
      !/^[A-Za-z0-9_-]{43}$/.test(q.code_challenge ?? '')
    )
      return refuse('invalid_request', 'PKCE with S256 is required.');
    if (!ours(q.resource, publicUrl))
      return refuse('invalid_target', 'This is not the address of LifeOS.');
    const id = random();
    await store.addGrant({
      type: 'request',
      hash: hashToken(id),
      clientId: client.clientId,
      data: {
        name: client.name,
        redirectUri,
        state: q.state,
        challenge: q.code_challenge,
      },
      expiresAt: later(oauthTimes.request),
    });
    response.redirect(`${website}/?connect=${id}`);
  });
  /** The app's own address with our answer added. */
  function back(redirectUri, values) {
    const url = new URL(redirectUri);
    for (const [name, value] of Object.entries({ ...values, iss: publicUrl }))
      if (value !== undefined) url.searchParams.set(name, value);
    return url.href;
  }

  router.post(
    '/oauth/token',
    slow(300, 5),
    express.urlencoded({ extended: false, limit: '16kb' }),
    express.json({ limit: '16kb' }),
    async (request, response) => {
      const body = request.body ?? {};
      const client = await clientOf(request);
      if (!ours(body.resource, publicUrl))
        throw new OAuthError(
          'invalid_target',
          'This is not the address of LifeOS.',
        );
      if (body.grant_type === 'authorization_code')
        return response.json(await swapCode(client, body));
      if (body.grant_type === 'refresh_token')
        return response.json(await renew(client, body));
      throw new OAuthError(
        'unsupported_grant_type',
        'Use authorization_code or refresh_token.',
      );
    },
  );
  router.post(
    '/oauth/revoke',
    slow(60, 5),
    express.urlencoded({ extended: false, limit: '16kb' }),
    async (request, response) => {
      const client = await clientOf(request);
      const hash = hashToken(String(request.body?.token ?? ''));
      const grant =
        (await store.findGrant('refresh', hash, now())) ??
        (await store.findGrant('access', hash, now()));
      if (grant?.clientId === client.clientId)
        await disconnect(grant.userId, grant.keyId);
      response.status(200).end(); // the same answer for unknown tokens (RFC 7009)
    },
  );
  router.use('/oauth', (error, _request, response, next) => {
    if (error instanceof OAuthError)
      return response
        .status(error.status)
        .json({ error: error.code, error_description: error.message });
    if (error instanceof ApiError)
      return response
        .status(400)
        .json({ error: 'invalid_grant', error_description: error.message });
    if (
      error.type?.startsWith('entity.') ||
      error.type === 'encoding.unsupported'
    )
      return response.status(400).json({
        error: 'invalid_request',
        error_description: 'The request could not be read.',
      });
    next(error);
  });

  // ---------- the Allow screen (called by connect-router.js, signed in) ----------
  const openRequest = async (id) => {
    const grant = await store.findGrant('request', hashToken(id), now());
    if (!grant || grant.usedAt)
      throw new ApiError(
        404,
        'This connect link is too old or was used already. Go back to the AI app and start again.',
      );
    return grant;
  };
  return {
    router,
    keyOf,
    metadataUrl: `${publicUrl}/.well-known/oauth-protected-resource/api/mcp`,
    forgetKey: (keyId) => store.removeKeyGrants(keyId),
    async describe(id) {
      const { data } = await openRequest(id);
      return { name: data.name, host: new URL(data.redirectUri).hostname };
    },
    /** Allow or refuse. Returns where the browser goes next: always back to the app. */
    async decide(userId, id, { allow, access, timeZone }) {
      const { data } = await openRequest(id);
      if (allow) await keys.checkRoom(userId);
      const grant = await store.useGrant('request', hashToken(id), now());
      if (!grant)
        throw new ApiError(409, 'This was answered already in another tab.');
      if (!allow)
        return back(data.redirectUri, {
          error: 'access_denied',
          error_description: 'The user did not allow it.',
          state: data.state,
        });
      const code = random();
      await store.addGrant({
        type: 'code',
        hash: hashToken(code),
        clientId: grant.clientId,
        userId,
        data: {
          redirectUri: data.redirectUri,
          challenge: data.challenge,
          name: data.name,
          access,
          timeZone,
        },
        expiresAt: later(oauthTimes.code),
      });
      return back(data.redirectUri, { code, state: data.state });
    },
  };
}
