begin;

-- Company administrator appointments require the same verified-account
-- prerequisite used by platform and L3 authority appointments.
create or replace function public.authorize_organization_admin(
  target_organization uuid,
  target_user uuid,
  decision text,
  target_request_key uuid
) returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  target_email text;
  organization_status text;
  previous_role text;
  new_role text;
  existing_event private.organization_admin_authorization_events;
  event_id uuid;
begin
  if caller is null then raise exception 'AUTH_REQUIRED' using errcode = '42501'; end if;
  if not private.is_platform_ceo() then
    raise exception 'PLATFORM_CEO_REQUIRED' using errcode = '42501';
  end if;
  if target_organization is null or target_user is null or target_request_key is null
     or decision is null or decision not in ('grant','revoke') then
    raise exception 'ORGANIZATION_ADMIN_DECISION_INVALID' using errcode = '22023';
  end if;

  select lower(u.email) into target_email
  from auth.users u
  where u.id = target_user and u.email_confirmed_at is not null
  for update;
  if not found or target_email is null then
    raise exception 'TARGET_USER_VERIFIED_EMAIL_REQUIRED' using errcode = '42501';
  end if;

  select o.status into organization_status
  from public.organizations o
  where o.id = target_organization
  for update;
  if not found or organization_status <> 'active' then
    raise exception 'ORGANIZATION_NOT_ACTIVE' using errcode = '42501';
  end if;

  select om.member_role into previous_role
  from public.organization_members om
  where om.organization_id = target_organization
    and om.user_id = target_user
    and om.status = 'active'
  for update;
  if not found then
    raise exception 'ACTIVE_ORGANIZATION_MEMBERSHIP_REQUIRED' using errcode = '42501';
  end if;

  select e.* into existing_event
  from private.organization_admin_authorization_events e
  where e.request_key = target_request_key;

  if found then
    if existing_event.organization_id <> target_organization
       or existing_event.target_user_id <> target_user
       or existing_event.actor_id <> caller
       or existing_event.action <> (case when decision = 'grant' then 'granted' else 'revoked' end) then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode = '22023';
    end if;
    return existing_event.id;
  end if;

  if decision = 'grant' then
    if previous_role <> 'member' then
      raise exception 'TARGET_MUST_BE_ACTIVE_MEMBER' using errcode = '22023';
    end if;
    new_role := 'admin';
  else
    if previous_role <> 'admin' then
      raise exception 'TARGET_NOT_ORGANIZATION_ADMIN' using errcode = '22023';
    end if;
    new_role := 'member';
  end if;

  -- Record the CEO authorization before changing the role. The role guard
  -- validates this event inside the same transaction; both statements are atomic.
  insert into private.organization_admin_authorization_events
    (organization_id,target_user_id,actor_id,action,previous_role,new_role,request_key)
  values
    (target_organization,target_user,caller,
     case when decision = 'grant' then 'granted' else 'revoked' end,
     previous_role,new_role,target_request_key)
  returning id into event_id;

  update public.organization_members
  set member_role = new_role
  where organization_id = target_organization and user_id = target_user;

  return event_id;
end;
$function$;

revoke all on function public.authorize_organization_admin(uuid,uuid,text,uuid)
  from public, anon;
grant execute on function public.authorize_organization_admin(uuid,uuid,text,uuid)
  to authenticated;

commit;
