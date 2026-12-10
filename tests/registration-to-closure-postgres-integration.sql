\set ON_ERROR_STOP on

-- Full registration-to-closure rehearsal.
-- Runs only in the disposable PostgreSQL service created by GitHub Actions.
-- No hosted Supabase project, real Auth account, email, or external provider is used.

-- CEO 008 is created and bound by the preceding CEO registration integration test.
-- New synthetic applicants are isolated to this CI database.
insert into auth.users(id,email,email_confirmed_at) values
 ('71000000-0000-0000-0000-000000000012','seller-applicant@example.test',statement_timestamp()),
 ('71000000-0000-0000-0000-000000000013','buyer-applicant@example.test',statement_timestamp()),
 ('71000000-0000-0000-0000-000000000014','carrier-applicant@example.test',statement_timestamp()),
 ('71000000-0000-0000-0000-000000000015','outsider@example.test',statement_timestamp())
on conflict (id) do nothing;

insert into public.profiles(user_id,display_name,platform_role) values
 ('71000000-0000-0000-0000-000000000012','Solicitante vendedor CI','member'),
 ('71000000-0000-0000-0000-000000000013','Solicitante comprador CI','member'),
 ('71000000-0000-0000-0000-000000000014','Solicitante transportista CI','member'),
 ('71000000-0000-0000-0000-000000000015','Usuario externo CI','member')
on conflict (user_id) do nothing;

-- 1) Each company submits its own authenticated registration request.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
set role authenticated;
select (public.request_business_registration(
  'Empresa Vendedora Prueba S.L.','Vendedora CI','ES','A012',
  'Usuario Vendedor','+34 600 000 012','https://seller.example',
  '80000000-0000-0000-0000-000000000001'
)).id as seller_request_id \gset
select set_config('fia.seller_request_id', :'seller_request_id', false);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000013';
select (public.request_business_registration(
  'Empresa Compradora Prueba S.L.','Compradora CI','ES','B013',
  'Usuario Comprador','+34 600 000 013','https://buyer.example',
  '80000000-0000-0000-0000-000000000002'
)).id as buyer_request_id \gset
select set_config('fia.buyer_request_id', :'buyer_request_id', false);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000014';
select (public.request_business_registration(
  'Empresa Transportista Prueba S.L.','Transportista CI','ES','C014',
  'Usuario Transportista','+34 600 000 014','https://carrier.example',
  '80000000-0000-0000-0000-000000000003'
)).id as carrier_request_id \gset
select set_config('fia.carrier_request_id', :'carrier_request_id', false);
reset role;

-- 2) Only the bound platform CEO can approve the three companies.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000008';
set role authenticated;
do $ceo_authority_is_required$
declare pending_count integer;
begin
  select count(*) into pending_count
  from public.list_pending_business_registration_requests();
  if pending_count <> 3 then
    raise exception 'CEO_CANNOT_REVIEW_EXPECTED_PENDING_COMPANIES:%',pending_count;
  end if;
end
$ceo_authority_is_required$;

select (public.review_business_registration(
  current_setting('fia.seller_request_id')::uuid,'approve','Aprobación CEO CI',
  '80000000-0000-0000-0000-000000000011'
)).organization_id as seller_org_id \gset
select set_config('fia.seller_org_id', :'seller_org_id', false);

select (public.review_business_registration(
  current_setting('fia.buyer_request_id')::uuid,'approve','Aprobación CEO CI',
  '80000000-0000-0000-0000-000000000012'
)).organization_id as buyer_org_id \gset
select set_config('fia.buyer_org_id', :'buyer_org_id', false);

select (public.review_business_registration(
  current_setting('fia.carrier_request_id')::uuid,'approve','Aprobación CEO CI',
  '80000000-0000-0000-0000-000000000013'
)).organization_id as carrier_org_id \gset
select set_config('fia.carrier_org_id', :'carrier_org_id', false);
reset role;

