begin;

-- The authenticated UI needs the owner organization reference to render
-- operations it is already allowed to read. RLS on public.operations still
-- limits rows through private.can_access_operation(id).
-- Do not grant financial columns or broader table-level SELECT.
revoke select (owner_organization_id) on public.operations from public, anon;
grant select (owner_organization_id) on public.operations to authenticated;

commit;
