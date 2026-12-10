\set ON_ERROR_STOP on

-- Fixture Auth identities. The CEO must have the exact, confirmed email.
insert into auth.users(id,email,email_confirmed_at) values
 ('90000000-0000-0000-0000-000000000001','brunojrsousanunes@gmail.com',now()),
 ('90000000-0000-0000-0000-000000000002','member@example.test',now()),
 ('90000000-0000-0000-0000-000000000003','unconfirmed@example.test',null)
on conflict (id) do update set email=excluded.email,email_confirmed_at=excluded.email_confirmed_at;

insert into public.organizations(id,name,status)
values ('91000000-0000-0000-0000-000000000001','Empresa de prueba admin','active')
on conflict (id) do nothing;
insert into public.organization_members(organization_id,user_id,member_role,status)
values
 ('91000000-0000-0000-0000-000000000001','90000000-0000-0000-0000-000000000002','member','active')
on conflict (organization_id,user_id) do update set member_role='member',status='active';

-- Test a privileged direct-write path with the ordinary member identity:
-- the database trigger must still reject it, independent of RLS.
set request.jwt.claim.sub = '90000000-0000-0000-0000-000000000002';
do $$
begin
  begin
    update public.organization_members set member_role='admin'
    where organization_id='91000000-0000-0000-0000-000000000001'
      and user_id='90000000-0000-0000-0000-000000000002';
    raise exception 'PRIVILEGED_DIRECT_ADMIN_PROMOTION_WAS_ALLOWED';
  exception when insufficient_privilege then
    if sqlerrm <> 'CEO_AUTHORIZATION_REQUIRED_FOR_ADMIN' then raise; end if;
  end;
end $$;

-- A regular member cannot promote themselves through the exposed API.
set request.jwt.claim.sub = '90000000-0000-0000-0000-000000000002';
set role authenticated;
do $$
begin
  begin
    update public.organization_members set member_role='admin'
    where organization_id='91000000-0000-0000-0000-000000000001'
      and user_id='90000000-0000-0000-0000-000000000002';
    raise exception 'SELF_ADMIN_PROMOTION_WAS_ALLOWED';
  exception when insufficient_privilege then
    if sqlerrm <> 'CEO_AUTHORIZATION_REQUIRED_FOR_ADMIN' then raise; end if;
  end;
  begin
    perform public.authorize_organization_admin(
      '91000000-0000-0000-0000-000000000001',
      '90000000-0000-0000-0000-000000000002','self promotion attempt');
    raise exception 'NON_CEO_ADMIN_AUTHORIZATION_WAS_ALLOWED';
  exception when insufficient_privilege then
    if sqlerrm <> 'PLATFORM_CEO_AUTHORIZATION_REQUIRED' then raise; end if;
  end;
end $$;
reset role;

-- An unconfirmed account with the CEO email must not gain platform authority.
update auth.users set email='brunojrsousanunes@gmail.com',email_confirmed_at=null
where id='90000000-0000-0000-0000-000000000003';
set request.jwt.claim.sub = '90000000-0000-0000-0000-000000000003';
set role authenticated;
do $$
begin
  begin
    perform public.authorize_organization_admin(
      '91000000-0000-0000-0000-000000000001',
      '90000000-0000-0000-0000-000000000002','unconfirmed identity');
    raise exception 'UNCONFIRMED_CEO_EMAIL_WAS_ALLOWED';
  exception when insufficient_privilege then
    if sqlerrm <> 'PLATFORM_CEO_AUTHORIZATION_REQUIRED' then raise; end if;
  end;
end $$;
reset role;

-- Only the confirmed CEO can grant admin, and the event is recorded.
set request.jwt.claim.sub = '90000000-0000-0000-0000-000000000001';
set role authenticated;
select public.authorize_organization_admin(
 '91000000-0000-0000-0000-000000000001',
 '90000000-0000-0000-0000-000000000002',
 'Autorización expresa CEO para pruebas');
reset role;

do $$
begin
  if (select member_role from public.organization_members
      where organization_id='91000000-0000-0000-0000-000000000001'
        and user_id='90000000-0000-0000-0000-000000000002') <> 'admin' then
    raise exception 'CEO_ADMIN_GRANT_DID_NOT_APPLY';
  end if;
  if (select count(*) from private.organization_admin_authorization_events
      where organization_id='91000000-0000-0000-0000-000000000001'
        and target_user_id='90000000-0000-0000-0000-000000000002'
        and actor_id='90000000-0000-0000-0000-000000000001'
        and action='granted') <> 1 then
    raise exception 'CEO_ADMIN_GRANT_AUDIT_MISSING';
  end if;
  if has_table_privilege('authenticated','private.organization_admin_authorization_events','INSERT')
     or has_table_privilege('authenticated','private.organization_admin_authorization_events','UPDATE')
     or has_table_privilege('authenticated','private.platform_authority_identities','UPDATE') then
    raise exception 'ADMIN_AUTHORIZATION_PRIVATE_TABLE_GRANTS_EXPOSED';
  end if;
  if not has_function_privilege('authenticated','public.authorize_organization_admin(uuid,uuid,text)','EXECUTE')
     or has_function_privilege('anon','public.authorize_organization_admin(uuid,uuid,text)','EXECUTE') then
    raise exception 'ADMIN_AUTHORIZATION_RPC_GRANTS_INCORRECT';
  end if;
end $$;