do $approved_companies_start_restricted$
begin
  if (
    select count(*) from public.organizations
    where id in (
      current_setting('fia.seller_org_id')::uuid,
      current_setting('fia.buyer_org_id')::uuid,
      current_setting('fia.carrier_org_id')::uuid
    ) and status='active' and is_synthetic=false
  ) <> 3 then
    raise exception 'APPROVED_COMPANIES_NOT_REAL_AND_ACTIVE';
  end if;

  if (
    select count(*) from public.organization_members
    where (organization_id,user_id) in (
      (current_setting('fia.seller_org_id')::uuid,'71000000-0000-0000-0000-000000000012'::uuid),
      (current_setting('fia.buyer_org_id')::uuid,'71000000-0000-0000-0000-000000000013'::uuid),
      (current_setting('fia.carrier_org_id')::uuid,'71000000-0000-0000-0000-000000000014'::uuid)
    ) and member_role='member' and status='active'
  ) <> 3 then
    raise exception 'CEO_APPROVAL_DID_NOT_CREATE_BASIC_MEMBERSHIP';
  end if;

  if exists (
    select 1 from public.organization_members
    where organization_id in (
      current_setting('fia.seller_org_id')::uuid,
      current_setting('fia.buyer_org_id')::uuid,
      current_setting('fia.carrier_org_id')::uuid
    ) and member_role in ('admin','ceo','manager')
  ) then
    raise exception 'COMPANY_APPROVAL_GRANTED_ELEVATED_ROLE';
  end if;

  if (
    select count(*) from private.organization_security_profiles
    where organization_id in (
      current_setting('fia.seller_org_id')::uuid,
      current_setting('fia.buyer_org_id')::uuid,
      current_setting('fia.carrier_org_id')::uuid
    ) and trust_level='L0_DEMO' and verification_status='pending'
  ) <> 3 then
    raise exception 'APPROVED_COMPANIES_DID_NOT_START_AT_L0';
  end if;
end
$approved_companies_start_restricted$;

-- 3) The seller creates a real (non-synthetic) draft through the production RPC.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
set role authenticated;
select public.create_operation_draft(
  'Entrega de pieza industrial — ensayo integral CI',
  'goods_delivery',
  current_setting('fia.seller_org_id')::uuid,
  current_setting('fia.seller_org_id')::uuid,
  current_setting('fia.carrier_org_id')::uuid,
  current_setting('fia.buyer_org_id')::uuid,
  '81000000-0000-0000-0000-000000000001'
) as operation_id \gset
select set_config('fia.operation_id', :'operation_id', false);

-- L0 companies must not publish a shared operation before L3 is authorized.
do $shared_operation_is_blocked_before_l3$
begin
  begin
    perform public.transition_operation(
      current_setting('fia.operation_id')::uuid,'invited',1,
      '84000000-0000-0000-0000-000000000001'
    );
    raise exception 'OPERATION_PUBLISHED_WITHOUT_L3';
  exception when insufficient_privilege then
    if sqlerrm <> 'TRUST_LEVEL_REQUIRED:L3_SHARED' then raise; end if;
  end;

  if not exists (
    select 1 from public.operations
    where id=current_setting('fia.operation_id')::uuid and status='draft'
  ) then
    raise exception 'L3_BLOCK_DID_NOT_PRESERVE_DRAFT';
  end if;
end
$shared_operation_is_blocked_before_l3$;
reset role;

-- 4) CI-only trust preparation: synthetic evidence and authority records.
-- This deliberately models the verified L3 prerequisites; it does not grant
-- trust to any real company in the hosted Supabase project.
update private.organization_security_profiles
set trust_level='L3_SHARED',
    verification_status='verified',
    verified_controls=jsonb_build_object(
      'organizationIdentified',true,
      'termsAccepted',true,
      'tenantBoundaryReady',true,
      'auditReady',true,
      'incidentContactDefined',true,
      'identityVerified',true,
      'strongAuthenticationReady',true,
      'secretsManaged',true,
      'dataMinimizationReady',true,
      'retentionPolicyReady',true,
      'securityTestsPassed',true,
      'dataPermitsReady',true,
      'grantExpiryReady',true,
      'grantRevocationReady',true,
      'partnerIdentityVerified',true,
      'purposeLimitationReady',true,
      'crossOrgIsolationTestsPassed',true
    ),
    verified_at=statement_timestamp(),
    valid_until=statement_timestamp()+interval '30 days',
    verified_by='71000000-0000-0000-0000-000000000008'
where organization_id in (
  current_setting('fia.seller_org_id')::uuid,
  current_setting('fia.buyer_org_id')::uuid,
  current_setting('fia.carrier_org_id')::uuid
);

