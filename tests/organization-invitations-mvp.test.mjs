import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const migration = await readFile(
  new URL('../supabase/migrations/20261209090000_organization_invitations_mvp.sql', import.meta.url),
  'utf8'
);

test('organization invitations are private and unavailable to browser roles', () => {
  assert.match(migration, /create table if not exists private\.organization_invitations/i);
  assert.match(migration, /enable row level security/i);
  assert.match(migration, /revoke all on private\.organization_invitations from public, anon, authenticated/i);
});

test('invitation tokens are random, hashed at rest and returned only on creation', () => {
  assert.match(migration, /extensions\.gen_random_bytes\(32\)/i);
  assert.match(migration, /extensions\.digest\(token,'sha256'\)/i);
  assert.match(migration, /returns table\(invitation_id uuid, invitation_token text, expires_at timestamptz\)/i);
  assert.match(migration, /extensions\.digest\(target_token,'sha256'\)/i);
});

test('invitation creation requires active real organization and CEO/admin membership', () => {
  assert.match(migration, /o\.status='active' and not o\.is_synthetic/i);
  assert.match(migration, /om\.member_role in \('ceo','admin'\)/i);
  assert.match(migration, /target_role not in \('member','manager'\)/i);
});

test('acceptance requires verified matching email and rejects replay, expiry and revocation', () => {
  assert.match(migration, /email_verified boolean := coalesce\(\(auth\.jwt\(\)->>'email_verified'\)::boolean,false\)/i);
  assert.match(migration, /invitation\.invited_email <> caller_email/i);
  assert.match(migration, /INVITATION_ALREADY_USED/i);
  assert.match(migration, /INVITATION_EXPIRED/i);
  assert.match(migration, /INVITATION_REVOKED/i);
});

test('all exposed invitation RPCs pin search_path and require authenticated execution', () => {
  for (const fn of ['create_organization_invitation','accept_organization_invitation','revoke_organization_invitation']) {
    const start = migration.indexOf(`function public.${fn}`);
    assert.notEqual(start, -1, `missing ${fn}`);
    const block = migration.slice(start, migration.indexOf('$function$;', start) + 11);
    assert.match(block, /security definer/i);
    assert.match(block, /set search_path = ''/i);
    assert.match(block, /auth\.uid\(\)/i);
  }
  assert.equal((migration.match(/grant execute on function public\./gi) || []).length, 3);
  assert.equal((migration.match(/revoke all on function public\./gi) || []).length, 3);
});
