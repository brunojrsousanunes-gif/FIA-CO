import assert from 'node:assert/strict';
import fs from 'node:fs';

const migration = fs.readFileSync(
  'supabase/migrations/20261210120000_ceo_authority_manual_business_registration.sql',
  'utf8'
);
const integration = fs.readFileSync(
  'tests/ceo-business-registration-postgres-integration.sql',
  'utf8'
);
const privateHtml = fs.readFileSync('frontend/operation-center-private.html', 'utf8');
const privateUi = fs.readFileSync('frontend/js/operation-center-private.js', 'utf8');

assert.match(migration, /create table if not exists private\.platform_authorities/i);
assert.ok(!migration.includes('bootstrap_platform_ceo'));
assert.ok(!migration.includes('brunojrsousanunes@gmail.com'), 'the CEO must never be auto-bound by email during migration');
assert.match(migration, /create or replace function private\.is_platform_ceo\(\)[\s\S]*?a\.user_id = \(select auth\.uid\(\)\)[\s\S]*?lower\(u\.email\) = a\.email_at_binding[\s\S]*?p\.platform_role = 'admin'/i);
assert.match(migration, /create or replace function public\.request_business_registration[\s\S]*?security definer[\s\S]*?VERIFIED_EMAIL_REQUIRED/i);
assert.match(migration, /create or replace function public\.list_pending_business_registration_requests[\s\S]*?private\.is_platform_ceo\(\)/i);
assert.match(migration, /create or replace function public\.review_business_registration[\s\S]*?private\.is_platform_ceo\(\)/i);
assert.match(migration, /create or replace function public\.authorize_platform_admin[\s\S]*?private\.is_platform_ceo\(\)/i);
assert.match(migration, /create or replace function public\.authorize_organization_admin[\s\S]*?private\.is_platform_ceo\(\)/i);
const verifiedCompanyAdmin = fs.readFileSync(
  'supabase/migrations/20261213130000_require_verified_email_for_organization_admin.sql',
  'utf8'
);
assert.match(verifiedCompanyAdmin, /create or replace function public\.authorize_organization_admin[\s\S]*?where u\.id = target_user and u\.email_confirmed_at is not null[\s\S]*?TARGET_USER_VERIFIED_EMAIL_REQUIRED/i);
assert.match(verifiedCompanyAdmin, /private\.is_platform_ceo\(\)/i);
assert.match(verifiedCompanyAdmin, /grant execute on function public\.authorize_organization_admin\(uuid,uuid,text,uuid\)\s+to authenticated/i);
const companyAdminRevocation = fs.readFileSync(
  'supabase/migrations/20261213140000_allow_revoke_unverified_company_admin.sql',
  'utf8'
);
assert.match(companyAdminRevocation, /if decision = 'grant' then[\s\S]*?email_confirmed_at is not null[\s\S]*?TARGET_USER_VERIFIED_EMAIL_REQUIRED/i);
assert.match(companyAdminRevocation, /else[\s\S]*?previous_role <> 'admin'[\s\S]*?TARGET_NOT_ORGANIZATION_ADMIN/i);
assert.match(companyAdminRevocation, /grant execute on function public\.authorize_organization_admin\(uuid,uuid,text,uuid\)\s+to authenticated/i);
const soloFirstLockGuard = fs.readFileSync(
  'supabase/migrations/20261213150000_revalidate_solo_first_authority_after_lock.sql',
  'utf8'
);
const soloFirstFunction = soloFirstLockGuard.match(
  /create or replace function public\.create_solo_first_operation_draft[\s\S]*?\$function\$;/i
)?.[0] ?? '';
assert.match(soloFirstFunction, /pg_advisory_xact_lock[\s\S]*?from public\.organizations[\s\S]*?for update[\s\S]*?from public\.organization_members[\s\S]*?for update[\s\S]*?has_solo_first_operation_authority/i);
assert.match(soloFirstLockGuard, /grant execute on function public\.create_solo_first_operation_draft\(text,text,uuid,text,uuid\)\s+to authenticated/i);
const syntheticOperationLockGuard = fs.readFileSync(
  'supabase/migrations/20261213160000_revalidate_synthetic_operation_authority_after_lock.sql',
  'utf8'
);
const syntheticOperationFunction = syntheticOperationLockGuard.match(
  /create or replace function public\.create_synthetic_operation_draft[\s\S]*?\$function\$;/i
)?.[0] ?? '';
assert.match(syntheticOperationFunction, /pg_advisory_xact_lock[\s\S]*?from public\.organizations[\s\S]*?for update[\s\S]*?from public\.organization_members[\s\S]*?for update/i);
assert.match(syntheticOperationLockGuard, /grant execute on function public\.create_synthetic_operation_draft\(text,text,uuid,uuid,uuid,uuid,uuid\)\s+to authenticated/i);
const ceoRevocationGuard = fs.readFileSync(
  'supabase/migrations/20261213170000_allow_ceo_revocations_without_verified_email.sql',
  'utf8'
);
assert.match(ceoRevocationGuard, /if decision = 'grant' then[\s\S]*?email_confirmed_at is not null[\s\S]*?TARGET_USER_VERIFIED_EMAIL_REQUIRED/i);
assert.match(ceoRevocationGuard, /if normalized_decision='grant' then[\s\S]*?email_confirmed_at is not null[\s\S]*?TARGET_USER_VERIFIED_EMAIL_REQUIRED/i);
assert.match(ceoRevocationGuard, /if decision='grant' then[\s\S]*?email_confirmed_at is not null[\s\S]*?TARGET_USER_VERIFIED_EMAIL_REQUIRED/i);
assert.match(ceoRevocationGuard, /authorize_platform_admin[\s\S]*?authorize_platform_team_role[\s\S]*?authorize_organization_l3_authority/i);