-- A basic member cannot authorize L3 without a separately verified authority record.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
set role authenticated;
do $ordinary_member_cannot_self_authorize_l3$
begin
  begin
    perform public.authorize_organization_l3(
      current_setting('fia.seller_org_id')::uuid,
      '82000000-0000-0000-0000-000000000099',
      statement_timestamp()+interval '15 days'
    );
    raise exception 'UNVERIFIED_MEMBER_AUTHORIZED_L3';
  exception when insufficient_privilege then
    if sqlerrm <> 'L3_AUTHORITY_NOT_VERIFIED' then raise; end if;
  end;
end
$ordinary_member_cannot_self_authorize_l3$;
reset role;

-- CI fixture only: model previously verified zone managers. The current
-- application has no public workflow to appoint/verify a company CEO or manager;
-- this seed is deliberately not represented as a completed onboarding feature.
update public.organization_members
set member_role='manager'
where (organization_id,user_id) in (
  (current_setting('fia.seller_org_id')::uuid,'71000000-0000-0000-0000-000000000012'::uuid),
  (current_setting('fia.buyer_org_id')::uuid,'71000000-0000-0000-0000-000000000013'::uuid),
  (current_setting('fia.carrier_org_id')::uuid,'71000000-0000-0000-0000-000000000014'::uuid)
);

insert into private.organization_l3_authority_verifications
 (organization_id,user_id,authority_type,verification_status,evidence_ref,verified_by,verified_at,valid_until)
values
 (current_setting('fia.seller_org_id')::uuid,'71000000-0000-0000-0000-000000000012',
  'zone_manager','verified','ci://registration-to-closure/seller-authority',
  '71000000-0000-0000-0000-000000000008',statement_timestamp(),statement_timestamp()+interval '30 days'),
 (current_setting('fia.buyer_org_id')::uuid,'71000000-0000-0000-0000-000000000013',
  'zone_manager','verified','ci://registration-to-closure/buyer-authority',
  '71000000-0000-0000-0000-000000000008',statement_timestamp(),statement_timestamp()+interval '30 days'),
 (current_setting('fia.carrier_org_id')::uuid,'71000000-0000-0000-0000-000000000014',
  'zone_manager','verified','ci://registration-to-closure/carrier-authority',
  '71000000-0000-0000-0000-000000000008',statement_timestamp(),statement_timestamp()+interval '30 days');

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
set role authenticated;
select public.authorize_organization_l3(
  current_setting('fia.seller_org_id')::uuid,
  '82000000-0000-0000-0000-000000000001',
  statement_timestamp()+interval '15 days'
);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000013';
select public.authorize_organization_l3(
  current_setting('fia.buyer_org_id')::uuid,
  '82000000-0000-0000-0000-000000000002',
  statement_timestamp()+interval '15 days'
);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000014';
select public.authorize_organization_l3(
  current_setting('fia.carrier_org_id')::uuid,
  '82000000-0000-0000-0000-000000000003',
  statement_timestamp()+interval '15 days'
);

-- 5) The seller publishes the operation only after all three L3 authorizations.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
select version as operation_version from public.operations where id=current_setting('fia.operation_id')::uuid \gset
select public.transition_operation(
  current_setting('fia.operation_id')::uuid,'invited',:'operation_version'::integer,
  '84000000-0000-0000-0000-000000000002'
);

-- A user outside all three companies cannot accept an invitation or read the operation.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000015';
do $outsider_cannot_join_or_read$
begin
  begin
    perform public.accept_operation_invitation(
      current_setting('fia.operation_id')::uuid,'seller',
      '81000000-0000-0000-0000-000000000099'
    );
    raise exception 'OUTSIDER_ACCEPTED_COMPANY_INVITATION';
  exception when insufficient_privilege then
    if sqlerrm <> 'INVITATION_NOT_ACCESSIBLE' then raise; end if;
  end;

  if private.can_access_operation(current_setting('fia.operation_id')::uuid)
     or exists (
       select 1 from public.operations
       where id=current_setting('fia.operation_id')::uuid
     ) then
    raise exception 'OUTSIDER_CAN_READ_OPERATION';
  end if;
end
$outsider_cannot_join_or_read$;

