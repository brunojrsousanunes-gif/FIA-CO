begin;

-- An active membership is not sufficient when the organization itself is
-- suspended. Apply the same organization-state boundary to every operation
-- access decision and to finance authorization.
-- Treat organization membership as an authorization relationship only while
-- the organization itself is active. This also closes suspended-company reads
-- through organization, verification and provider-qualification RLS policies.
create or replace function private.is_org_member(target_org uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select (select auth.uid()) is not null and exists (
    select 1
    from public.organizations org
    join public.organization_members om
      on om.organization_id = org.id
    where org.id = target_org
      and org.status = 'active'
      and om.user_id = (select auth.uid())
      and om.status = 'active'
  );
$function$;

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
           on om.organization_id = o.owner_organization_id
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
           on om.organization_id = op.organization_id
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
      on om.organization_id = o.owner_organization_id
     and om.user_id = (select auth.uid())
     and om.status = 'active'
    where o.id = target_operation
      and o.created_by = (select auth.uid())
      and o.status in ('draft','invited','accepted','blocked')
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
    from public.organizations org
    join public.organization_members om
      on om.organization_id = org.id
    where org.id = target_org
      and org.status = 'active'
      and om.user_id = (select auth.uid())
      and om.status = 'active'
      and om.member_role in ('admin','ceo')
  );
$function$;

-- Re-check the organization's status after taking the operation lock and hold
-- a share lock on the organization until commit. This serializes acceptance
-- against a concurrent organization suspension.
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
    where op.operation_id = target_operation
      and op.participant_role = target_role
      and om.user_id = caller
      and om.status = 'active'
  ) then
    raise exception 'INVITATION_NOT_ACCESSIBLE' using errcode='42501';
  end if;

  perform 1 from public.operations o
  where o.id = target_operation
  for update;
  if not found then
    raise exception 'OPERATION_NOT_FOUND' using errcode='P0002';
  end if;

  perform 1
  from public.operation_participants op
  join public.organizations org on org.id = op.organization_id
  where op.operation_id = target_operation
    and op.participant_role = target_role
    and org.status = 'active'
  for share of org;
  if not found then
    raise exception 'INVITATION_NOT_ACCESSIBLE' using errcode='42501';
  end if;

  select op.* into participant
  from public.operation_participants op
  join public.organizations org
    on org.id = op.organization_id
   and org.status = 'active'
  join public.organization_members om
    on om.organization_id = op.organization_id
  where op.operation_id = target_operation
    and op.participant_role = target_role
    and om.user_id = caller
    and om.status = 'active'
  for update of op;

  if not found then
    raise exception 'INVITATION_NOT_ACCESSIBLE' using errcode='42501';
  end if;

  select e.* into existing_event
  from public.operation_audit_events e
  where e.operation_id = target_operation
    and e.request_id = request_key;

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
  where e.operation_id = target_operation
    and e.request_id = request_key;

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