assert.match(migration, /insert into public\.organization_members[\s\S]*?member_role,status[\s\S]*?'member','active'/i);
assert.doesNotMatch(
  migration.match(/create or replace function public\.review_business_registration[\s\S]*?\$function\$;/i)?.[0] ?? '',
  /'admin'|'ceo'|'manager'/i,
  'company approval must never assign an elevated membership role'
);
assert.match(migration, /revoke all on table public\.business_registration_requests from public, anon, authenticated/i);
assert.match(migration, /revoke all on table private\.platform_authorities from public, anon, authenticated, service_role/i);
assert.match(migration, /revoke all on table private\.business_registration_events from public, anon, authenticated, service_role/i);
assert.match(migration, /revoke all on function public\.authorize_platform_admin\(uuid,text,uuid\) from public, anon/i);
assert.match(migration, /revoke all on function public\.authorize_organization_admin\(uuid,uuid,text,uuid\) from public, anon/i);
assert.match(privateHtml, /data-business-registration-form/);
assert.match(privateHtml, /data-ceo-business-queue/);
assert.match(privateUi, /rpc\/request_business_registration/);
assert.match(privateUi, /rpc\/list_pending_business_registration_requests/);
assert.match(privateUi, /rpc\/review_business_registration/);
assert.match(privateUi, /La aprobación solo creará participación básica, nunca administración/);
assert.match(integration, /NON_CEO_ADMIN_APPROVED_BUSINESS/);
assert.match(integration, /BUSINESS_APPROVAL_GRANTED_ELEVATED_ROLE/);
assert.match(integration, /CEO_EMAIL_CHANGE_DID_NOT_REVOKE_AUTHORITY/);
assert.match(integration, /UNVERIFIED_CEO_EMAIL_ACCEPTED/);

console.log('CEO authority and manual business registration contract: PASS');

assert.match(privateUi, /Cuenta creada y sesión iniciada/);
assert.match(privateUi, /no ha devuelto una sesión inmediata/);
assert.match(privateUi, /El estado de solicitudes anteriores no está disponible/);
assert.doesNotMatch(privateUi, /El backend de altas manuales todavía no está desplegado en este entorno/);

const registrationSubmit = privateUi.match(
  /async function submitBusinessRegistration\(event\)\{[\s\S]*?\n\}/
)?.[0] ?? '';
assert.match(registrationSubmit, /rpc\/request_business_registration/);
assert.doesNotMatch(
  registrationSubmit,
  /businessRegistrationAvailable/,
  'a denied read of prior requests must not block the protected registration RPC'
);

