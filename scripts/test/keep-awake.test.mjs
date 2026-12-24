import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import keepAwake, { api, config } from '../../netlify/functions/keep-awake.mjs';

test('keep-awake visits the server that netlify.toml sends /api to', async (context) => {
  const settings = await readFile(
    new URL('../../netlify.toml', import.meta.url),
    'utf8',
  );
  assert.ok(settings.includes(`to = "${api.replace('health', ':splat')}"`));
  assert.equal(config.schedule, '*/10 1-18 * * *');

  const log = context.mock.method(console, 'log', () => {});
  const visit = context.mock.method(globalThis, 'fetch', async () => ({
    status: 200,
  }));
  await keepAwake();
  assert.equal(visit.mock.calls[0].arguments[0], api);
  assert.match(log.mock.calls[0].arguments[0], /answered 200/);

  visit.mock.mockImplementation(async () => {
    throw new DOMException('slow', 'TimeoutError');
  });
  await keepAwake(); // a slow start is not an error
  assert.match(log.mock.calls[1].arguments[0], /waking up/);
});
