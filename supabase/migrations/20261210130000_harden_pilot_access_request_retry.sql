begin;

-- A caller may retarget only their own pending synthetic pilot request.
-- Approval fields remain immutable to authenticated browser clients.
drop policy if exists pilot_access_requests_self_update on public.pilot_access_requests;
create policy pilot_access_requests_self_update
on public.pilot_access_requests
for update
to authenticated
using (
  user_id=(select auth.uid())
  and status='pending'
)
with check (
  user_id=(select auth.uid())
  and requested_member_role='member'
  and status='pending'
  and exists (
    select 1 from public.organizations o
    where o.id=organization_id
      and o.is_synthetic=true
      and o.status='active'
  )
);

-- The earlier hardening migration revoked table-wide UPDATE. Restore only the
-- organization_id column required by the self-scoped pending-request retry.
grant update (organization_id) on public.pilot_access_requests to authenticated;

create or replace function public.request_pilot_access(
  target_demo_code text,
  target_display_name text
)
returns public.pilot_access_requests
language plpgsql
security invoker
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  target_org uuid;
  result public.pilot_access_requests;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_demo_code is null or target_display_name is null
     or pg_catalog.char_length(pg_catalog.btrim(target_display_name)) not between 2 and 120 then
    raise exception 'INVALID_DISPLAY_NAME_OR_ORGANIZATION' using errcode='22023';
  end if;

  select o.id into target_org
  from public.organizations o
  where o.demo_code=target_demo_code
    and o.is_synthetic=true
    and o.status='active';

  if target_org is null then
    raise exception 'PILOT_ORGANIZATION_NOT_AVAILABLE' using errcode='22023';
  end if;

  insert into public.profiles(user_id,display_name,platform_role)
  values(caller,pg_catalog.btrim(target_display_name),'member')
  on conflict(user_id) do update
    set display_name=excluded.display_name,updated_at=pg_catalog.now()
    where profiles.user_id=caller;

  insert into public.pilot_access_requests(user_id,organization_id)
  values(caller,target_org)
  on conflict(user_id) where status='pending'
  do update set organization_id=excluded.organization_id
  returning * into result;

  if result.id is null then
    raise exception 'PILOT_ACCESS_REQUEST_NOT_SAVED' using errcode='23514';
  end if;
  return result;
end;
$function$;

revoke all on function public.request_pilot_access(text,text) from public,anon;
grant execute on function public.request_pilot_access(text,text) to authenticated;

commit;