const initialCeoBootstrap = fs.readFileSync(
  'supabase/runbooks/initial-ceo-bootstrap-test.sql', 'utf8'
);
assert.match(initialCeoBootstrap, /target_user_id uuid := null/);
assert.match(initialCeoBootstrap, /where u\.id=target_user_id[\s\S]*?u\.email_confirmed_at is not null/);
assert.match(initialCeoBootstrap, /PLATFORM_CEO_AUTHORITY_ALREADY_BOUND/);
assert.match(initialCeoBootstrap, /CEO_PROFILE_ALREADY_EXISTS_REVIEW_REQUIRED/);
assert.match(initialCeoBootstrap, /private\.platform_authority_binding_events/);
assert.ok(initialCeoBootstrap.indexOf('insert into private.platform_authorities') < initialCeoBootstrap.indexOf('insert into public.profiles'));

assert.match(privateHtml, /data-platform-team-panel/);
assert.match(privateHtml, /data-platform-operations-panel/);
assert.match(privateUi, /rpc\/list_platform_team_candidates/);
assert.match(privateUi, /rpc\/authorize_platform_team_role/);
assert.match(privateUi, /rpc\/list_platform_operations_overview/);
assert.match(privateUi, /target_request_key:pending\.key/);
assert.match(privateUi, /target\.user_id===state\.user\?\.id/);
const platformOverviewRenderer = privateUi.match(
  /function renderPlatformOperationsOverview\(\)[\s\S]*?\n\}/
)?.[0] ?? '';
assert.doesNotMatch(platformOverviewRenderer, /amount_cents|total_cost_cents|calculated_margin_cents/);

const publicHome = fs.readFileSync('frontend/index.html', 'utf8');
const publicOperationsPage = fs.readFileSync('frontend/operation-center.html', 'utf8');
const publicOperationsClient = fs.readFileSync('frontend/js/operation-center.js', 'utf8');
assert.doesNotMatch(publicHome, /operation-center-private\.html/);
assert.doesNotMatch(publicOperationsPage, /operation-center-private\.html/);
assert.ok(privateHtml.includes('data-register-form'), 'the private pilot route contains account registration but is not published in the public navigation');
assert.match(publicOperationsPage, /connect-src 'self' https:\/\/fsqekjbjmewzdozwvqgt\.supabase\.co/);
assert.match(publicOperationsClient, /const SB_URL='https:\/\/fsqekjbjmewzdozwvqgt\.supabase\.co'/);
assert.doesNotMatch(publicOperationsPage + publicOperationsClient, /etttredbkbcgqwciipls/,
  'RAMA 2 preview must never connect to the production Supabase project');

const ceoBootstrapRunbook = fs.readFileSync('docs/runbooks/INITIAL_CEO_BINDING_TEST.md', 'utf8');
assert.match(ceoBootstrapRunbook, /fsqekjbjmewzdozwvqgt/);
assert.match(ceoBootstrapRunbook, /CEO_UUID_EMAIL_MISMATCH/);
assert.match(ceoBootstrapRunbook, /SUPABASE_AUTH_EMAIL_STATE_NOT_CONFIRMED/);
assert.match(ceoBootstrapRunbook, /platform_authority_binding_events/);
assert.match(ceoBootstrapRunbook, /platform_authorities/);
assert.match(ceoBootstrapRunbook, /platform_role\)\s*values\s*\(v_target_user_id, 'CEO FIA&CO', 'admin'\)/);
assert.doesNotMatch(ceoBootstrapRunbook, /update\s+auth\.users|set\s+email_confirmed_at/i,
  'the CEO bootstrap must never fake Supabase email verification');
assert.match(ceoBootstrapRunbook, /CEO_PROFILE_ALREADY_EXISTS_REVIEW_REQUIRED/);

assert.match(privateHtml, /Administrador principal · supervisión limitada/);
assert.match(privateHtml, /aprobaciones de empresas, las autorizaciones L3 y los nombramientos siguen reservados al CEO/);
assert.match(privateUi, /Supervisión limitada de operaciones FIA&CO/);
