import { defineConfig } from '@playwright/test';

if (process.env.SUPABASE_URL !== 'http://127.0.0.1:54321') {
  throw new Error('E2E_SUPABASE_URL_MUST_BE_LOCAL');
}
if (!process.env.SUPABASE_PUBLISHABLE_KEY) {
  throw new Error('E2E_LOCAL_PUBLISHABLE_KEY_REQUIRED');
}
if (!process.env.SUPABASE_DB_URL?.includes('127.0.0.1:54322')) {
  throw new Error('E2E_DATABASE_URL_MUST_BE_LOCAL');
}

export default defineConfig({
  testDir: '.',
  testMatch: 'buyer-seller-draft.spec.mjs',
  timeout: 120_000,
  expect: { timeout: 15_000 },
  fullyParallel: false,
  workers: 1,
  reporter: 'line',
  use: {
    baseURL: 'http://127.0.0.1:4173',
    browserName: 'chromium',
    headless: true,
    trace: 'retain-on-failure'
  },
  webServer: {
    command: 'node tests/e2e/serve.mjs',
    url: 'http://127.0.0.1:4173/operation-center-private.html',
    reuseExistingServer: !process.env.CI,
    timeout: 30_000
  }
});
