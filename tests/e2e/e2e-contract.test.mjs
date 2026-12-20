import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const config = readFileSync('supabase/config.toml', 'utf8');
const bootstrap = readFileSync('tests/e2e/start-local-supabase.sh', 'utf8');
const server = readFileSync('tests/e2e/serve.mjs', 'utf8');
const serverTest = readFileSync('tests/e2e/serve.test.mjs', 'utf8');
const playwright = readFileSync('tests/e2e/playwright.config.mjs', 'utf8');
const spec = readFileSync('tests/e2e/buyer-seller-draft.spec.mjs', 'utf8');
const approvals = readFileSync('tests/e2e/approve-pilot-users.sql', 'utf8');

assert.match(config, /project_id = "fia-co-buyer-seller-e2e-local"/);
assert.match(config, /\[local_smtp\][\s\S]*enabled = true[\s\S]*port = 54324/,
  'Auth email must be captured by the local SMTP/Mailpit service');
assert.match(config, /^\[auth\.email\]\s*\n\s*enabled = true/m,
  'the current Supabase CLI Auth email provider key must be used');
assert.match(config, /enable_confirmations = true/,
  'the E2E must exercise the real email-confirmation flow');
assert.doesNotMatch(config, /https:\/\/[^\s"]+\.supabase\.co/i,
  'local configuration must not contain a hosted Supabase endpoint');

assert.match(bootstrap, /mv "\$migration_dir" "\$hold_dir\/migrations"/);
assert.match(bootstrap, /for baseline in supabase\/baseline\/\*\.sql/);
assert.match(bootstrap, /for migration in supabase\/migrations\/\*\.sql/);
assert.match(bootstrap, /127\.0\.0\.1/);
assert.match(bootstrap, /credential output suppressed/);
assert.match(bootstrap, /start_log="\$RUNNER_TEMP/);
assert.match(bootstrap, /supabase status -o env/);
assert.doesNotMatch(bootstrap, /supabase status --env/);
assert.doesNotMatch(bootstrap, /\\\$\{RUNNER_TEMP/);
assert.match(bootstrap, /unset SECRET_KEY SERVICE_ROLE_KEY JWT_SECRET/);

assert.match(server, /supabaseUrl !== 'http:\/\/127\.0\.0\.1:54321'/);
assert.match(server, /SUPABASE_PUBLISHABLE_KEY/);
assert.match(server, /E2E_CSP_CONNECT_SRC_NOT_FOUND/);
assert.doesNotMatch(server, /SERVICE_ROLE_KEY|SECRET_KEY/);
assert.match(server, /pathname === '\/js\/supabase-browser-client\.js'/);
assert.match(server, /source\.split\(originalValidation\)\.length !== 2/,
  'server adapter must fail closed if the shared validator changes');
assert.match(server, /parsed\.origin==='http:\/\/127\.0\.0\.1:54321'/);
assert.match(server, /!parsed\.username&&!parsed\.password/,
  'the local exception must reject URL userinfo');
assert.match(serverTest, /http:\/\/127\.0\.0\.1:54321/);
assert.match(serverTest, /http:\/\/127\.0\.0\.1:54322/);
assert.match(serverTest, /http:\/\/localhost:54321/);
assert.match(serverTest, /https:\/\/fia-co-test\.supabase\.co/);
assert.match(playwright, /E2E_DATABASE_URL_MUST_BE_LOCAL/);
assert.match(playwright, /command: 'node serve\.mjs'/);
assert.doesNotMatch(playwright, /node tests\/e2e\/serve\.mjs/);

assert.match(spec, /browser\.newContext\(\)/,
  'buyer and seller must use independent browser contexts');
assert.match(spec, /waitForConfirmationEmail/,
  'signup confirmation must be consumed from local Mailpit');
assert.match(spec, /data-access-request-form/);
assert.match(spec, /request_pilot_access/);
assert.match(spec, /captureAccessDiagnostics/);
assert.match(spec, /inspectPilotAccessRequests/);
assert.match(spec, /inspectPilotAccessRequestsInDatabase/);
assert.match(spec, /PILOT_ACCESS_DIAGNOSTIC/);
assert.match(spec, /rpcResult/);
assert.match(spec, /Solicitud pendiente de revisión/,
  'each authenticated user must have a confirmed pending pilot-access request before the two-session isolation test');
assert.match(spec, /sellerCannotReadBuyerDraft/);
assert.match(spec, /buyerCannotReadSellerDraft/);
assert.match(spec, /operation_audit_timeline/);
assert.match(spec, /operation_participants/);
assert.match(approvals, /private\.approve_pilot_access_request/);
assert.match(approvals, /SYN-NARINO/);
assert.match(approvals, /SYN-RECALVO/);
assert.match(spec, /E2E_REMOTE_SUPABASE_FORBIDDEN/);

console.log('buyer/seller local E2E isolation contract: ok');
