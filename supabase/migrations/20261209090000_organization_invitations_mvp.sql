begin;

create table if not exists private.organization_invitations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete restrict,
  invited_email text not null,
  invited_role text not null check (invited_role in ('member','manager')),
  token_hash bytea not null unique,
  invited_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  accepted_by uuid references auth.users(id) on delete restrict,
  accepted_at timestamptz,
  revoked_at timestamptz,
  constraint organization_invitations_email_normalized check (
    invited_email = lower(btrim(invited_email))
    and invited_email ~* '^[A-Z0-9._%+\-]+@[A-Z0-9.\-]+\.[A-Z]{2,}$'
  ),
  constraint organization_invitations_expiry check (expires_at > created_at),
  constraint organization_invitations_acceptance_pair check (
    (accepted_by is null and accepted_at is null)
    or (accepted_by is not null and accepted_at is not null)
  ),
  constraint organization_invitations_terminal_state check (
    not (accepted_at is not null and revoked_at is not null)
  )
);

create index if not exists organization_invitations_org_pending_idx
  on private.organization_invitations (organization_id, created_at desc)
  where accepted_at is null and revoked_at is null;

create unique index if not exists organization_invitations_one_pending_email_idx
  on private.organization_invitations (organization_id, invited_email)
  where accepted_at is null and revoked_at is null;

alter table private.organization_invitations enable row level security;
revoke all on private.organization_invitations from public, anon, authenticated;

create or replace function public.create_organization_invitation(
  target_organization uuid,
  target_email text,
  target_role text,
  target_expires_at timestamptz default null
)
returns table(invitation_id uuid, invitation_token text, expires_at timestamptz)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  normalized_email text := lower(btrim(target_email));
  expiry timestamptz := coalesce(target_expires_at, statement_timestamp() + interval '7 days');
  token text := encode(extensions.gen_random_bytes(32), 'hex');
  created_id uuid;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_organization is null
     or normalized_email is null
     or normalized_email !~* '^[A-Z0-9._%+\-]+@[A-Z0-9.\-]+\.[A-Z]{2,}$'
     or target_role is null or target_role not in ('member','manager') then
    raise exception 'INVALID_INVITATION_INPUT' using errcode='22023';
  end if;
  if expiry <= statement_timestamp()
     or expiry > statement_timestamp() + interval '30 days' then
    raise exception 'INVALID_INVITATION_EXPIRY' using errcode='22023';
  end if;

  perform 1 from public.organizations o
  where o.id=target_organization and o.status='active' and not o.is_synthetic
  for update;
  if not found then
    raise exception 'ORGANIZATION_NOT_ACTIVE_REAL' using errcode='42501';
  end if;

  if not exists (
    select 1 from public.organization_members om
    where om.organization_id=target_organization
      and om.user_id=caller
      and om.status='active'
      and om.member_role in ('ceo','admin')
  ) then
    raise exception 'ORGANIZATION_INVITE_FORBIDDEN' using errcode='42501';
  end if;

  if exists (
    select 1 from auth.users u
    join public.organization_members om on om.user_id=u.id
    where om.organization_id=target_organization
      and lower(u.email)=normalized_email
  ) then
    raise exception 'USER_ALREADY_HAS_ORGANIZATION_MEMBERSHIP' using errcode='23505';
  end if;

  update private.organization_invitations
  set revoked_at=statement_timestamp()
  where organization_id=target_organization
    and invited_email=normalized_email
    and accepted_at is null and revoked_at is null
    and expires_at <= statement_timestamp();

  if exists (
    select 1 from private.organization_invitations i
    where i.organization_id=target_organization
      and i.invited_email=normalized_email
      and i.accepted_at is null and i.revoked_at is null
      and i.expires_at > statement_timestamp()
  ) then
    raise exception 'PENDING_INVITATION_ALREADY_EXISTS' using errcode='23505';
  end if;

  insert into private.organization_invitations(
    organization_id,invited_email,invited_role,token_hash,invited_by,expires_at
  ) values (
    target_organization,normalized_email,target_role,
    extensions.digest(token,'sha256'),caller,expiry
  ) returning id into created_id;

  return query select created_id,token,expiry;
