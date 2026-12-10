begin;

-- Platform CEO identity is fixed by a verified Supabase Auth email.
-- Email text alone is never sufficient: the caller must be auth.uid() and
-- the matching auth.users row must have email_confirmed_at set.
create table private.platform_authority_identities (
  authority_key text primary key check (authority_key = 'platform_ceo'),
  verified_email text not null unique check (verified_email = lower(btrim(verified_email))),
  created_at timestamptz not null default statement_timestamp()
);
insert into private.platform_authority_identities(authority_key, verified_email)
values ('platform_ceo', 'brunojrsousanunes@gmail.com')
on conflict (authority_key) do update
set verified_email = excluded.verified_email
where private.platform_authority_identities.verified_email = excluded.verified_email;

alter table private.platform_authority_identities enable row level security;
revoke all on private.platform_authority_identities from public, anon, authenticated;

create table private.organization_admin_authorization_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete restrict,
  target_user_id uuid not null references auth.users(id) on delete restrict,
  actor_id uuid not null references auth.users(id) on delete restrict,
  action text not null check (action in ('granted','revoked')),
  reason text not null check (char_length(btrim(reason)) between 3 and 500),
  transaction_id bigint not null,
  created_at timestamptz not null default clock_timestamp()
);
create index organization_admin_events_target_idx
  on private.organization_admin_authorization_events
  (organization_id,target_user_id,created_at desc);
alter table private.organization_admin_authorization_events enable row level security;
revoke all on private.organization_admin_authorization_events from public, anon, authenticated;

create or replace function private.is_platform_ceo()
returns boolean
language sql stable security definer
set search_path = ''
as $function$
  select exists (
    select 1
    from auth.users u
    join private.platform_authority_identities a
      on a.authority_key = 'platform_ceo'
     and lower(u.email) = a.verified_email
    where u.id = (select auth.uid())
      and u.email_confirmed_at is not null
  );
$function$;
revoke all on function private.is_platform_ceo() from public, anon, authenticated;

-- Any attempt to assign the admin role outside the CEO authorization RPC fails,
-- including privileged application code that writes organization_members.
create or replace function private.guard_admin_role_assignment()
returns trigger
language plpgsql security definer
set search_path = ''
as $function$
declare
  target_org uuid;
  target_user uuid;
  caller uuid := (select auth.uid());
begin
  if tg_op = 'INSERT' then
    if new.member_role <> 'admin' then return new; end if;
    target_org := new.organization_id;
    target_user := new.user_id;
  else
    if new.member_role is distinct from 'admin'
       or old.member_role = 'admin' then
      return new;
    end if;
    target_org := new.organization_id;
    target_user := new.user_id;
  end if;

  if caller is null or not exists (
    select 1
    from private.organization_admin_authorization_events e
    where e.organization_id = target_org
      and e.target_user_id = target_user
      and e.actor_id = caller
      and e.action = 'granted'
      and e.transaction_id = txid_current()
  ) then
    raise exception 'CEO_AUTHORIZATION_REQUIRED_FOR_ADMIN'
      using errcode = '42501';
  end if;
  return new;
end;
$function$;
revoke all on function private.guard_admin_role_assignment() from public, anon, authenticated;
create trigger organization_admin_requires_ceo_authorization
before insert or update of member_role on public.organization_members
for each row execute function private.guard_admin_role_assignment();

create or replace function public.authorize_organization_admin(
  target_organization uuid,
  target_user uuid,
  authorization_reason text
) returns uuid
language plpgsql security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  org_status text;
  event_id uuid;
begin
  if caller is null or not private.is_platform_ceo() then
    raise exception 'PLATFORM_CEO_AUTHORIZATION_REQUIRED' using errcode = '42501';
  end if;
  if target_organization is null or target_user is null
     or authorization_reason is null
     or char_length(btrim(authorization_reason)) not between 3 and 500 then
    raise exception 'INVALID_ADMIN_AUTHORIZATION_INPUT' using errcode = '22023';
  end if;

  select o.status into org_status
  from public.organizations o
  where o.id = target_organization
  for update;
  if not found or org_status <> 'active' then
    raise exception 'ORGANIZATION_NOT_ACTIVE' using errcode = '42501';
  end if;

  perform 1 from public.organization_members om
  where om.organization_id = target_organization
    and om.user_id = target_user
    and om.status = 'active'
  for update;
  if not found then
    raise exception 'ACTIVE_MEMBERSHIP_REQUIRED' using errcode = '42501';
  end if;

  insert into private.organization_admin_authorization_events
    (organization_id,target_user_id,actor_id,action,reason,transaction_id)
  values
    (target_organization,target_user,caller,'granted',btrim(authorization_reason),txid_current())
  returning id into event_id;

  update public.organization_members
  set member_role = 'admin'
  where organization_id = target_organization
    and user_id = target_user
    and status = 'active';

  if not found then
    raise exception 'ACTIVE_MEMBERSHIP_REQUIRED' using errcode = '42501';
  end if;
  return event_id;
end;
$function$;
revoke all on function public.authorize_organization_admin(uuid,uuid,text) from public, anon;
grant execute on function public.authorize_organization_admin(uuid,uuid,text) to authenticated;

commit;
