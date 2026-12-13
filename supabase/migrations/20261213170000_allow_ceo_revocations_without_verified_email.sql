begin;

-- Email verification gates new appointments, never revocation by the CEO.
create or replace function public.authorize_platform_admin(
  target_user uuid,
  decision text,
  target_request_key uuid
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  target_email text;
  previous_role text;
  new_role text;
  existing_event private.platform_admin_authorization_events;
  event_id uuid;
begin
  if caller is null then raise exception 'AUTH_REQUIRED' using errcode = '42501'; end if;
  if not private.is_platform_ceo() then
    raise exception 'PLATFORM_CEO_REQUIRED' using errcode = '42501';
  end if;
  if target_user is null or target_request_key is null
     or decision is null or decision not in ('grant','revoke') then
    raise exception 'PLATFORM_ADMIN_DECISION_INVALID' using errcode = '22023';
  end if;

  if decision = 'grant' then
    select lower(u.email) into target_email
    from auth.users u
    where u.id = target_user and u.email_confirmed_at is not null
    for update;
    if not found or target_email is null then
      raise exception 'TARGET_USER_VERIFIED_EMAIL_REQUIRED' using errcode = '42501';
    end if;
  end if;

  select p.platform_role into previous_role
  from public.profiles p
  where p.user_id = target_user
  for update;
  if not found then raise exception 'TARGET_PROFILE_REQUIRED' using errcode = 'P0002'; end if;

  select e.* into existing_event
  from private.platform_admin_authorization_events e
  where e.request_key = target_request_key;

  if found then
    if existing_event.target_user_id <> target_user
       or existing_event.actor_id <> caller
       or existing_event.action <> (case when decision = 'grant' then 'granted' else 'revoked' end) then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode = '22023';
    end if;
    return existing_event.id;
  end if;

  if decision = 'grant' then
    if previous_role = 'admin' then
      raise exception 'TARGET_ALREADY_PLATFORM_ADMIN' using errcode = '22023';
    end if;
    if previous_role <> 'member' then
      raise exception 'TARGET_MUST_BE_PLATFORM_MEMBER' using errcode = '22023';
    end if;
    new_role := 'admin';
  else
    if exists (
      select 1 from private.platform_authorities a
      where a.authority_key = 'platform_ceo' and a.user_id = target_user
    ) then
      raise exception 'PLATFORM_CEO_CANNOT_BE_REVOKED_HERE' using errcode = '42501';
    end if;
    if previous_role <> 'admin' then
      raise exception 'TARGET_NOT_PLATFORM_ADMIN' using errcode = '22023';
    end if;
    new_role := 'member';
  end if;

  -- Record the CEO authorization before changing the role. The role guard
  -- validates this event inside the same transaction; any later failure rolls
  -- back both the event and the role update.
  insert into private.platform_admin_authorization_events
    (target_user_id,actor_id,action,previous_role,new_role,request_key)
  values
    (target_user,caller,
     case when decision = 'grant' then 'granted' else 'revoked' end,
     previous_role,new_role,target_request_key)
  returning id into event_id;

  update public.profiles
  set platform_role = new_role, updated_at = statement_timestamp()
  where user_id = target_user;

  return event_id;
end;
$function$;

create or replace function public.authorize_platform_team_role(
  target_user uuid,
  target_role text,
  decision text,
  reason text,
  target_request_key uuid
) returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  target_email text;
  current_membership private.platform_team_memberships;
  previous_role text;
  next_role text;
  membership_found boolean := false;
  normalized_reason text := nullif(btrim(reason),'');
  normalized_decision text := lower(btrim(decision));
  existing_event private.platform_team_appointment_events;
  event_id uuid;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if not private.is_platform_ceo() then
    raise exception 'PLATFORM_CEO_REQUIRED' using errcode='42501';
  end if;
  if target_user is null or target_request_key is null
     or target_role is null
     or target_role not in ('principal_administrator','administrator','staff')
     or normalized_decision is null or normalized_decision not in ('grant','revoke')
     or normalized_reason is null
     or char_length(normalized_reason) not between 3 and 240 then
    raise exception 'PLATFORM_TEAM_ROLE_INPUT_INVALID' using errcode='22023';
  end if;

  if normalized_decision='grant' then
    select lower(u.email) into target_email
    from auth.users u
    where u.id=target_user and u.email_confirmed_at is not null
    for update;
    if not found or target_email is null then
      raise exception 'TARGET_USER_VERIFIED_EMAIL_REQUIRED' using errcode='42501';
    end if;
  end if;

  select m.* into current_membership
  from private.platform_team_memberships m
  where m.user_id=target_user
  for update;

  membership_found := found;
  if membership_found then previous_role := current_membership.role; end if;

  select e.* into existing_event
  from private.platform_team_appointment_events e
  where e.request_key=target_request_key;
  if found then
    if existing_event.target_user_id is distinct from target_user
       or existing_event.actor_id is distinct from caller
       or existing_event.target_role is distinct from target_role
       or existing_event.action is distinct from (case when normalized_decision='grant' then 'granted' else 'revoked' end)
       or existing_event.reason is distinct from normalized_reason then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;
    return existing_event.id;
  end if;

  if normalized_decision='grant' then
    if membership_found and current_membership.status='active' then
      raise exception 'PLATFORM_TEAM_MEMBER_ALREADY_ACTIVE' using errcode='23505';
    end if;
    if target_role='principal_administrator' and exists (
      select 1 from private.platform_team_memberships m
      where m.role='principal_administrator' and m.status='active'
        and m.user_id<>target_user
    ) then
      raise exception 'PLATFORM_PRINCIPAL_ADMINISTRATOR_ALREADY_ASSIGNED' using errcode='23505';
    end if;
    next_role := target_role;
  else
    if not membership_found or current_membership.status<>'active'
       or current_membership.role<>target_role then
      raise exception 'PLATFORM_TEAM_ROLE_NOT_ACTIVE' using errcode='22023';
    end if;
    next_role := null;
  end if;

  insert into private.platform_team_appointment_events
    (target_user_id,actor_id,target_role,action,previous_role,new_role,reason,request_key)
  values
    (target_user,caller,target_role,
     case when normalized_decision='grant' then 'granted' else 'revoked' end,
     previous_role,next_role,normalized_reason,target_request_key)
  returning id into event_id;

  if normalized_decision='grant' then
    if current_membership.user_id is null then
      insert into private.platform_team_memberships
        (user_id,role,status,appointed_by,appointed_at,updated_at,revoked_at)
      values
        (target_user,target_role,'active',caller,statement_timestamp(),statement_timestamp(),null);
    else
      update private.platform_team_memberships
      set role=target_role,status='active',appointed_by=caller,
          appointed_at=statement_timestamp(),updated_at=statement_timestamp(),revoked_at=null
      where user_id=target_user;
    end if;
  else
    update private.platform_team_memberships
    set status='revoked',updated_at=statement_timestamp(),revoked_at=statement_timestamp()
    where user_id=target_user;
  end if;

  return event_id;
end;
$function$;

create or replace function public.authorize_organization_l3_authority(
  target_organization uuid,
  target_user uuid,
  target_authority_type text,
  decision text,
  evidence_ref text,
  authority_valid_until timestamptz,
  target_request_key uuid
) returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  org_status text;
  org_is_synthetic boolean;
  previous_role text;
  next_role text;
  normalized_evidence text := nullif(btrim(evidence_ref),'');
  existing_event private.organization_l3_authority_appointment_events;
  event_id uuid;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if not private.is_platform_ceo() then
    raise exception 'PLATFORM_CEO_REQUIRED' using errcode='42501';
  end if;
  if target_organization is null or target_user is null or target_request_key is null
     or target_authority_type is null or target_authority_type not in ('ceo','zone_manager')
     or decision is null or decision not in ('grant','revoke')
     or normalized_evidence is null
     or char_length(normalized_evidence) not between 3 and 240 then
    raise exception 'ORGANIZATION_AUTHORITY_INPUT_INVALID' using errcode='22023';
  end if;

  select o.status,o.is_synthetic into org_status,org_is_synthetic
  from public.organizations o
  where o.id=target_organization
  for update;
  if not found or org_status <> 'active' or org_is_synthetic then
    raise exception 'ORGANIZATION_NOT_ACTIVE_REAL_COMPANY_REQUIRED' using errcode='42501';
  end if;
  if not exists (
    select 1 from public.business_registration_requests r
    where r.organization_id=target_organization and r.status='approved'
  ) then
    raise exception 'ORGANIZATION_CEO_APPROVAL_REQUIRED' using errcode='42501';
  end if;

  select om.member_role into previous_role
  from public.organization_members om
  where om.organization_id=target_organization
    and om.user_id=target_user
    and om.status='active'
  for update;
  if not found then
    raise exception 'ACTIVE_ORGANIZATION_MEMBERSHIP_REQUIRED' using errcode='42501';
  end if;
  if decision='grant' then
    if not exists (
      select 1 from auth.users u
      where u.id=target_user and u.email_confirmed_at is not null
    ) then
      raise exception 'TARGET_USER_VERIFIED_EMAIL_REQUIRED' using errcode='42501';
    end if;
  end if;

  select e.* into existing_event
  from private.organization_l3_authority_appointment_events e
  where e.request_key=target_request_key;
  if found then
    if existing_event.organization_id is distinct from target_organization
       or existing_event.target_user_id is distinct from target_user
       or existing_event.actor_id is distinct from caller
       or existing_event.authority_type is distinct from target_authority_type
       or existing_event.action is distinct from (case when decision='grant' then 'granted' else 'revoked' end)
       or existing_event.evidence_ref is distinct from normalized_evidence
       or existing_event.valid_until is distinct from authority_valid_until then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;
    return existing_event.id;
  end if;

  next_role := case when target_authority_type='ceo' then 'ceo' else 'manager' end;

  if decision='grant' then
    if previous_role <> 'member' then
      raise exception 'TARGET_MUST_BE_ACTIVE_BASIC_MEMBER' using errcode='22023';
    end if;
    if authority_valid_until is null
       or authority_valid_until <= statement_timestamp()
       or authority_valid_until > statement_timestamp()+interval '365 days' then
      raise exception 'INVALID_AUTHORITY_EXPIRY' using errcode='22023';
    end if;
    if target_authority_type='ceo' and exists (
      select 1 from public.organization_members om
      where om.organization_id=target_organization
        and om.status='active'
        and om.member_role='ceo'
        and om.user_id<>target_user
    ) then
      raise exception 'ORGANIZATION_CEO_ALREADY_ASSIGNED' using errcode='23505';
    end if;
  else
    if previous_role <> next_role then
      raise exception 'TARGET_AUTHORITY_ROLE_NOT_ACTIVE' using errcode='22023';
    end if;
    if authority_valid_until is not null then
      raise exception 'REVOCATION_EXPIRY_MUST_BE_NULL' using errcode='22023';
    end if;
    next_role := 'member';
  end if;

  insert into private.organization_l3_authority_appointment_events
    (organization_id,target_user_id,actor_id,authority_type,action,
     previous_role,new_role,evidence_ref,valid_until,request_key)
  values
    (target_organization,target_user,caller,target_authority_type,
     case when decision='grant' then 'granted' else 'revoked' end,
     previous_role,next_role,normalized_evidence,authority_valid_until,target_request_key)
  returning id into event_id;

  update public.organization_members
  set member_role=next_role
  where organization_id=target_organization
    and user_id=target_user
    and status='active';

  if decision='grant' then
    insert into private.organization_l3_authority_verifications
      (organization_id,user_id,authority_type,verification_status,evidence_ref,
       verified_by,verified_at,valid_until)
    values
      (target_organization,target_user,target_authority_type,'verified',normalized_evidence,
       caller,statement_timestamp(),authority_valid_until);
  else
    update private.organization_l3_authority_verifications v
    set verification_status='revoked',updated_at=statement_timestamp()
    where organization_id=target_organization
      and user_id=target_user
      and v.authority_type=target_authority_type
      and verification_status<>'revoked';
  end if;

  return event_id;
end;
$function$;

revoke all on function public.authorize_platform_admin(uuid,text,uuid) from public, anon;
grant execute on function public.authorize_platform_admin(uuid,text,uuid) to authenticated;

revoke all on function public.authorize_platform_team_role(uuid,text,text,text,uuid) from public, anon;
grant execute on function public.authorize_platform_team_role(uuid,text,text,text,uuid) to authenticated;

revoke all on function public.authorize_organization_l3_authority(uuid,uuid,text,text,text,timestamptz,uuid) from public, anon;
grant execute on function public.authorize_organization_l3_authority(uuid,uuid,text,text,text,timestamptz,uuid) to authenticated;

commit;