import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const migration = readFileSync(new URL('../supabase/migrations/20261203120000_solo_first_guest_collaboration.sql', import.meta.url), 'utf8');
const edge = readFileSync(new URL('../supabase/functions/guest-collaboration/index.ts', import.meta.url), 'utf8');
const config = readFileSync(new URL('../supabase/config.toml', import.meta.url), 'utf8');

for (const table of ['operation_guest_invitations', 'operation_guest_sessions', 'operation_guest_events']) {
  assert.match(migration, new RegExp(`create table if not exists public\\.${table}`));
  assert.match(migration, new RegExp(`alter table public\\.${table} enable row level security`));
}
assert.match(migration, /revoke all on public\\.operation_guest_invitations,[\\s\\S]*from public, anon, authenticated/);
assert.match(migration, /grant select, insert, update, delete on public\\.operation_guest_invitations,[\\s\\S]*to service_role/);
assert.match(migration, /for update;/, 'PIN attempts must be serialized by row lock');
assert.match(migration, /failed_attempts=failed_attempts\+1/);
assert.match(migration, /status='consumed',consumed_at=now\(\)/);
assert.match(migration, /create_solo_first_operation_draft/);
assert.match(migration, /revoke all on function public\\.redeem_operation_guest_invitation[\\s\\S]*from public, anon, authenticated/);
assert.match(migration, /grant execute on function public\\.redeem_operation_guest_invitation[\\s\\S]*to service_role/);

assert.match(config, /\\[functions\\.guest-collaboration\\][\\s\\S]*verify_jwt = false/);
assert.match(edge, /authClient\\.auth\\.getUser\(token\)/, 'Owner JWT must be verified inside the Edge Function');
assert.match(edge, /userClient\\.rpc\("create_solo_first_operation_draft"/, 'Draft RPC must run with the authenticated user JWT');
assert.match(edge, /SUPABASE_SERVICE_ROLE_KEY/, 'Service role is server-only');
assert.match(edge, /GUEST_TOKEN_PEPPER_TOO_SHORT/);
assert.match(edge, /redeem_operation_guest_invitation/);
assert.match(edge, /financial_data: null/);
assert.match(edge, /other_company_data: null/);
assert.doesNotMatch(edge, /operation_confirmations|operation_evidence/, 'Guest flow must not bypass account-bound confirmation/evidence tables');

console.log('guest-collaboration-edge-contract: PASS');
