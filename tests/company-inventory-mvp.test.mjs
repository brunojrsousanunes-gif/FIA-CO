import assert from 'node:assert/strict';
import fs from 'node:fs';

const privateUi = fs.readFileSync('frontend/js/operation-center-private.js', 'utf8');
const privateHtml = fs.readFileSync('frontend/operation-center-private.html', 'utf8');
const draftIntegration = fs.readFileSync('tests/buyer-seller-draft-integration.sql', 'utf8');

assert.match(privateUi, /\['manager','admin','ceo'\]\.includes\(m\.member_role\)/,
  'the CEO must see and use the inventory module for their own organization');

// Buyer/seller-first draft creation contract.
for (const field of [
  'data-draft-owner',
  'data-draft-role',
  'data-draft-counterparty',
  'data-draft-item',
  'data-draft-quantity',
  'data-draft-unit',
  'data-draft-location',
  'data-draft-confirm'
]) {
  assert.ok(privateHtml.includes(field), `draft form is missing required field: ${field}`);
}
assert.match(privateHtml, /data-create-operation-form/);
assert.match(privateHtml, /data-draft-confirm[^>]*required/,
  'explicit confirmation must be required by the form');
assert.match(privateHtml, /El transporte se incorpora solo si las partes lo necesitan/,
  'the private UI must describe transport as optional');

