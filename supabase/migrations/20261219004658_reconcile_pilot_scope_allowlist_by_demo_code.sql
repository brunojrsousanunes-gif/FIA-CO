begin;

-- Replace environment-specific TEST UUIDs with the stable synthetic organization codes.
alter table private.pilot_access_scopes
  drop constraint if exists pilot_access_scopes_test_allowlist_check;

insert into private.pilot_access_scopes (organization_id,is_enabled)
select o.id,true
from public.organizations o
where o.is_synthetic=true
  and o.status='active'
  and o.demo_code in ('SYN-NARINO','SYN-RECALVO','SYN-AGRICOLA-MORENO')
on conflict (organization_id) do nothing;

commit;