-- 6) Each distinct company account accepts only its own role.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
select public.accept_operation_invitation(
  current_setting('fia.operation_id')::uuid,'seller',
  '81000000-0000-0000-0000-000000000011'
);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000013';
select public.accept_operation_invitation(
  current_setting('fia.operation_id')::uuid,'buyer',
  '81000000-0000-0000-0000-000000000012'
);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000014';
select public.accept_operation_invitation(
  current_setting('fia.operation_id')::uuid,'carrier',
  '81000000-0000-0000-0000-000000000013'
);

-- The database automatically accepts the operation when the third
-- distinct participant accepts. The application must not send a duplicate transition.
do $three_acceptances_automatically_accept_operation$
begin
  if not exists (
    select 1 from public.operations
    where id=current_setting('fia.operation_id')::uuid and status='accepted'
  ) then
    raise exception 'THREE_PARTICIPANT_ACCEPTANCE_DID_NOT_ADVANCE_OPERATION';
  end if;
end
$three_acceptances_automatically_accept_operation$;

-- 7) Record a real-flow incident, then resolve it as the operation owner.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000013';
insert into public.operation_incidents
  (operation_id,incident_type,description,blocks_progress,opened_by)
values
  (current_setting('fia.operation_id')::uuid,'logistics',
   'Desajuste de horario detectado en ensayo CI',false,auth.uid())
returning id as incident_id \gset
select set_config('fia.incident_id', :'incident_id', false);
reset role;

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
set role authenticated;
update public.operation_incidents
set status='resolved',
    resolved_by=auth.uid(),
    resolved_at='2000-01-01 00:00:00+00',
    resolution_note='Horario corregido y confirmado en ensayo CI'
where id=current_setting('fia.incident_id')::uuid;
reset role;

do $incident_was_resolved_by_owner_with_server_time$
begin
  if not exists (
    select 1 from public.operation_incidents
    where id=current_setting('fia.incident_id')::uuid
      and status='resolved'
      and resolved_by='71000000-0000-0000-0000-000000000012'
      and resolved_at>statement_timestamp()-interval '1 minute'
      and resolution_note='Horario corregido y confirmado en ensayo CI'
  ) then
    raise exception 'INCIDENT_RESOLUTION_NOT_VERIFIED';
  end if;
end
$incident_was_resolved_by_owner_with_server_time$;

-- 8) Confirmations drive the next stages automatically through database triggers.
-- Seller terms and carrier pickup are recorded first; dispatch plus pickup
-- advances to transit, delivery advances to delivered, and buyer receipt closes.
set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
set role authenticated;
insert into public.operation_confirmations
  (operation_id,participant_role,confirmation_type,confirmed_by,idempotency_key,metadata)
values
  (current_setting('fia.operation_id')::uuid,'seller','terms',auth.uid(),
   '83000000-0000-0000-0000-000000000001','{"source":"ci_rehearsal"}'::jsonb);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000014';
insert into public.operation_confirmations
  (operation_id,participant_role,confirmation_type,confirmed_by,idempotency_key,metadata)
values
  (current_setting('fia.operation_id')::uuid,'carrier','pickup',auth.uid(),
   '83000000-0000-0000-0000-000000000002','{"source":"ci_rehearsal"}'::jsonb);

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000012';
insert into public.operation_confirmations
  (operation_id,participant_role,confirmation_type,confirmed_by,idempotency_key,metadata)
values
  (current_setting('fia.operation_id')::uuid,'seller','dispatch',auth.uid(),
   '83000000-0000-0000-0000-000000000006','{"source":"ci_rehearsal"}'::jsonb);

do $dispatch_and_pickup_advance_to_transit$
begin
  if not exists (
    select 1 from public.operations
    where id=current_setting('fia.operation_id')::uuid and status='in_transit'
  ) then
    raise exception 'DISPATCH_AND_PICKUP_DID_NOT_ADVANCE_TO_TRANSIT';
  end if;
end
$dispatch_and_pickup_advance_to_transit$;

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000014';
insert into public.operation_confirmations
  (operation_id,participant_role,confirmation_type,confirmed_by,idempotency_key,metadata)
values
  (current_setting('fia.operation_id')::uuid,'carrier','delivery',auth.uid(),
   '83000000-0000-0000-0000-000000000003','{"source":"ci_rehearsal"}'::jsonb);