assert.match(privateUi, /const activeIds=new Set\(state\.memberships\.filter\(item=>item\.status==='active'\)/,
  'only organizations with active memberships can initiate a draft');
assert.match(privateUi, /const counterparties=state\.organizations\.filter\(org=>org\.id!==ownerSelect\.value\)/,
  'the initiating organization cannot also be its own counterparty');
assert.match(privateUi, /target_owner_organization:/);
assert.match(privateUi, /target_owner_role:/);
assert.match(privateUi, /target_counterparty_organization:/);
assert.match(privateUi, /target_item_description:/);
assert.match(privateUi, /target_quantity:/);
assert.match(privateUi, /target_quantity_unit:/);
assert.match(privateUi, /target_location_label:/);
assert.match(privateUi, /target_confirm_start:/);
assert.match(privateUi, /request_key:crypto\.randomUUID\(\)/);
assert.match(privateUi, /\/rest\/v1\/rpc\/create_buyer_seller_operation_draft/,
  'the UI must call the buyer/seller draft RPC');
assert.match(privateUi, /if\(!payload\.target_confirm_start\)/,
  'the client must stop when the user has not expressly confirmed');
assert.match(privateUi, /La contraparte no recibe acceso hasta que completes y envíes la propuesta/,
  'the success state must not imply that the counterparty was invited or granted access');
assert.match(privateUi, /if\(state\.selected\?\.status==='draft'\)/,
  'draft details must render the not-yet-sent state instead of participant confirmation actions');
assert.match(privateUi, /\$\('\[data-open-incident\]'\)\.disabled=op\.status==='draft'/,
  'drafts must not expose incident actions before the proposal is sent');

// Database integration contract: both parties can initiate, but a draft has
// only its initiator as participant and no carrier or counterparty invitation.
assert.match(draftIntegration, /public\.create_buyer_seller_operation_draft/);
assert.match(draftIntegration, /'buyer_initiates'/);
assert.match(draftIntegration, /'seller_initiates'/);
assert.match(draftIntegration, /UNSENT_DRAFT_MUST_HAVE_ONLY_THE_INITIATOR_AS_PARTICIPANT/);
assert.match(draftIntegration, /COUNTERPARTY_MUST_BE_IDENTIFIED_WITHOUT_BEING_INVITED/);
assert.match(draftIntegration, /carrier_count <> 0/);
assert.match(draftIntegration, /counterparty_count <> 0/);
assert.match(draftIntegration, /commercial_terms_accepted'='false'/);
assert.match(draftIntegration, /carrier_required'='false'/);
assert.match(draftIntegration, /ROLLBACK;/,
  'the integration test must leave no persistent fixtures behind');

const expectedAppliedMigrations = [
  '20260917074223_synthetic_prepilot_operations.sql',
  '20260917074350_optimize_prepilot_rls.sql',
  '20260917122224_architecture_boundaries.sql',
  '20260917122344_architecture_boundaries_hardening.sql',
  '20260917122558_architecture_boundaries_anon_revoke.sql',
  '20260917123141_pilot_access_requests.sql',
  '20260917232700_pilot_security_hardening.sql',
  '20261113212739_company_inventory_mvp.sql',
  '20261113212950_inventory_stock_view_privileges_hardening.sql',
  '20261113213334_inventory_reservation_lock_order_and_view_hardening.sql',
  '20261114004644_guard_operation_incident_resolution.sql',
  '20261114005027_bind_trust_levels_to_shared_privileges.sql'
];
const expectedNewMigrations = [
  '20261114130000_prevent_legacy_participant_claim.sql',
  '20261114150000_authorize_l3_by_company_head_or_zone_manager.sql',
  '20261114170000_bind_ceo_membership_to_l3_authority.sql',
  '20261114180000_revoke_ceo_authority_when_membership_ends.sql',
  '20261114190000_company_data_isolation.sql',
  '20261114200000_index_uncovered_foreign_keys.sql',
  '20261114210000_harden_finance_definer_search_paths.sql',
  '20261219001750_buyer_seller_operation_drafts.sql',
  '20261219002117_defer_counterparty_visibility_until_proposal_sent.sql',
  '20261219002614_index_operation_counterparty_organization.sql',
  '20261219004350_reconcile_pilot_access_grants_and_scopes.sql',
  '20261219004658_reconcile_pilot_scope_allowlist_by_demo_code.sql'
];
const expectedBaselineFiles = [
  '20260916112600_initial_multi_tenant_operations.sql',
  '20260916113200_server_validated_transitions.sql'
];
const availableMigrationFiles = fs.readdirSync('supabase/migrations').filter(file => file.endsWith('.sql')).sort();
const availableBaselineFiles = fs.readdirSync('supabase/baseline').filter(file => file.endsWith('.sql')).sort();
assert.deepEqual(availableBaselineFiles, expectedBaselineFiles,
  'Historical bootstrap SQL must remain outside the executable Supabase migration directory');
assert.deepEqual(availableMigrationFiles, [...expectedAppliedMigrations, ...expectedNewMigrations].sort(),
  'Tracked migrations must match the remote history plus the twelve new additive migrations');
assert.deepEqual([...expectedAppliedMigrations].sort(), expectedAppliedMigrations,
  'Applied migration versions must remain chronological');

const migration = fs.readFileSync(
  'supabase/migrations/20261113212739_company_inventory_mvp.sql', 'utf8'
);
for (const table of ['inventory_items','inventory_movements','inventory_reservations']) {
  assert.match(migration, new RegExp('create table public\\.' + table, 'i'));
  assert.match(migration, new RegExp('alter table public\\.' + table + ' enable row level security', 'i'));
  assert.match(migration, new RegExp('revoke all on public\\.inventory_items, public\\.inventory_movements, public\\.inventory_reservations from anon, authenticated', 'i'));
}
assert.match(migration, /private\.is_org_member\(organization_id\)/);
assert.match(migration, /private\.is_inventory_manager\(organization_id\)/);
assert.match(migration, /for update\s*;/i, 'stock-sensitive operations lock the item row');
assert.match(migration, /INSUFFICIENT_AVAILABLE_STOCK/);
assert.match(migration, /unique \(organization_id, request_key\)/);
assert.match(migration, /record_inventory_movement/);
assert.match(migration, /reserve_inventory_item/);
assert.match(migration, /release_inventory_reservation/);
assert.match(migration, /revoke all on function public\.record_inventory_movement[^;]+ from public, anon/i);
assert.doesNotMatch(migration, /grant (?:insert|update|delete).*inventory_movements to authenticated/i);
assert.doesNotMatch(migration, /grant (?:insert|update|delete).*inventory_reservations to authenticated/i);

const viewHardening = fs.readFileSync(
  'supabase/migrations/20261113212950_inventory_stock_view_privileges_hardening.sql', 'utf8'
);
assert.match(viewHardening, /alter view public\.inventory_stock set \(security_invoker = true\)/i);
assert.match(viewHardening, /revoke all on public\.inventory_stock from public, anon/i);
assert.match(viewHardening, /grant select on public\.inventory_stock to authenticated/i);

const financeHardening = fs.readFileSync(
  'supabase/migrations/20261114210000_harden_finance_definer_search_paths.sql', 'utf8'
);
assert.match(financeHardening, /alter function private\.is_org_finance_manager\(uuid\) set search_path = ''/i);
assert.match(financeHardening, /alter function private\.enforce_cost_item_company\(\) set search_path = ''/i);
assert.match(financeHardening, /alter function private\.recalculate_operation_margin\(uuid\) set search_path = ''/i);
assert.match(financeHardening, /alter view public\.operation_audit_timeline set \(security_invoker = true\)/i);

const pilotAccessMigration = fs.readFileSync(
  'supabase/migrations/20261219004350_reconcile_pilot_access_grants_and_scopes.sql', 'utf8'
);
for (const table of ['pilot_access_scopes','pilot_access_grants','pilot_access_events']) {
  assert.ok(pilotAccessMigration.toLowerCase().includes(`create table if not exists private.${table}`));
  assert.ok(pilotAccessMigration.toLowerCase().includes(`alter table private.${table} enable row level security`));
}
assert.ok(pilotAccessMigration.toLowerCase().includes(
  'revoke all on private.pilot_access_scopes, private.pilot_access_grants, private.pilot_access_events'
));
assert.match(pilotAccessMigration, /create or replace function private\.has_active_pilot_access/i);
assert.match(pilotAccessMigration, /security definer\s+set search_path to ''/i);
assert.match(pilotAccessMigration, /approval_source/);
assert.ok(pilotAccessMigration.includes(
  "o.demo_code in ('SYN-NARINO','SYN-RECALVO','SYN-AGRICOLA-MORENO')"
));
assert.doesNotMatch(pilotAccessMigration, /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i);

console.log('company inventory MVP and buyer/seller draft contracts: ok');
