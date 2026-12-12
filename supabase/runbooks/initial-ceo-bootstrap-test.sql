-- TEMPLATE ONLY. Do not execute until the CEO account exists in Supabase TEST.
-- Replace target_user_id with the exact UUID read from auth.users after signup.
-- The UUID is the binding key; the email is only a second independent check.
-- Run only against project fsqekjbjmewzdozwvqgt (TEST), never production.

begin;

do $bootstrap$
declare
  target_user_id uuid := null; -- REQUIRED: replace with the exact auth.users.id
  expected_email constant text := 'brunojrsousanunes@gmail.com';
  actor_email constant text := 'brunojrsousanunes@gmail.com';
  actual_email text;
  profile_display_name text;
  request_key uuid := gen_random_uuid();
begin
  if target_user_id is null then
    raise exception 'CEO_UUID_REQUIRED';
  end if;

  select lower(u.email),
         coalesce(nullif(btrim(u.raw_user_meta_data->>'display_name'),''),'FIA&CO CEO')
    into actual_email,profile_display_name
  from auth.users u
  where u.id=target_user_id
    and u.email_confirmed_at is not null;

  if not found or actual_email is distinct from lower(expected_email) then
    raise exception 'CEO_UUID_EMAIL_OR_SUPABASE_AUTH_STATE_MISMATCH';
  end if;

  if exists (
    select 1 from private.platform_authorities
    where authority_key='platform_ceo'
  ) then
    raise exception 'PLATFORM_CEO_AUTHORITY_ALREADY_BOUND';
  end if;

  -- Do not convert an existing member profile into CEO during bootstrap.
  -- If a profile already exists, stop and review the state instead.
  if exists (select 1 from public.profiles where user_id=target_user_id) then
    raise exception 'CEO_PROFILE_ALREADY_EXISTS_REVIEW_REQUIRED';
  end if;

  if char_length(profile_display_name) not between 2 and 120 then
    raise exception 'CEO_DISPLAY_NAME_INVALID';
  end if;

  -- Record the administrative bootstrap in the private audit table first.
  insert into private.platform_authority_binding_events
    (authority_key,target_user_id,target_email,actor_email,actor_database_role,
     action,request_key,event_data)
  values
    ('platform_ceo',target_user_id,actual_email,lower(actor_email),current_user,
     'bound',request_key,
     jsonb_build_object(
       'source','controlled_supabase_test_bootstrap',
       'reason','Initial CEO authority binding; no public self-assignment path',
       'profile_role','admin'
     ));

  -- Bind the exact UUID before inserting the admin profile.
  -- The profiles trigger independently checks this authority and Auth state.
  insert into private.platform_authorities
    (authority_key,user_id,email_at_binding,status,verified_at)
  values
    ('platform_ceo',target_user_id,actual_email,'active',statement_timestamp());

  insert into public.profiles(user_id,display_name,platform_role)
  values (target_user_id,profile_display_name,'admin');
end
$bootstrap$;

commit;

-- Verify the binding after the transaction:
select a.user_id,a.email_at_binding,a.status,a.verified_at,
       p.platform_role,p.display_name,e.actor_email,e.actor_database_role,
       e.action,e.created_at,e.request_key
from private.platform_authorities a
join public.profiles p on p.user_id=a.user_id
join private.platform_authority_binding_events e
  on e.target_user_id=a.user_id
 and e.authority_key=a.authority_key
where a.authority_key='platform_ceo';
