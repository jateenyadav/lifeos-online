/**
 * /api/mcp: where AI apps connect (docs/CONNECT_AI.md). The key is checked here, before the
 * library sees anything. Cookies and normal sign-ins never work on this address.
 */
import { Router } from 'express';
import { ipKeyGenerator, rateLimit } from 'express-rate-limit';
import { toNodeHandler } from '@modelcontextprotocol/node';
import { createMcpHandler } from '@modelcontextprotocol/server';
import { hashToken } from '../auth.js';

const MAX_BODY = 256 * 1024;
/** Claude's own web pages. Other websites are refused; apps send no Origin at all. */
const claudeOrigins = ['https://claude.ai', 'https://claude.com'];

const bearer = (request) =>
  request.get('authorization')?.match(/^Bearer +(\S+)$/i)?.[1];
const refuse = (response, status, error, message) =>
  response.status(status).json({ error, message });

export function createMcpEndpoint({ keys, toolbox, webOrigins }) {
  const router = Router();
  const handler = toolbox
    ? createMcpHandler(
        ({ authInfo }) => toolbox.serverFor(authInfo.extra.key),
        {
          maxRequestBodySize: MAX_BODY,
          onerror: (error) => console.error('AI connection error:', error.name),
        },
      )
    : null;
  const serve = handler
    ? toNodeHandler(handler, { maxRequestBodySize: MAX_BODY })
    : null;

  router.use((request, response, next) => {
    response.set('Cache-Control', 'no-store');
    const origin = request.get('origin');
    if (origin && ![...claudeOrigins, ...webOrigins].includes(origin))
      return refuse(
        response,
        403,
        'origin_not_allowed',
        'This website may not connect to LifeOS.',
      );
    next();
  });
  // Wrong keys: a few tries a minute from one network. Working keys: plenty for a busy chat.
  router.use(
    rateLimit({
      windowMs: 60000,
      limit: 30,
      skipSuccessfulRequests: true,
      requestWasSuccessful: (_request, response) => response.statusCode !== 401,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      keyGenerator: (request) => ipKeyGenerator(request.ip ?? ''),
      message: {
        error: 'too_many_tries',
        message: 'Too many wrong keys. Wait a minute and try again.',
      },
    }),
    rateLimit({
      windowMs: 60000,
      limit: 120,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      keyGenerator: (request) =>
        `k:${hashToken(bearer(request) ?? '').slice(0, 32)}`,
      message: {
        error: 'too_many_requests',
        message: 'Too many requests from this AI app. Wait a minute.',
      },
    }),
  );
  router.all('/', async (request, response) => {
    if (!serve)
      return refuse(
        response,
        503,
        'not_available',
        'AI connections are not available on this server yet.',
      );
    const sent = bearer(request);
    const key = await keys.authenticate(sent);
    if (!key) {
      response.set('WWW-Authenticate', 'Bearer realm="LifeOS"');
      return refuse(
        response,
        401,
        'invalid_key',
        `${sent ? 'This key does not work. It may be switched off or too old.' : 'A LifeOS key is missing.'} Make one in LifeOS: Settings, Connect your AI.`,
      );
    }
    request.auth = {
      token: 'checked',
      clientId: key.id,
      scopes: [key.access],
      extra: { key },
    };
    await serve(request, response);
  });
  return router;
}
