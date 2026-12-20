import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { after, before, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const directory = fileURLToPath(new URL('.', import.meta.url));
const baseUrl = 'http://127.0.0.1:4173';
const publishableKey = 'sb_publishable_fia_co_local_e2e_test_key';
let server;

before(async () => {
  server = spawn(process.execPath, ['serve.mjs'], {
    cwd: directory,
    env: {
      ...process.env,
      SUPABASE_URL: 'http://127.0.0.1:54321',
      SUPABASE_PUBLISHABLE_KEY: publishableKey
    },
    stdio: ['ignore', 'pipe', 'pipe']
  });

  const deadline = Date.now() + 10_000;
  let lastError;
  while (Date.now() < deadline) {
    if (server.exitCode !== null) {
      throw new Error('E2E_STATIC_SERVER_EXITED_' + server.exitCode);
    }
    try {
      const response = await fetch(baseUrl + '/operation-center-private.html');
      if (response.ok) return;
      lastError = new Error('E2E_STATIC_SERVER_HTTP_' + response.status);
    } catch (error) {
      lastError = error;
    }
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  throw lastError || new Error('E2E_STATIC_SERVER_START_TIMEOUT');
});

after(async () => {
  if (!server || server.exitCode !== null) return;
  server.kill('SIGTERM');
  await once(server, 'exit');
});

test('E2E server adapts only the exact loopback Supabase endpoint', async () => {
  const response = await fetch(baseUrl + '/js/supabase-browser-client.js');
  assert.equal(response.status, 200);
  const source = await response.text();
  const moduleUrl = 'data:text/javascript;base64,' + Buffer.from(source).toString('base64');
  const { validatePublicConfig } = await import(moduleUrl);

  assert.deepEqual(
    validatePublicConfig('http://127.0.0.1:54321', publishableKey),
    { url: 'http://127.0.0.1:54321', publishableKey }
  );

  assert.throws(
    () => validatePublicConfig('http://127.0.0.1:54322', publishableKey),
    /SUPABASE_URL_INVALID/
  );
  assert.throws(
    () => validatePublicConfig('http://localhost:54321', publishableKey),
    /SUPABASE_URL_INVALID/
  );
  assert.throws(
    () => validatePublicConfig('http://example.com:54321', publishableKey),
    /SUPABASE_URL_INVALID/
  );
  assert.equal(
    validatePublicConfig('https://fia-co-test.supabase.co', publishableKey).url,
    'https://fia-co-test.supabase.co'
  );
});