do $carrier_delivery_advances_to_delivered$
begin
  if not exists (
    select 1 from public.operations
    where id=current_setting('fia.operation_id')::uuid and status='delivered'
  ) then
    raise exception 'CARRIER_DELIVERY_DID_NOT_ADVANCE_TO_DELIVERED';
  end if;
end
$carrier_delivery_advances_to_delivered$;

set request.jwt.claim.sub = '71000000-0000-0000-0000-000000000013';
insert into public.operation_confirmations
  (operation_id,participant_role,confirmation_type,confirmed_by,idempotency_key,metadata)
values
  (current_setting('fia.operation_id')::uuid,'buyer','receipt',auth.uid(),
   '83000000-0000-0000-0000-000000000004','{"source":"ci_rehearsal"}'::jsonb),
  (current_setting('fia.operation_id')::uuid,'buyer','completion',auth.uid(),
   '83000000-0000-0000-0000-000000000005','{"source":"ci_rehearsal"}'::jsonb);

do $buyer_receipt_advances_to_completed$
begin
  if not exists (
    select 1 from public.operations
    where id=current_setting('fia.operation_id')::uuid and status='completed'
  ) then
    raise exception 'BUYER_RECEIPT_DID_NOT_COMPLETE_OPERATION';
  end if;
end
$buyer_receipt_advances_to_completed$;
reset role;

-- 9) Final evidence: real (non-synthetic) operation, three accepted companies,
-- resolved incident, role-bound confirmations and a complete audit trail.
do $registration_to_closure_is_complete$
begin
  if not exists (
    select 1 from public.operations
    where id=current_setting('fia.operation_id')::uuid
      and status='completed' and version>=6 and is_synthetic=false
  ) then
    raise exception 'REAL_OPERATION_DID_NOT_REACH_COMPLETED';
  end if;

  if (
    select count(*) from public.operation_participants
    where operation_id=current_setting('fia.operation_id')::uuid
      and status='accepted' and accepted_by in (
        '71000000-0000-0000-0000-000000000012',
        '71000000-0000-0000-0000-000000000013',
        '71000000-0000-0000-0000-000000000014'
      )
  ) <> 3 then
    raise exception 'THREE_DISTINCT_PARTICIPANTS_NOT_ACCEPTED';
  end if;

  if (
    select count(*) from public.operation_confirmations
    where operation_id=current_setting('fia.operation_id')::uuid
  ) <> 6 then
    raise exception 'PARTICIPANT_CONFIRMATIONS_INCOMPLETE';
  end if;

  if (
    select count(*) from public.operation_audit_events
    where operation_id=current_setting('fia.operation_id')::uuid
      and event_type='participant.accepted'
  ) <> 3 then
    raise exception 'PARTICIPANT_ACCEPTANCE_AUDIT_INCOMPLETE';
  end if;

  if (
    select count(*) from public.operation_audit_events
    where operation_id=current_setting('fia.operation_id')::uuid
      and event_type='operation.transition'
  ) <> 1 then
    raise exception 'OPERATION_TRANSITION_AUDIT_INCOMPLETE';
  end if;

  if (
    select count(*) from public.operation_audit_events
    where operation_id=current_setting('fia.operation_id')::uuid
      and event_type='operation.accepted'
  ) <> 1 then
    raise exception 'AUTOMATIC_ACCEPTANCE_AUDIT_INCOMPLETE';
  end if;

  if exists (
    select 1 from public.operation_audit_events
    where operation_id=current_setting('fia.operation_id')::uuid
      and (event_hash is null or length(event_hash)<>64)
  ) then
    raise exception 'OPERATION_AUDIT_HASH_INVALID';
  end if;

  if (
    select count(*) from public.business_registration_requests
    where id in (
      current_setting('fia.seller_request_id')::uuid,
      current_setting('fia.buyer_request_id')::uuid,
      current_setting('fia.carrier_request_id')::uuid
    ) and status='approved' and organization_id is not null
  ) <> 3 then
    raise exception 'THREE_BUSINESS_REGISTRATIONS_NOT_APPROVED';
  end if;
end
$registration_to_closure_is_complete$;

\echo 'REGISTRATION_TO_CLOSURE_POSTGRES_INTEGRATION: PASS'
