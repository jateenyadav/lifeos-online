import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import cookieParser from 'cookie-parser';
import { ipKeyGenerator, rateLimit } from 'express-rate-limit';
import { z } from 'zod';
import { ApiError, createAuthService, hashToken } from './auth.js';
import { createWorkspaceRouter } from './workspaces.js';
import { createAiRouter } from './ai.js';
import { createMoneyApiRouter } from './money/router.js';
import { createGymRouter } from './gym/router.js';
import { createMoneyAccess } from './money/access.js';
import { createSwitchStore } from './money/store-switch.js';
import { createSerial } from './serial.js';
import { createConnectRouter } from './mcp/connect-router.js';
import { createMcpEndpoint } from './mcp/endpoint.js';
import { createKeyService } from './mcp/keys.js';
import { createOAuth } from './mcp/oauth.js';
import { createToolbox } from './mcp/toolbox.js';
import { seedDemo } from './demo-data.js';

const loginSchema = z.object({
  identifier: z.string().trim().min(1, 'Enter your ID or email.').max(254),
  password: z
    .string()
    .min(1, 'Enter your password.')
    .refine(
      (password) => Buffer.byteLength(password, 'utf8') <= 72,
      'Password must be at most 72 bytes.',
    ),
});
const googleSchema = z.object({ idToken: z.string().min(1).max(10000) });
const accountDeletionSchema = z
  .object({
    confirmation: z.literal('DELETE', {
      error: 'Type DELETE to confirm account deletion.',
    }),
    password: loginSchema.shape.password.optional(),
    idToken: googleSchema.shape.idToken.optional(),
  })
  .strict();
const registerSchema = z
  .object({
    name: z
      .string()
      .trim()
      .min(1, 'Enter your name.')
      .max(100, 'Name must be at most 100 characters.'),
    email: z
      .string()
      .trim()
      .max(254)
      .pipe(z.email('Enter a valid email address.')),
    password: z
      .string()
      .min(8, 'Password must be at least 8 characters.')
      .refine(
        (password) => Buffer.byteLength(password, 'utf8') <= 72,
        'Password must be at most 72 bytes.',
      ),
    confirmPassword: z.string(),
  })
  .refine((values) => values.password === values.confirmPassword, {
    message: 'Passwords do not match.',
    path: ['confirmPassword'],
  });

