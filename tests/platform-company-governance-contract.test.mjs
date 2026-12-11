import assert from 'node:assert/strict';
import fs from 'node:fs';

const migration=fs.readFileSync(
  'supabase/migrations/20261211120000_fia_co_platform_company_and_principal_administrator.sql',
  'utf8'
);
const html=fs.readFileSync('frontend/operation-center-private.html','utf8');
const frontend=fs.readFileSync('frontend/js/operation-center-private.js','utf8');
const integration=fs.readFileSync(
  'tests/platform-company-governance-postgres-integration.sql',
  'utf8'
);

assert.match(migration,/create table if not exists private\.platform_company_profile/i);
assert.match(migration,/values \('fia_co','FIA&CO','unverified'\)/i);
assert.match(migration,/legal_form text check \(legal_form is null or legal_form in \('autonomo','sl','other'\)\)/i);
assert.match(migration,/create table if not exists private\.platform_team_memberships/i);
assert.match(migration,/principal_administrator/i);
assert.match(migration,/create unique index if not exists platform_team_one_active_principal_administrator/i);
assert.match(migration,/create table if not exists private\.platform_team_appointment_events/i);
assert.match(migration,/create or replace function public\.authorize_platform_team_role[\s\S]*?private\.is_platform_ceo\(\)/i);
assert.match(migration,/TARGET_USER_VERIFIED_EMAIL_REQUIRED/i);
assert.match(migration,/PLATFORM_PRINCIPAL_ADMINISTRATOR_ALREADY_ASSIGNED/i);
assert.match(migration,/create or replace function private\.guard_platform_team_role_assignment[\s\S]*?PLATFORM_CEO_AUTHORIZATION_REQUIRED_FOR_TEAM_ROLE/i);
assert.match(migration,/revoke all on table private\.platform_company_profile from public,anon,authenticated,service_role/i);
assert.match(migration,/revoke all on table private\.platform_team_memberships from public,anon,authenticated,service_role/i);
assert.match(migration,/revoke all on table private\.platform_team_appointment_events from public,anon,authenticated,service_role/i);
assert.match(migration,/revoke all on function public\.authorize_platform_team_role\(uuid,text,text,text,uuid\)[\s\S]*?from public,anon/i);
assert.match(integration,/PLATFORM_PRINCIPAL_ADMINISTRATOR_GRANTED/);
assert.match(integration,/NON_CEO_ASSIGNED_PLATFORM_PRINCIPAL_ADMINISTRATOR/);
assert.match(integration,/SECOND_ACTIVE_PLATFORM_PRINCIPAL_ADMINISTRATOR_ACCEPTED/);
assert.match(integration,/PLATFORM_PRINCIPAL_ADMINISTRATOR_REVOKED/);
assert.match(integration,/PLATFORM_COMPANY_PROFILE_MIXED_WITH_PARTICIPANT_ORGANIZATIONS/);

console.log('FIA&CO platform company and principal administrator contract: PASS');
