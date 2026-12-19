begin;

create schema if not exists private;
grant usage on schema private to authenticated, service_role;
revoke all on schema private from anon;

alter table public.pilot_access_requests
  add column if not exists approval_source text;

alter table public.pilot_access_requests
  drop constraint if exists pilot_access_requests_check;

do $constraints$
begin
  if not exists (
    select 1 from pg_catalog.pg_constraint
    where conrelid='public.pilot_access_requests'::regclass
      and conname='pilot_access_requests_approval_source_check'
  ) then
    alter table public.pilot_access_requests
      add constraint pilot_access_requests_approval_source_check
      check (approval_source is null or approval_source in ('human','database_operator'));
  end if;
  if not exists (
    select 1 from pg_catalog.pg_constraint
    where conrelid='public.pilot_access_requests'::regclass
      and conname='pilot_access_requests_review_state_check'
  ) then
    alter table public.pilot_access_requests
      add constraint pilot_access_requests_review_state_check
      check (
        (status='pending' and reviewed_by is null and reviewed_at is null and approval_source is null)
        or (status='approved' and reviewed_at is not null and (
          (reviewed_by is not null and approval_source='human')
          or (reviewed_by is null and approval_source='database_operator')
        ))
        or (status='rejected' and reviewed_by is not null and reviewed_at is not null and approval_source='human')
        or (status='cancelled' and reviewed_at is not null)
      );
  end if;
end
$constraints$;

create table if not exists private.pilot_access_scopes (
  organization_id uuid primary key
    references public.organizations(id) on delete restrict,
  is_enabled boolean not null default false,
  created_at timestamptz not null default statement_timestamp(),
  updated_at timestamptz not null default statement_timestamp()
);

