import assert from 'node:assert/strict';
import fs from 'node:fs';

const sql=fs.readFileSync('supabase/migrations/20260917123141_pilot_access_requests.sql','utf8');
const retrySql=fs.readFileSync('supabase/migrations/20261210130000_harden_pilot_access_request_retry.sql','utf8');
const html=fs.readFileSync('frontend/operation-center-private.html','utf8');
const app=fs.readFileSync('frontend/js/operation-center-private.js','utf8');
const client=fs.readFileSync('frontend/js/supabase-browser-client.js','utf8');

assert.match(sql,/create table public\.pilot_access_requests/);
assert.match(sql,/enable row level security/);
assert.match(sql,/security invoker/);
assert.match(sql,/revoke all on public\.pilot_access_requests from anon/);
assert.match(sql,/requested_member_role='member'/);
assert.doesNotMatch(sql,/security definer|service_role|sb_secret_/);
assert.match(retrySql,/security definer/);
assert.match(retrySql,/set search_path = ''/);
assert.match(retrySql,/caller uuid := \(select auth\.uid\(\)\)/);
assert.match(retrySql,/current_request\.user_id=caller/);
assert.match(retrySql,/current_profile\.user_id=caller/);
assert.match(retrySql,/revoke all on function public\.request_pilot_access\(text,text\) from public,anon/);
assert.match(retrySql,/grant execute on function public\.request_pilot_access\(text,text\) to authenticated/);
assert.match(client,/function signUp/);
assert.match(app,/request_pilot_access/);
assert.match(app,/fia_pending_pilot_access/);
assert.match(html,/Crear la cuenta no concede acceso operativo/);
assert.match(html,/pilot-security-v8/);
assert.match(app,/supabase-browser-client\.js\?v=shared-auth-v2/);
console.log('pilot access request contract: ok');
