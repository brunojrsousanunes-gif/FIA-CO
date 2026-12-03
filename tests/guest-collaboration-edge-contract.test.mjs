import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const migration = readFileSync(new URL('../supabase/migrations/20261203120000_solo_first_guest_collaboration.sql', import.meta.url), 'utf8');
const edge = readFileSync(new URL('../supabase/functions/guest-collaboration/index.ts', import.meta.url), 'utf8');
const config = readFileSync(new URL('../supabase/config.toml', import.meta.url), 'utf8');

for (const table of ['operation_guest_invitations', 'operation_guest_sessions', 'operation_guest_events']) {
  assert.ok(migration.includes(`create table if not exists public.${table}`));
  assert.ok(migration.includes(`alter table public.${table} enable row level security`));
}
assert.ok(migration.includes('revoke all on public.operation_guest_invitations,\n  public.operation_guest_sessions, public.operation_guest_events\n  from public, anon, authenticated'));
assert.ok(migration.includes('grant select, insert on public.operation_guest_events to service_role'));
assert.ok(migration.includes('grant select, insert, update on public.operation_guest_invitations'));
assert.ok(migration.includes('to service_role'));
assert.ok(migration.includes('for update;'), 'PIN attempts must be serialized by row lock');
assert.ok(migration.includes('failed_attempts=failed_attempts+1'));
assert.ok(migration.includes("status='consumed',consumed_at=now()"));
assert.ok(migration.includes('has_solo_first_operation_authority'));
assert.ok(migration.includes('operation_guest_invitations_one_pending_role_idx'));
assert.ok(migration.includes('target_owner_role is null or target_owner_role not in'));
assert.ok(migration.includes("e.event_data->>'collaboration_mode'='SOLO_FIRST'"));
assert.ok(migration.includes("e.event_data->>'owner_organization_id'=target_owner_organization::text"));
assert.ok(migration.includes("e.event_data->>'owner_role'=target_owner_role"));
assert.ok(migration.includes("e.event_data->>'operation_type'=target_operation_type"));
assert.ok(migration.includes("'operation_type',target_operation_type"));
assert.ok(migration.includes('IDEMPOTENCY_KEY_REUSED'));
assert.ok(migration.includes('VERIFIED_CEO_OR_ZONE_MANAGER_REQUIRED'));
assert.ok(migration.includes('create_solo_first_operation_draft'));
assert.ok(migration.includes('redeem_operation_guest_invitation'));
assert.ok(migration.includes("ROLE_ALREADY_HAS_ACTIVE_GUEST"));
assert.ok(edge.includes('GUEST_SESSION_CHECK_FAILED'));
assert.ok(edge.includes('ROLE_ALREADY_HAS_ACTIVE_GUEST'));
assert.ok(migration.includes('revoke_operation_guest_invitation'));
assert.ok(migration.includes('is_guest_invitation_authority_current'));
assert.ok(migration.includes('INVITER_AUTHORITY_NOT_CURRENT'));
assert.ok(edge.includes('db.rpc("is_guest_invitation_authority_current"'));
assert.ok(migration.includes('operation_guest_events_session_request_key'));
assert.ok(migration.includes('references public.operations(id) on delete restrict'));
assert.ok(migration.includes('references public.operation_guest_invitations(id) on delete restrict'));
assert.ok(edge.includes('request_key: requestKey'));
assert.ok(edge.includes('replayed: true'));
assert.ok(edge.includes('GUEST_EVENT_IDEMPOTENCY_KEY_REUSED'));
assert.ok(migration.includes('revoke_guest_access_on_org_status_change'));
assert.ok(migration.includes('revoke_guest_access_on_issuer_membership_change'));
assert.ok(migration.includes('revoke_guest_collaboration_on_org_suspension'));
assert.ok(migration.includes("org.status='active'"));
assert.ok(migration.includes("o.status in ('draft','invited','accepted')"));
assert.ok(edge.includes('db.rpc("revoke_operation_guest_invitation"'));

assert.ok(config.includes('[functions.guest-collaboration]'));
assert.ok(config.includes('verify_jwt = false'));
assert.ok(edge.includes('authClient.auth.getUser(token)'), 'Owner JWT must be verified inside the Edge Function');
assert.ok(edge.includes('userClient.rpc("create_solo_first_operation_draft"'), 'Draft RPC must run with the authenticated user JWT');
assert.ok(edge.includes('has_solo_first_operation_authority'), 'Invitations and revocations require verified company authority');
assert.ok(edge.includes('PENDING_INVITATION_ALREADY_EXISTS'));
assert.ok(edge.includes('OWNER_ORGANIZATION_INACTIVE'));
assert.ok(edge.includes('OPERATION_NOT_AVAILABLE'));
assert.ok(edge.includes('GUEST_ACCESS_REVOCATION_FAILED'));
assert.ok(edge.includes('list_guest_events'));
assert.ok(edge.includes('.limit(limit)'));
assert.ok(edge.includes('["pending", "consumed"].includes(invitation.status)'), 'Owners must be able to revoke an active guest session');
assert.ok(edge.includes('OWNER_ORGANIZATION_INACTIVE'));
assert.ok(edge.includes('OPERATION_NOT_MANAGEABLE'));
assert.ok(edge.includes('VERIFIED_CEO_OR_ZONE_MANAGER_REQUIRED'));
assert.ok(migration.includes('operation_guest_invitations_one_pending_role_idx'));
assert.ok(edge.includes('lte("expires_at", nowIso)'));
assert.ok(edge.includes('SUPABASE_SERVICE_ROLE_KEY'), 'Service role is server-only');
assert.ok(edge.includes('GUEST_TOKEN_PEPPER_TOO_SHORT'));
assert.ok(edge.includes('redeem_operation_guest_invitation'));
assert.ok(edge.includes('financial_data: null'));
assert.ok(edge.includes('other_company_data: null'));
assert.ok(!edge.includes('operation_confirmations') && !edge.includes('operation_evidence'),
  'Guest flow must not bypass account-bound confirmation/evidence tables');

console.log('guest-collaboration-edge-contract: PASS');