create table if not exists private.pilot_access_grants (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null
    references public.pilot_access_requests(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete cascade,
  organization_id uuid not null
    references public.organizations(id) on delete restrict,
  request_key uuid not null unique,
  approved_at timestamptz not null default statement_timestamp(),
  approved_by_db_role text not null,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  revoked_by_db_role text,
  revoke_reason text,
  expired_at timestamptz,
  constraint pilot_access_grants_request_id_key unique (request_id),
  constraint pilot_access_grants_expiry_check
    check (expires_at > approved_at and expires_at <= approved_at + interval '14 days'),
  constraint pilot_access_grants_revocation_check
    check (
      (revoked_at is null and revoked_by_db_role is null and revoke_reason is null)
      or (revoked_at is not null and revoked_by_db_role is not null and revoke_reason is not null)
    ),
  constraint pilot_access_grants_terminal_state_check
    check (not (revoked_at is not null and expired_at is not null))
);

create unique index if not exists pilot_access_grants_one_live_user_org
  on private.pilot_access_grants(user_id,organization_id)
  where revoked_at is null and expired_at is null;
create index if not exists pilot_access_grants_expiry_idx
  on private.pilot_access_grants(expires_at)
  where revoked_at is null and expired_at is null;

create table if not exists private.pilot_access_events (
  id bigint generated always as identity primary key,
  grant_id uuid not null
    references private.pilot_access_grants(id) on delete restrict,
  request_id uuid not null
    references public.pilot_access_requests(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete restrict,
  organization_id uuid not null
    references public.organizations(id) on delete restrict,
  event_type text not null
    check (event_type in ('granted','revoked','expired')),
  actor_db_role text not null,
  request_key uuid not null unique,
  event_data jsonb not null default '{}'::jsonb
    check (jsonb_typeof(event_data)='object'),
  created_at timestamptz not null default statement_timestamp()
);

-- Use stable synthetic demo codes; organization UUIDs are generated per environment.
insert into private.pilot_access_scopes(organization_id,is_enabled)
select o.id,true
from public.organizations o
where o.is_synthetic=true
  and o.status='active'
  and o.demo_code in ('SYN-NARINO','SYN-RECALVO','SYN-AGRICOLA-MORENO')
on conflict (organization_id) do nothing;

alter table private.pilot_access_scopes enable row level security;
alter table private.pilot_access_grants enable row level security;
alter table private.pilot_access_events enable row level security;
revoke all on private.pilot_access_scopes, private.pilot_access_grants, private.pilot_access_events
  from public, anon, authenticated, service_role;

create or replace function private.is_enabled_pilot_scope(target_organization uuid)
returns boolean
language sql
stable
security definer
set search_path to ''
as $function$
  select target_organization is not null and exists (
    select 1
    from private.pilot_access_scopes s
    join public.organizations org
      on org.id = s.organization_id
     and org.is_synthetic = true
     and org.status = 'active'
    where s.organization_id = target_organization
      and s.is_enabled
  );
$function$;

create or replace function private.has_active_pilot_access(target_organization uuid)
returns boolean
language sql
stable
security definer
set search_path to ''
as $function$
  select (select auth.uid()) is not null
    and exists (
      select 1
      from private.pilot_access_scopes s
      join private.pilot_access_grants g
        on g.organization_id = s.organization_id
       and g.user_id = (select auth.uid())
      join public.organizations org
        on org.id = s.organization_id
       and org.status = 'active'
       and org.is_synthetic = true
      join public.organization_members om
        on om.organization_id = s.organization_id
       and om.user_id = (select auth.uid())
       and om.member_role = 'member'
       and om.status = 'active'
      join auth.users u
        on u.id = g.user_id
       and u.email_confirmed_at is not null
      where s.organization_id = target_organization
        and s.is_enabled
        and g.revoked_at is null
        and g.expired_at is null
        and g.expires_at > statement_timestamp()
    );
$function$;

create or replace function private.request_pilot_access(
  target_demo_code text,
  target_display_name text
)
returns public.pilot_access_requests
language plpgsql
security definer
set search_path to ''
as $function$
declare
  caller uuid := (select auth.uid());
  target_org uuid;
  result public.pilot_access_requests;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode = '42501';
  end if;
  if target_demo_code is null or target_display_name is null
     or pg_catalog.char_length(pg_catalog.btrim(target_display_name)) not between 2 and 120 then
    raise exception 'INVALID_DISPLAY_NAME_OR_ORGANIZATION' using errcode = '22023';
  end if;

  select o.id into target_org
  from public.organizations o
  where o.demo_code = target_demo_code
    and o.is_synthetic = true
    and o.status = 'active';

  if target_org is null then
    raise exception 'PILOT_ORGANIZATION_NOT_AVAILABLE' using errcode = '22023';
  end if;

  if not private.is_enabled_pilot_scope(target_org) then
    raise exception 'PILOT_ORGANIZATION_SCOPE_DISABLED' using errcode = '42501';
  end if;

  insert into public.profiles(user_id, display_name, platform_role)
  values (caller, pg_catalog.btrim(target_display_name), 'member')
  on conflict (user_id) do update
    set display_name = excluded.display_name,
        updated_at = pg_catalog.now()
    where profiles.user_id = caller;

  insert into public.pilot_access_requests(user_id, organization_id)
  values (caller, target_org)
  on conflict (user_id) where status = 'pending'
  do update set organization_id = excluded.organization_id,
                updated_at = pg_catalog.now()
  returning * into result;

  if result.id is null then
    raise exception 'PILOT_ACCESS_REQUEST_NOT_SAVED' using errcode = '23514';
  end if;
  return result;
end;
$function$;

create or replace function public.request_pilot_access(
  target_demo_code text,
  target_display_name text
)
returns public.pilot_access_requests
language plpgsql
security invoker
set search_path to ''
as $function$
declare
  result public.pilot_access_requests;
begin
  result := private.request_pilot_access(target_demo_code,target_display_name);
  return result;
end;
$function$;

create or replace function private.approve_pilot_access_request(
  target_request uuid,
  target_expires_at timestamptz,
  target_request_key uuid
)
returns uuid
language plpgsql
set search_path to ''
as $function$
declare
  request_row public.pilot_access_requests;
  existing_grant private.pilot_access_grants;
  created_grant private.pilot_access_grants;
  existing_membership public.organization_members;
  expired_grant private.pilot_access_grants;
  expired_event_key uuid;
begin
  if current_user <> 'postgres' then
    raise exception 'DATABASE_OPERATOR_REQUIRED' using errcode = '42501';
  end if;
  if target_request is null or target_request_key is null
     or target_expires_at is null
     or target_expires_at <= statement_timestamp()
     or target_expires_at > statement_timestamp() + interval '14 days' then
    raise exception 'INVALID_PILOT_GRANT_EXPIRY_OR_REQUEST' using errcode = '22023';
  end if;

  select * into request_row
  from public.pilot_access_requests
  where id = target_request
  for update;

  if not found then
    raise exception 'PILOT_ACCESS_REQUEST_NOT_FOUND' using errcode = 'P0002';
  end if;

  select * into existing_grant
  from private.pilot_access_grants
  where request_id = target_request
  for update;

  if found then
    if existing_grant.request_key = target_request_key
       and existing_grant.expires_at = target_expires_at then
      return existing_grant.id;
    end if;
    raise exception 'PILOT_ACCESS_REQUEST_ALREADY_GRANTED' using errcode = '23505';
  end if;

  if request_row.status <> 'pending'
     or request_row.requested_member_role <> 'member' then
    raise exception 'PILOT_ACCESS_REQUEST_NOT_PENDING_MEMBER' using errcode = '23514';
  end if;

  if not private.is_enabled_pilot_scope(request_row.organization_id) then
    raise exception 'PILOT_ORGANIZATION_SCOPE_DISABLED' using errcode = '42501';
  end if;

  if not exists (
    select 1 from auth.users u
    where u.id = request_row.user_id
      and u.email_confirmed_at is not null
  ) then
    raise exception 'VERIFIED_EMAIL_REQUIRED' using errcode = '42501';
  end if;

  for expired_grant in
    select *
    from private.pilot_access_grants
    where user_id = request_row.user_id
      and organization_id = request_row.organization_id
      and revoked_at is null
      and expired_at is null
      and expires_at <= statement_timestamp()
    for update
  loop
    update private.pilot_access_grants
    set expired_at = statement_timestamp()
    where id = expired_grant.id;

    expired_event_key := pg_catalog.gen_random_uuid();
    insert into private.pilot_access_events (
      grant_id, request_id, user_id, organization_id,
      event_type, actor_db_role, request_key, event_data
    )
    values (
      expired_grant.id, expired_grant.request_id, expired_grant.user_id,
      expired_grant.organization_id, 'expired', current_user,
      expired_event_key,
      pg_catalog.jsonb_build_object('expires_at', expired_grant.expires_at,
                                    'finalized_during_readmission', true)
    );
  end loop;

  update public.organization_members om
  set status = 'revoked'
  where om.organization_id = request_row.organization_id
    and om.user_id = request_row.user_id
    and om.member_role = 'member'
    and om.status = 'active'
    and exists (
      select 1
      from private.pilot_access_grants expired
      where expired.user_id = request_row.user_id
        and expired.organization_id = request_row.organization_id
        and expired.expired_at is not null
    )
    and not exists (
      select 1
      from private.pilot_access_grants live
      where live.user_id = request_row.user_id
        and live.organization_id = request_row.organization_id
        and live.revoked_at is null
        and live.expired_at is null
        and live.expires_at > statement_timestamp()
    );

  if exists (
    select 1
    from private.pilot_access_grants g
    where g.user_id = request_row.user_id
      and g.organization_id = request_row.organization_id
      and g.revoked_at is null
      and g.expired_at is null
      and g.expires_at > statement_timestamp()
  ) then
    raise exception 'PILOT_ACCESS_GRANT_ALREADY_ACTIVE' using errcode = '23505';
  end if;

  select * into existing_membership
  from public.organization_members om
  where om.organization_id = request_row.organization_id
    and om.user_id = request_row.user_id
  for update;

  if found then
    if existing_membership.member_role <> 'member'
       or existing_membership.status <> 'revoked'
       or not exists (
         select 1
         from private.pilot_access_grants prior
         where prior.user_id = request_row.user_id
           and prior.organization_id = request_row.organization_id
           and (prior.revoked_at is not null or prior.expired_at is not null)
       ) then
      raise exception 'ORGANIZATION_MEMBERSHIP_ALREADY_EXISTS' using errcode = '23505';
    end if;
  end if;

  insert into private.pilot_access_grants (
    request_id, user_id, organization_id, request_key,
    approved_by_db_role, expires_at
  )
  values (
    request_row.id, request_row.user_id, request_row.organization_id,
    target_request_key, current_user, target_expires_at
  )
  returning * into created_grant;

  if found then
    update public.organization_members
    set status = 'active'
    where organization_id = request_row.organization_id
      and user_id = request_row.user_id
      and member_role = 'member'
      and status = 'revoked';

    if not found then
      insert into public.organization_members (organization_id, user_id, member_role, status)
      values (request_row.organization_id, request_row.user_id, 'member', 'active');
    end if;
  end if;

  update public.pilot_access_requests
  set status = 'approved',
      reviewed_by = null,
      reviewed_at = statement_timestamp(),
      approval_source = 'database_operator',
      updated_at = statement_timestamp()
  where id = request_row.id;

  insert into private.pilot_access_events (
    grant_id, request_id, user_id, organization_id,
    event_type, actor_db_role, request_key, event_data
  )
  values (
    created_grant.id, request_row.id, request_row.user_id, request_row.organization_id,
    'granted', current_user, target_request_key,
    pg_catalog.jsonb_build_object('expires_at', target_expires_at,
                                  'approval_source', 'database_operator',
                                  'membership_reactivated', existing_membership.user_id is not null)
  );

  return created_grant.id;
end;
$function$;

create or replace function private.revoke_pilot_access(
  target_grant uuid,
  target_reason text,
  target_request_key uuid
)
returns uuid
language plpgsql
set search_path to ''
as $function$
declare
  grant_row private.pilot_access_grants;
  existing_event private.pilot_access_events;
begin
  if current_user <> 'postgres' then
    raise exception 'DATABASE_OPERATOR_REQUIRED' using errcode = '42501';
  end if;
  if target_grant is null or target_request_key is null
     or target_reason is null
     or char_length(pg_catalog.btrim(target_reason)) not between 3 and 500 then
    raise exception 'INVALID_PILOT_ACCESS_REVOCATION' using errcode = '22023';
  end if;

  select * into existing_event
  from private.pilot_access_events
  where request_key = target_request_key;

  if found then
    if existing_event.grant_id = target_grant and existing_event.event_type = 'revoked' then
      return target_grant;
    end if;
    raise exception 'PILOT_ACCESS_REQUEST_KEY_REUSED' using errcode = '22023';
  end if;

  select * into grant_row
  from private.pilot_access_grants
  where id = target_grant
  for update;

  if not found then
    raise exception 'PILOT_ACCESS_GRANT_NOT_FOUND' using errcode = 'P0002';
  end if;
  if grant_row.revoked_at is not null or grant_row.expired_at is not null
     or grant_row.expires_at <= statement_timestamp() then
    raise exception 'PILOT_ACCESS_GRANT_NOT_ACTIVE' using errcode = '23514';
  end if;

  update private.pilot_access_grants
  set revoked_at = statement_timestamp(),
      revoked_by_db_role = current_user,
      revoke_reason = pg_catalog.btrim(target_reason)
  where id = target_grant;

  if not exists (
    select 1 from private.pilot_access_grants other
    where other.user_id = grant_row.user_id
      and other.organization_id = grant_row.organization_id
      and other.id <> target_grant
      and other.revoked_at is null
      and other.expired_at is null
      and other.expires_at > statement_timestamp()
  ) then
    update public.organization_members
    set status = 'revoked'
    where organization_id = grant_row.organization_id
      and user_id = grant_row.user_id
      and member_role = 'member'
      and status = 'active';
  end if;

  insert into private.pilot_access_events (
    grant_id, request_id, user_id, organization_id,
    event_type, actor_db_role, request_key, event_data
  )
  values (
    grant_row.id, grant_row.request_id, grant_row.user_id, grant_row.organization_id,
    'revoked', current_user, target_request_key,
    pg_catalog.jsonb_build_object('reason', pg_catalog.btrim(target_reason))
  );

  return target_grant;
end;
$function$;

create or replace function private.record_expired_pilot_access()
returns integer
language plpgsql
set search_path to ''
as $function$
declare
  grant_row private.pilot_access_grants;
  recorded_count integer := 0;
  event_key uuid;
begin
  if current_user <> 'postgres' then
    raise exception 'DATABASE_OPERATOR_REQUIRED' using errcode = '42501';
  end if;

  for grant_row in
    select * from private.pilot_access_grants
    where revoked_at is null
      and expired_at is null
      and expires_at <= statement_timestamp()
    for update
  loop
    update private.pilot_access_grants
    set expired_at = statement_timestamp()
    where id = grant_row.id;

    if not exists (
      select 1 from private.pilot_access_grants other
      where other.user_id = grant_row.user_id
        and other.organization_id = grant_row.organization_id
        and other.id <> grant_row.id
        and other.revoked_at is null
        and other.expired_at is null
        and other.expires_at > statement_timestamp()
    ) then
      update public.organization_members
      set status = 'revoked'
      where organization_id = grant_row.organization_id
        and user_id = grant_row.user_id
        and member_role = 'member'
        and status = 'active';
    end if;

    event_key := pg_catalog.gen_random_uuid();
    insert into private.pilot_access_events (
      grant_id, request_id, user_id, organization_id,
      event_type, actor_db_role, request_key, event_data
    )
    values (
      grant_row.id, grant_row.request_id, grant_row.user_id, grant_row.organization_id,
      'expired', current_user, event_key,
      pg_catalog.jsonb_build_object('expires_at', grant_row.expires_at)
    );
    recorded_count := recorded_count + 1;
  end loop;

  return recorded_count;
end;
$function$;

revoke all on function private.is_enabled_pilot_scope(uuid) from public, anon;
grant execute on function private.is_enabled_pilot_scope(uuid) to authenticated;
revoke all on function private.has_active_pilot_access(uuid) from public, anon;
grant execute on function private.has_active_pilot_access(uuid) to authenticated;
revoke all on function private.request_pilot_access(text,text) from public, anon;
grant execute on function private.request_pilot_access(text,text) to authenticated;
revoke all on function private.approve_pilot_access_request(uuid,timestamptz,uuid)
  from public, anon, authenticated, service_role;
grant execute on function private.approve_pilot_access_request(uuid,timestamptz,uuid) to postgres;
revoke all on function private.revoke_pilot_access(uuid,text,uuid)
  from public, anon, authenticated, service_role;
grant execute on function private.revoke_pilot_access(uuid,text,uuid) to postgres;
revoke all on function private.record_expired_pilot_access()
  from public, anon, authenticated, service_role;
grant execute on function private.record_expired_pilot_access() to postgres;
revoke all on function public.request_pilot_access(text,text) from public, anon;
grant execute on function public.request_pilot_access(text,text) to authenticated, service_role;

commit;
