begin;

-- Evidence tied to a participant role must belong to an active organization.
-- Keep the generic shared-document path unchanged; it is still guarded by
-- operation-level access through the table's RLS policy.
create or replace function private.validate_evidence_role()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  allowed boolean;
begin
  if new.evidence_type = 'document' then
    return new;
  end if;

  select exists (
    select 1
    from public.operation_participants p
    join public.organizations org
      on org.id = p.organization_id
     and org.status = 'active'
    join public.organization_members om
      on om.organization_id = p.organization_id
    where p.operation_id = new.operation_id
      and om.user_id = new.uploaded_by
      and om.status = 'active'
      and p.status in ('invited','accepted')
      and (
        (new.evidence_type = 'pre_dispatch_photo' and p.participant_role = 'seller')
        or (new.evidence_type in ('pickup_photo','delivery_photo') and p.participant_role = 'carrier')
        or (new.evidence_type = 'receipt_photo' and p.participant_role = 'buyer')
      )
  ) into allowed;

  if not allowed then
    raise exception 'EVIDENCE_ROLE_NOT_ALLOWED' using errcode = '42501';
  end if;
  return new;
end;
$function$;

-- Trust is a shared-operation capability, so a verified profile cannot
-- outlive the organization's active lifecycle state.
create or replace function private.organization_has_trust_level(
  target_organization uuid,
  required_level text
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select exists (
    select 1
    from private.organization_security_profiles p
    join public.organizations org
      on org.id = p.organization_id
     and org.status = 'active'
    where p.organization_id = target_organization
      and p.verification_status = 'verified'
      and p.verified_at <= statement_timestamp()
      and p.valid_until > statement_timestamp()
      and case required_level
        when 'L1_ISOLATED' then p.trust_level in ('L1_ISOLATED','L2_VERIFIED','L3_SHARED','L4_ADVANCED')
          and coalesce((p.verified_controls->>'organizationIdentified')::boolean,false)
          and coalesce((p.verified_controls->>'termsAccepted')::boolean,false)
          and coalesce((p.verified_controls->>'tenantBoundaryReady')::boolean,false)
          and coalesce((p.verified_controls->>'auditReady')::boolean,false)
          and coalesce((p.verified_controls->>'incidentContactDefined')::boolean,false)
        when 'L2_VERIFIED' then p.trust_level in ('L2_VERIFIED','L3_SHARED','L4_ADVANCED')
          and coalesce((p.verified_controls->>'organizationIdentified')::boolean,false)
          and coalesce((p.verified_controls->>'termsAccepted')::boolean,false)
          and coalesce((p.verified_controls->>'tenantBoundaryReady')::boolean,false)
          and coalesce((p.verified_controls->>'auditReady')::boolean,false)
          and coalesce((p.verified_controls->>'incidentContactDefined')::boolean,false)
          and coalesce((p.verified_controls->>'identityVerified')::boolean,false)
          and coalesce((p.verified_controls->>'strongAuthenticationReady')::boolean,false)
          and coalesce((p.verified_controls->>'secretsManaged')::boolean,false)
          and coalesce((p.verified_controls->>'dataMinimizationReady')::boolean,false)
          and coalesce((p.verified_controls->>'retentionPolicyReady')::boolean,false)
          and coalesce((p.verified_controls->>'securityTestsPassed')::boolean,false)
        when 'L3_SHARED' then p.trust_level in ('L3_SHARED','L4_ADVANCED')
          and coalesce((p.verified_controls->>'organizationIdentified')::boolean,false)
          and coalesce((p.verified_controls->>'termsAccepted')::boolean,false)
          and coalesce((p.verified_controls->>'tenantBoundaryReady')::boolean,false)
          and coalesce((p.verified_controls->>'auditReady')::boolean,false)
          and coalesce((p.verified_controls->>'incidentContactDefined')::boolean,false)
          and coalesce((p.verified_controls->>'identityVerified')::boolean,false)
          and coalesce((p.verified_controls->>'strongAuthenticationReady')::boolean,false)
          and coalesce((p.verified_controls->>'secretsManaged')::boolean,false)
          and coalesce((p.verified_controls->>'dataMinimizationReady')::boolean,false)
          and coalesce((p.verified_controls->>'retentionPolicyReady')::boolean,false)
          and coalesce((p.verified_controls->>'securityTestsPassed')::boolean,false)
          and coalesce((p.verified_controls->>'dataPermitsReady')::boolean,false)
          and coalesce((p.verified_controls->>'grantExpiryReady')::boolean,false)
          and coalesce((p.verified_controls->>'grantRevocationReady')::boolean,false)
          and coalesce((p.verified_controls->>'partnerIdentityVerified')::boolean,false)
          and coalesce((p.verified_controls->>'purposeLimitationReady')::boolean,false)
          and coalesce((p.verified_controls->>'crossOrgIsolationTestsPassed')::boolean,false)
        when 'L4_ADVANCED' then p.trust_level = 'L4_ADVANCED'
          and coalesce((p.verified_controls->>'legalRoleValidated')::boolean,false)
          and coalesce((p.verified_controls->>'processorTermsReady')::boolean,false)
          and coalesce((p.verified_controls->>'subprocessorsDocumented')::boolean,false)
          and coalesce((p.verified_controls->>'personalDataWorkflowReviewed')::boolean,false)
          and coalesce((p.verified_controls->>'enhancedSecurityReviewPassed')::boolean,false)
          and coalesce((p.verified_controls->>'regulatedProviderGateReady')::boolean,false)
        else false
      end
      and (
        required_level not in ('L3_SHARED','L4_ADVANCED')
        or exists (
          select 1
          from private.organization_l3_authorization_events latest
          where latest.organization_id = target_organization
            and latest.action = 'authorized'
            and latest.valid_until > statement_timestamp()
            and exists (
              select 1
              from private.organization_l3_authority_verifications authority
              where authority.id = latest.authority_verification_id
                and authority.verification_status = 'verified'
                and authority.verified_at <= statement_timestamp()
                and authority.valid_until > statement_timestamp()
            )
            and not exists (
              select 1
              from private.organization_l3_authorization_events newer
              where newer.organization_id = latest.organization_id
                and (newer.created_at,newer.id) > (latest.created_at,latest.id)
            )
        )
      )
  );
$function$;

-- A live membership is not sufficient when the organization itself is
-- suspended or closed. Keep operation access, role checks and finance access
-- behind the organization's active lifecycle state.
create or replace function private.can_access_operation(target_operation uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select (select auth.uid()) is not null
     and (
       exists (
         select 1
         from public.operations o
         join public.organizations org
           on org.id = o.owner_organization_id
          and org.status = 'active'
         join public.organization_members om
           on om.organization_id = org.id
          and om.user_id = (select auth.uid())
          and om.status = 'active'
         where o.id = target_operation
           and o.created_by = (select auth.uid())
       )
       or exists (
         select 1
         from public.operation_participants op
         join public.organizations org
           on org.id = op.organization_id
          and org.status = 'active'
         join public.organization_members om
           on om.organization_id = org.id
          and om.user_id = (select auth.uid())
          and om.status = 'active'
         where op.operation_id = target_operation
           and op.status in ('invited','accepted')
       )
     );
$function$;

create or replace function private.can_manage_operation(target_operation uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select (select auth.uid()) is not null and exists (
    select 1
    from public.operations o
    join public.organizations org
      on org.id = o.owner_organization_id
     and org.status = 'active'
    join public.organization_members om
      on om.organization_id = org.id
     and om.user_id = (select auth.uid())
     and om.status = 'active'
    where o.id = target_operation
      and o.created_by = (select auth.uid())
      and o.status in ('draft','invited','accepted','blocked')
  );
$function$;

create or replace function private.has_operation_role(
  target_operation uuid,
  target_role text
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select (select auth.uid()) is not null and exists (
    select 1
    from public.operation_participants op
    join public.organizations org
      on org.id = op.organization_id
     and org.status = 'active'
    join public.organization_members om
      on om.organization_id = op.organization_id
     and om.user_id = (select auth.uid())
     and om.status = 'active'
    where op.operation_id = target_operation
      and op.participant_role = target_role
      and op.status = 'accepted'
      and op.accepted_by = (select auth.uid())
      and private.organization_has_trust_level(op.organization_id, 'L3_SHARED')
  );
$function$;

create or replace function private.is_org_finance_manager(target_org uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select (select auth.uid()) is not null and exists (
    select 1
    from public.organization_members om
    join public.organizations org
      on org.id = om.organization_id
     and org.status = 'active'
    where om.organization_id = target_org
      and om.user_id = (select auth.uid())
      and om.status = 'active'
      and om.member_role in ('admin','ceo')
  );
$function$;

-- A notification addressed to an organization is visible only while both
-- the user's membership and the recipient organization's lifecycle are active.
-- Operation access alone is insufficient for a user with memberships in several
-- participating companies: it must not expose notices for a suspended tenant.
drop policy if exists notifications_recipient_select on public.operation_notifications;
create policy notifications_recipient_select
on public.operation_notifications
for select
to authenticated
using (
  (select private.can_access_operation(operation_id))
  and (
    recipient_organization_id is null
    or exists (
      select 1
      from public.organization_members om
      join public.organizations org
        on org.id = om.organization_id
       and org.status = 'active'
      where om.organization_id = operation_notifications.recipient_organization_id
        and om.user_id = (select auth.uid())
        and om.status = 'active'
    )
  )
);

-- Re-check both organization lifecycle and active membership before and after
-- acquiring the operation/participant locks.
create or replace function public.accept_operation_invitation(
  target_operation uuid,
  target_role text,
  request_key uuid
)
returns public.operation_participants
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  participant public.operation_participants;
  existing_event public.operation_audit_events;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_operation is null or request_key is null then
    raise exception 'OPERATION_AND_REQUEST_KEY_REQUIRED' using errcode='22023';
  end if;
  if target_role is null or target_role not in ('seller','buyer','carrier') then
    raise exception 'INVALID_ROLE' using errcode='22023';
  end if;

  if not exists (
    select 1
    from public.operation_participants op
    join public.organizations org
      on org.id = op.organization_id
     and org.status = 'active'
    join public.organization_members om
      on om.organization_id = op.organization_id
     and om.user_id = caller
     and om.status = 'active'
    where op.operation_id = target_operation
      and op.participant_role = target_role
  ) then
    raise exception 'INVITATION_NOT_ACCESSIBLE' using errcode='42501';
  end if;

  perform 1 from public.operations o
  where o.id = target_operation
  for update;
  if not found then
    raise exception 'OPERATION_NOT_FOUND' using errcode='P0002';
  end if;

  select op.* into participant
  from public.operation_participants op
  join public.organizations org
    on org.id = op.organization_id
   and org.status = 'active'
  join public.organization_members om
    on om.organization_id = op.organization_id
   and om.user_id = caller
   and om.status = 'active'
  where op.operation_id = target_operation
    and op.participant_role = target_role
  for update of op;

  if not found then
    raise exception 'INVITATION_NOT_ACCESSIBLE' using errcode='42501';
  end if;

  select e.* into existing_event
  from public.operation_audit_events e
  where e.operation_id = target_operation and e.request_id = request_key;

  if found and (
    existing_event.event_type <> 'participant.accepted'
    or existing_event.actor_id is distinct from caller
    or existing_event.event_data->>'role' is distinct from target_role
  ) then
    raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
  end if;

  if participant.status = 'accepted' then
    if participant.accepted_by is null then
      raise exception 'LEGACY_ACCEPTANCE_REQUIRES_REVALIDATION' using errcode='42501';
    elsif participant.accepted_by is distinct from caller then
      raise exception 'ROLE_ALREADY_BOUND' using errcode='42501';
    end if;
    return participant;
  end if;

  -- One human account may represent only one company role in the same
  -- three-party operation. The operation row is already locked above, so
  -- concurrent attempts to accept different roles serialize here.
  if exists (
    select 1
    from public.operation_participants other_role
    where other_role.operation_id = target_operation
      and other_role.status = 'accepted'
      and other_role.accepted_by = caller
      and other_role.participant_role <> target_role
  ) then
    raise exception 'IDENTITY_ALREADY_BOUND_TO_ANOTHER_ROLE' using errcode='42501';
  end if;

  if participant.status <> 'invited' then
    raise exception 'INVITATION_NOT_PENDING' using errcode='22023';
  end if;
  if existing_event.id is not null then
    raise exception 'INVITATION_AUDIT_STATE_MISMATCH' using errcode='23514';
  end if;

  update public.operation_participants
  set status = 'accepted',
      accepted_at = clock_timestamp(),
      accepted_by = caller
  where id = participant.id
  returning * into participant;

  perform private.append_operation_audit(
    target_operation,
    'participant.accepted',
    caller,
    jsonb_build_object('role', target_role),
    request_key
  );

  select e.* into existing_event
  from public.operation_audit_events e
  where e.operation_id = target_operation and e.request_id = request_key;

  if not found
     or existing_event.event_type <> 'participant.accepted'
     or existing_event.actor_id is distinct from caller
     or existing_event.event_data->>'role' is distinct from target_role then
    raise exception 'INVITATION_AUDIT_WRITE_FAILED' using errcode='23514';
  end if;

  return participant;
end;
$function$;

commit;