export function createApp({
  config,
  users,
  sessions,
  verifyGoogle,
  workspaces,
  money: moneyStore,
  moneyRecords,
  gym,
  aiKnowledge,
  cloudAi,
  connect,
  oauthStore,
  deleteAccountData,
  isDatabaseReady = () => true,
}) {
  const app = express();
  // With sync records available, each user's Money comes from Mongo or from their phone's
  // records (docs/MONEY_SYNC.md §1); everything below sees one store.
  const money =
    moneyStore && moneyRecords
      ? createSwitchStore({ base: moneyStore, records: moneyRecords })
      : moneyStore;
  // The website's routes and AI apps share these two, so their saves never mix.
  const moneyAccess = money
    ? createMoneyAccess({ store: money, workspaces })
    : null;
  const gymSerial = createSerial();
  // Deleting an account waits its turn too, so no save by an AI app can land after it.
  const aiSerial = createSerial();
  const auth = createAuthService({
    users,
    sessions,
    verifyGoogle,
    sessionDays: config.sessionDays,
    mobileSessionDays: config.mobileSessionDays,
  });
  const isMobile = (request) =>
    request.get('x-client-type') === 'mobile' && !request.get('origin');
  const clientOf = (request) => ({ mobile: isMobile(request) });
  const cookieName = config.production
    ? '__Host-lifeos_session'
    : 'lifeos_session';
  const cookieOptions = {
    httpOnly: true,
    secure: config.production,
    sameSite: config.cookieSameSite,
    path: '/',
  };
  const tokenFrom = (request) => {
    const authorization = request.get('authorization');
    return authorization
      ? authorization.match(/^Bearer ([A-Za-z0-9_-]{43})$/)?.[1]
      : request.cookies[cookieName];
  };
  if (config.trustProxyHops) app.set('trust proxy', config.trustProxyHops);
  app.disable('x-powered-by');
  app.use(helmet());
  // AI apps connect here with their own key (docs/CONNECT_AI.md). It comes before the website's
  // rules below: no cookies, no website origin, and its own limits.
  const aiKeys = connect ? createKeyService({ store: connect, users }) : null;
  const publicUrl = config.publicUrl ?? 'http://localhost:4000';
  const oauth =
    aiKeys && oauthStore
      ? createOAuth({
          store: oauthStore,
          keys: aiKeys,
          publicUrl,
          website: config.webOrigins[0] ?? publicUrl,
          extraHosts: config.oauthHosts,
        })
      : null;
  if (oauth) app.use(oauth.router);
  app.use(
    '/api/mcp',
    createMcpEndpoint({
      keys: aiKeys,
      oauth,
      toolbox:
        connect && workspaces
          ? createToolbox({
              workspaces,
              money: moneyAccess,
              gym,
              gymSerial,
              inOrder: aiSerial,
              changes: connect,
              stillWorks: aiKeys.stillWorks,
            })
          : null,
      webOrigins: config.webOrigins,
    }),
  );
  app.use(
    cors({
      origin: (origin, callback) =>
        callback(null, !origin || config.webOrigins.includes(origin)),
      credentials: true,
      methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
    }),
  );
  app.use('/api/ai', express.json({ limit: '64kb' }));
  const smallJson = express.json({ limit: '16kb' });
  // Photo uploads and the two syncs are the big bodies; their routers read them after the
  // session check.
  const bigBodies = ['/api/money/photos', '/api/money/sync', '/api/gym/sync'];
  app.use((request, response, next) =>
    request.method === 'POST' && bigBodies.includes(request.path)
      ? next()
      : smallJson(request, response, next),
  );
  app.use(cookieParser());
  app.use('/api', (_request, response, next) => {
    response.set('Cache-Control', 'no-store');
    next();
  });
  app.get(['/health', '/api/health'], async (_request, response) => {
    response.set('Cache-Control', 'no-store');
    let ready;
    try {
      ready = Boolean(await isDatabaseReady());
    } catch {
      ready = false;
    }
    response.status(ready ? 200 : 503).json({
      status: ready ? 'ok' : 'unavailable',
      database: ready ? 'connected' : 'disconnected',
    });
  });
  // Behind the Netlify proxy every web request arrives from a Netlify IP, so an IP-only key
  // would make all web users share one bucket. Signed-in requests are keyed by their session
  // instead (hashed, never the raw token); everything else by IP.
  const clientKey = (request) => {
    const token = tokenFrom(request);
    return token
      ? `s:${hashToken(token).slice(0, 32)}`
      : ipKeyGenerator(request.ip ?? '');
  };
  app.use(
    '/api',
    rateLimit({
      windowMs: 60000,
      limit: 120,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      keyGenerator: clientKey,
      message: { message: 'Too many requests. Please try again shortly.' },
    }),
  );
  app.use('/api', (request, _response, next) => {
    if (!['GET', 'HEAD', 'OPTIONS'].includes(request.method)) {
      const origin = request.get('origin');
      const allowedWeb = origin && config.webOrigins.includes(origin);
      const nativeClient = !origin && request.get('x-client-type') === 'mobile';
      if (!allowedWeb && !nativeClient)
        return next(new ApiError(403, 'This request origin is not allowed.'));
    }
    next();
  });
  // Two limits on sign-in/sign-up. Per account (ID/email): 10 tries per 15 minutes — the real
  // brute-force defence, and one person's typos never lock out anyone else. Per network: 100,
  // because every web user arrives through the same Netlify proxy IP.
  const authLimit = (limit, keyGenerator) =>
    rateLimit({
      windowMs: 15 * 60000,
      limit,
      keyGenerator,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      message: {
        message: 'Too many sign-in attempts. Please try again in 15 minutes.',
      },
    });
  const perAccount = authLimit(10, (request) => {
    const who = String(request.body?.identifier ?? request.body?.email ?? '')
      .trim()
      .toLowerCase()
      .slice(0, 254);
    return who ? `a:${who}` : `k:${clientKey(request)}`;
  });
  const perNetwork = authLimit(100, (request) =>
    ipKeyGenerator(request.ip ?? ''),
  );
  const loginLimiter = [perNetwork, perAccount];
  const sendSession = async (request, response, result) => {
    const previousToken = tokenFrom(request);
    if (previousToken) await auth.logout(previousToken);
    if (request.get('x-client-type') === 'mobile' && !request.get('origin')) {
      return response.json(result);
    }
    response.cookie(cookieName, result.token, {
      ...cookieOptions,
      expires: result.expiresAt,
    });
    return response.json({ user: result.user, expiresAt: result.expiresAt });
  };
  app.post('/api/auth/login', loginLimiter, async (request, response) => {
    const values = loginSchema.parse(request.body);
    await sendSession(
      request,
      response,
      await auth.login(values.identifier, values.password, clientOf(request)),
    );
  });
  // "Try the demo": a private sample account for visitors (recruiters!) who don't want to sign up.
  const demoLimiter = authLimit(
    30,
    (request) => `demo:${ipKeyGenerator(request.ip ?? '')}`,
  );
  app.post('/api/auth/demo', demoLimiter, async (request, response) => {
    const result = await auth.demo();
    if (workspaces) await seedDemo(workspaces, result.user.id, money, gym);
    await sendSession(request, response, result);
  });
  app.post('/api/auth/register', loginLimiter, async (request, response) => {
    const values = registerSchema.parse(request.body);
    const result = await auth.register(
      values.name,
      values.email,
      values.password,
      clientOf(request),
    );
    response.status(201);
    await sendSession(request, response, result);
  });
  app.post('/api/auth/google', loginLimiter, async (request, response) => {
    const values = googleSchema.parse(request.body);
    await sendSession(
      request,
      response,
      await auth.google(values.idToken, clientOf(request)),
    );
  });
  app.get('/api/auth/me', async (request, response) => {
    const token = tokenFrom(request);
    const { renewed, ...result } = await auth.current(token);
    // A renewed session needs a renewed cookie on the website. Only then: a slow answer to an
    // older check must never put an old cookie back over a fresh sign-in.
    if (renewed && !isMobile(request) && !request.get('authorization')) {
      response.cookie(cookieName, token, {
        ...cookieOptions,
        expires: new Date(result.expiresAt),
      });
    }
    response.json(result);
  });
  app.post('/api/auth/logout', async (request, response) => {
    await auth.logout(tokenFrom(request));
    response.clearCookie(cookieName, cookieOptions);
    response.status(204).end();
  });
  app.delete('/api/auth/account', loginLimiter, async (request, response) => {
    const values = accountDeletionSchema.parse(request.body);
    const userId = await auth.confirmAccountDeletion(
      tokenFrom(request),
      values,
    );
    if (!deleteAccountData)
      throw new ApiError(
        503,
        'Account deletion is not available yet. Restart the updated backend.',
      );
    await aiSerial(userId, () => deleteAccountData(userId));
    response.clearCookie(cookieName, cookieOptions);
    response.status(204).end();
  });
  app.use(
    '/api/ai',
    createAiRouter({
      store: workspaces,
      money,
      knowledge: aiKnowledge,
      ...(cloudAi ? { cloud: cloudAi } : {}),
      config,
      currentUser: (request) => auth.current(tokenFrom(request)),
    }),
  );
  app.use(
    '/api/workspaces',
    createWorkspaceRouter({
      store: workspaces,
      currentUser: (request) => auth.current(tokenFrom(request)),
    }),
  );
  app.use(
    '/api/money',
    createMoneyApiRouter({
      store: money,
      workspaces,
      access: moneyAccess,
      currentUser: (request) => auth.current(tokenFrom(request)),
    }),
  );
  app.use(
    '/api/gym',
    createGymRouter({
      store: gym,
      serial: gymSerial,
      currentUser: (request) => auth.current(tokenFrom(request)),
    }),
  );
  app.use(
    '/api/connect',
    createConnectRouter({
      keys: aiKeys,
      oauth,
      changes: connect,
      address: `${publicUrl}/api/mcp`,
      currentUser: (request) => auth.current(tokenFrom(request)),
    }),
  );
  app.use((_request, _response, next) =>
    next(new ApiError(404, 'API route not found.')),
  );
  app.use((error, _request, response, _next) => {
    // Old clients read "message"; Money v2 clients read "error". Send both.
    const json = response.json.bind(response);
    response.json = (payload) =>
      json(payload?.message ? { ...payload, error: payload.message } : payload);
    if (error instanceof z.ZodError)
      return response
        .status(400)
        .json({ message: error.issues[0]?.message || 'Invalid request.' });
    if (error.type === 'entity.parse.failed')
      return response.status(400).json({ message: 'Send a valid JSON body.' });
    if (error.type === 'entity.too.large')
      return response
        .status(413)
        .json({ message: 'Request body is too large.' });
    if (error instanceof ApiError)
      return response
        .status(error.status)
        .json({ message: error.message, ...error.details });
    console.error('Unexpected API error:', error.name);
    response
      .status(500)
      .json({ message: 'Something went wrong. Please try again.' });
  });
  return app;
}
