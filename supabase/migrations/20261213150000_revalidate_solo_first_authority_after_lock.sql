begin;

-- Serialize solo-first creation with organization suspension and authority/
-- membership revocation. Recheck all gates after acquiring the row locks.
create or replace function public.create_solo_first_operation_draft(
  target_title text,
  target_operation_type text,
  target_owner_organization uuid,
  target_owner_role text,
  request_key uuid
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  new_operation_id uuid;
  existing_operation_id uuid;
  generated_reference text;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if request_key is null or target_owner_organization is null then
    raise exception 'OWNER_AND_REQUEST_KEY_REQUIRED' using errcode='22023';
  end if;
  if target_title is null or char_length(btrim(target_title)) not between 3 and 180 then
    raise exception 'INVALID_OPERATION_TITLE' using errcode='22023';
  end if;
  if target_operation_type is null or target_operation_type not in ('standard','machinery_purchase','goods_delivery','repair_part_delivery') then
    raise exception 'INVALID_OPERATION_TYPE' using errcode='22023';
  end if;
  if target_owner_role is null or target_owner_role not in ('seller','carrier','buyer') then
    raise exception 'INVALID_OWNER_ROLE' using errcode='22023';
  end if;

  -- Fast rejection before any lock.
  if not public.has_solo_first_operation_authority(target_owner_organization) then
    raise exception 'VERIFIED_CEO_OR_ZONE_MANAGER_REQUIRED' using errcode='42501';
  end if;
  if not exists (
    select 1 from public.organizations o
    where o.id=target_owner_organization and o.status='active' and not o.is_synthetic
  ) then
    raise exception 'ACTIVE_REAL_OWNER_ORGANIZATION_REQUIRED' using errcode='42501';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(caller::text || ':' || request_key::text,0));

  -- Match the organization -> membership lock order used by authority
  -- appointment/revocation paths. If a revocation wins the race, the checks
  -- below see it; otherwise this operation is serialized before the revocation.
  perform 1
  from public.organizations o
  where o.id=target_owner_organization
    and o.status='active'
    and not o.is_synthetic
  for update;
  if not found then
    raise exception 'ACTIVE_REAL_OWNER_ORGANIZATION_REQUIRED' using errcode='42501';
  end if;

  perform 1
  from public.organization_members om
  where om.organization_id=target_owner_organization
    and om.user_id=caller
    and om.status='active'
  for update;
  if not found then
    raise exception 'ACTIVE_ORGANIZATION_MEMBERSHIP_REQUIRED' using errcode='42501';
  end if;

  if not public.has_solo_first_operation_authority(target_owner_organization) then
    raise exception 'VERIFIED_CEO_OR_ZONE_MANAGER_REQUIRED' using errcode='42501';
  end if;

  select e.operation_id into existing_operation_id
  from public.operation_audit_events e
  where e.actor_id=caller and e.request_id=request_key and e.event_type='operation.created'
  limit 1;
  if existing_operation_id is not null then
    if not exists (
      select 1
      from public.operation_audit_events e
      join public.operations o on o.id=e.operation_id
      where e.operation_id=existing_operation_id
        and e.actor_id=caller
        and e.request_id=request_key
        and e.event_type='operation.created'
        and e.event_data->>'collaboration_mode'='SOLO_FIRST'
        and e.event_data->>'owner_organization_id'=target_owner_organization::text
        and e.event_data->>'owner_role'=target_owner_role
        and e.event_data->>'operation_type'=target_operation_type
        and o.title=btrim(target_title)
    ) then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;
    return existing_operation_id;
  end if;

  generated_reference := 'FIA-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,16));
  insert into public.operations(reference,title,status,operation_type,created_by,owner_organization_id)
  values(generated_reference,btrim(target_title),'draft',target_operation_type,caller,target_owner_organization)
  returning id into new_operation_id;

  insert into public.operation_participants(
    operation_id,organization_id,participant_role,status,invited_by,accepted_by,accepted_at,responsibility
  ) values (
    new_operation_id,target_owner_organization,target_owner_role,'accepted',caller,caller,now(),
    'Empresa propietaria de la operación'
  );

  perform private.append_operation_audit(
    new_operation_id,'operation.created',caller,
    jsonb_build_object(
      'owner_organization_id',target_owner_organization,
      'owner_role',target_owner_role,
      'operation_type',target_operation_type,
      'collaboration_mode','SOLO_FIRST'
    ),
    request_key
  );
  return new_operation_id;
end;
$function$;

revoke all on function public.create_solo_first_operation_draft(text,text,uuid,text,uuid)
  from public, anon;
grant execute on function public.create_solo_first_operation_draft(text,text,uuid,text,uuid)
  to authenticated;

commit;