end;
$function$;

create or replace function public.accept_organization_invitation(target_token text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  caller_email text := lower(btrim(coalesce(auth.jwt()->>'email','')));
  email_verified_at timestamptz;
  invitation private.organization_invitations;
  org_status text;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_token is null or target_token !~ '^[a-f0-9]{64}$' then
    raise exception 'INVALID_INVITATION_TOKEN' using errcode='22023';
  end if;
  select lower(btrim(u.email)),u.email_confirmed_at
    into caller_email,email_verified_at
  from auth.users u where u.id=caller;
  if caller_email is null or caller_email = '' or email_verified_at is null then
    raise exception 'VERIFIED_EMAIL_REQUIRED' using errcode='42501';
  end if;

  select i.* into invitation
  from private.organization_invitations i
  where i.token_hash=extensions.digest(target_token,'sha256')
  for update;

  if not found then
    raise exception 'INVITATION_NOT_FOUND' using errcode='P0002';
  end if;
  if invitation.accepted_at is not null then
    raise exception 'INVITATION_ALREADY_USED' using errcode='23505';
  end if;
  if invitation.revoked_at is not null then
    raise exception 'INVITATION_REVOKED' using errcode='42501';
  end if;
  if invitation.expires_at <= statement_timestamp() then
    raise exception 'INVITATION_EXPIRED' using errcode='22023';
  end if;
  if invitation.invited_email <> caller_email then
    raise exception 'INVITATION_EMAIL_MISMATCH' using errcode='42501';
  end if;

  select o.status into org_status
  from public.organizations o
  where o.id=invitation.organization_id and not o.is_synthetic
  for update;
  if not found or org_status <> 'active' then
    raise exception 'ORGANIZATION_NOT_ACTIVE' using errcode='42501';
  end if;

  if exists (
    select 1 from public.organization_members om
    where om.organization_id=invitation.organization_id and om.user_id=caller
  ) then
    raise exception 'EXISTING_MEMBERSHIP_REQUIRES_ADMIN_REVIEW' using errcode='42501';
  end if;

  insert into public.organization_members(organization_id,user_id,member_role,status)
  values(invitation.organization_id,caller,invitation.invited_role,'active');

  update private.organization_invitations
  set accepted_by=caller,accepted_at=statement_timestamp()
  where id=invitation.id;

  return invitation.organization_id;
end;
$function$;

create or replace function public.revoke_organization_invitation(target_invitation uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  invitation private.organization_invitations;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_invitation is null then
    raise exception 'INVITATION_ID_REQUIRED' using errcode='22023';
  end if;

  select i.* into invitation
  from private.organization_invitations i
  where i.id=target_invitation
  for update;
  if not found then
    raise exception 'INVITATION_NOT_FOUND' using errcode='P0002';
  end if;

  if not exists (
    select 1 from public.organization_members om
    where om.organization_id=invitation.organization_id
      and om.user_id=caller and om.status='active'
      and om.member_role in ('ceo','admin')
  ) then
    raise exception 'ORGANIZATION_INVITE_FORBIDDEN' using errcode='42501';
  end if;
  if invitation.accepted_at is not null then
    raise exception 'INVITATION_ALREADY_USED' using errcode='23505';
  end if;
  if invitation.revoked_at is not null then
    return true;
  end if;

  update private.organization_invitations
  set revoked_at=statement_timestamp()
  where id=invitation.id;
  return true;
end;
$function$;

revoke all on function public.create_organization_invitation(uuid,text,text,timestamptz) from public,anon;
revoke all on function public.accept_organization_invitation(text) from public,anon;
revoke all on function public.revoke_organization_invitation(uuid) from public,anon;
grant execute on function public.create_organization_invitation(uuid,text,text,timestamptz) to authenticated;
grant execute on function public.accept_organization_invitation(text) to authenticated;
grant execute on function public.revoke_organization_invitation(uuid) to authenticated;

commit;
