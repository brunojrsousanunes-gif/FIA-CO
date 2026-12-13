begin;

-- Close the authorization window while inventory/recovery RPCs wait on their
-- idempotency advisory locks. Rechecks occur before any stock or recovery
-- records are written.

create or replace function public.record_inventory_movement(
  target_item uuid, movement text, amount numeric, explanation text,
  p_request_key uuid, linked_operation uuid default null
) returns public.inventory_movements
language plpgsql security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  item_row public.inventory_items;
  on_hand numeric(14,3);
  reserved numeric(14,3);
  result_row public.inventory_movements;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_item is null or movement is null
     or movement not in ('in','out','adjustment')
     or amount is null or amount <= 0 or amount <> round(amount,3)
     or explanation is null or char_length(trim(explanation)) not between 3 and 500
     or p_request_key is null then
    raise exception 'INVALID_MOVEMENT' using errcode='22023';
  end if;

  select * into item_row
  from public.inventory_items
  where id=target_item;
  if not found then
    raise exception 'ITEM_NOT_FOUND' using errcode='P0002';
  end if;
  if not private.is_inventory_manager(item_row.organization_id) then
    raise exception 'INVENTORY_FORBIDDEN' using errcode='42501';
  end if;

  select * into item_row
  from public.inventory_items
  where id=target_item
  for update;
  if not found then
    raise exception 'ITEM_NOT_FOUND' using errcode='P0002';
  end if;
  if not private.is_inventory_manager(item_row.organization_id) then
    raise exception 'INVENTORY_FORBIDDEN' using errcode='42501';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(item_row.organization_id::text || ':' || p_request_key::text, 0)
  );

  -- Revalidate after the idempotency wait: authority may have been revoked
  -- while this transaction was waiting for the advisory lock.
  if not private.is_inventory_manager(item_row.organization_id) then
    raise exception 'INVENTORY_FORBIDDEN' using errcode='42501';
  end if;

  if linked_operation is not null and (
    not private.can_access_operation(linked_operation) or not exists (
      select 1 from public.operation_participants op
      where op.operation_id=linked_operation
        and op.organization_id=item_row.organization_id
        and op.status='accepted'
    )
  ) then
    raise exception 'OPERATION_ORGANIZATION_MISMATCH' using errcode='42501';
  end if;

  select * into result_row
  from public.inventory_movements
  where organization_id=item_row.organization_id and request_key=p_request_key;
  if found then
    if result_row.item_id <> target_item
       or result_row.movement_type <> movement
       or result_row.quantity <> amount
       or result_row.note <> trim(explanation)
       or result_row.operation_id is distinct from linked_operation
       or result_row.created_by <> caller then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;
    return result_row;
  end if;

  select coalesce(sum(case when movement_type='out' then -quantity else quantity end),0)
    into on_hand
  from public.inventory_movements
  where item_id=target_item;

  select coalesce(sum(quantity),0)
    into reserved
  from public.inventory_reservations
  where item_id=target_item and status='reserved';

  if movement='out' and amount > on_hand-reserved then
    raise exception 'INSUFFICIENT_AVAILABLE_STOCK' using errcode='23514';
  end if;
  if movement='adjustment' and amount < 0 then
    raise exception 'INVALID_ADJUSTMENT' using errcode='22023';
  end if;

  insert into public.inventory_movements(
    item_id,organization_id,movement_type,quantity,note,
    operation_id,created_by,request_key
  )
  values(
    target_item,item_row.organization_id,movement,amount,trim(explanation),
    linked_operation,caller,p_request_key
  )
  returning * into result_row;

  return result_row;
end;
$function$;

create or replace function public.reserve_inventory_item(
  target_item uuid, target_operation uuid, amount numeric,
  p_request_key uuid
) returns public.inventory_reservations
language plpgsql security definer
set search_path = ''
as $function$
declare
  caller uuid := (select auth.uid());
  item_row public.inventory_items;
  on_hand numeric(14,3);
  reserved numeric(14,3);
  result_row public.inventory_reservations;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_item is null or target_operation is null
     or amount is null or amount <= 0 or amount <> round(amount,3)
     or p_request_key is null then
    raise exception 'INVALID_RESERVATION' using errcode='22023';
  end if;

  select * into item_row
  from public.inventory_items
  where id=target_item and active;
  if not found then
    raise exception 'ITEM_NOT_AVAILABLE' using errcode='P0002';
  end if;
  if not private.is_inventory_manager(item_row.organization_id) then
    raise exception 'INVENTORY_FORBIDDEN' using errcode='42501';
  end if;

  select * into item_row
  from public.inventory_items
  where id=target_item and active
  for update;
  if not found then
    raise exception 'ITEM_NOT_AVAILABLE' using errcode='P0002';
  end if;
  if not private.is_inventory_manager(item_row.organization_id) then
    raise exception 'INVENTORY_FORBIDDEN' using errcode='42501';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(item_row.organization_id::text || ':' || p_request_key::text, 0)
  );

  -- Revalidate after the idempotency wait: authority may have been revoked
  -- while this transaction was waiting for the advisory lock.
  if not private.is_inventory_manager(item_row.organization_id) then
    raise exception 'INVENTORY_FORBIDDEN' using errcode='42501';
  end if;

  if not private.can_access_operation(target_operation) or not exists (
    select 1 from public.operation_participants op
    where op.operation_id=target_operation
      and op.organization_id=item_row.organization_id
      and op.status='accepted'
  ) then
    raise exception 'OPERATION_ORGANIZATION_MISMATCH' using errcode='42501';
  end if;

  select * into result_row
  from public.inventory_reservations
  where organization_id=item_row.organization_id and request_key=p_request_key;
  if found then
    if result_row.item_id <> target_item
       or result_row.operation_id <> target_operation
       or result_row.quantity <> amount
       or result_row.created_by <> caller then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;
    return result_row;
  end if;

  select coalesce(sum(case when movement_type='out' then -quantity else quantity end),0)
    into on_hand
  from public.inventory_movements
  where item_id=target_item;

  select coalesce(sum(quantity),0)
    into reserved
  from public.inventory_reservations
  where item_id=target_item and status='reserved';

  if amount > on_hand-reserved then
    raise exception 'INSUFFICIENT_AVAILABLE_STOCK' using errcode='23514';
  end if;

  insert into public.inventory_reservations(
    item_id,organization_id,operation_id,quantity,created_by,request_key
  )
  values(
    target_item,item_row.organization_id,target_operation,amount,caller,p_request_key
  )
  returning * into result_row;

  return result_row;
end;
$function$;

create or replace function public.create_synthetic_part_recovery(
  target_parent uuid,
  sender_demo_code text,
  carrier_demo_code text,
  part_description text,
  request_key uuid
)
returns public.operations
language plpgsql
security definer
set search_path to ''
as $function$
declare
  caller uuid := (select auth.uid());
  parent public.operations;
  sender_org uuid;
  carrier_org uuid;
  buyer_org uuid;
  sender_name text;
  carrier_name text;
  buyer_name text;
  recovery public.operations;
  existing_recovery_event public.operation_audit_events;
  existing_parent_event public.operation_audit_events;
  request_event_count integer;
begin
  if caller is null then
    raise exception 'AUTH_REQUIRED' using errcode='42501';
  end if;
  if target_parent is null or request_key is null then
    raise exception 'PARENT_AND_REQUEST_KEY_REQUIRED' using errcode='22023';
  end if;
  if sender_demo_code is null or sender_demo_code not in ('SYN-FRAN','SYN-INFA') then
    raise exception 'INVALID_SYNTHETIC_SENDER' using errcode='22023';
  end if;
  if carrier_demo_code is null or carrier_demo_code not in ('SYN-GSM','SYN-AGRICOLA-MORENO') then
    raise exception 'INVALID_SYNTHETIC_CARRIER' using errcode='22023';
  end if;
  if part_description is null or char_length(btrim(part_description)) not between 3 and 180 then
    raise exception 'INVALID_PART_DESCRIPTION' using errcode='22023';
  end if;

  -- Reject non-managers before taking the parent-operation lock; recheck below.
  if not private.can_manage_operation(target_parent) then
    raise exception 'OPERATION_NOT_MANAGEABLE' using errcode='42501';
  end if;

  select o.* into parent
  from public.operations o
  where o.id=target_parent
  for update;
  if not found then
    raise exception 'OPERATION_NOT_FOUND' using errcode='P0002';
  end if;
  if not private.can_manage_operation(target_parent) then
    raise exception 'OPERATION_NOT_MANAGEABLE' using errcode='42501';
  end if;
  if not parent.is_synthetic or parent.operation_type <> 'machinery_purchase' then
    raise exception 'PARENT_NOT_SYNTHETIC_TRACTOR' using errcode='23514';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(caller::text || ':' || request_key::text,0));

  -- Revalidate after the idempotency wait; the parent lock does not prevent
  -- organization membership or manager authority from being revoked.
  if not private.can_manage_operation(target_parent) then
    raise exception 'OPERATION_NOT_MANAGEABLE' using errcode='42501';
  end if;

  select count(*) into request_event_count
  from public.operation_audit_events e
  where e.actor_id=caller and e.request_id=request_key;

  if request_event_count > 0 then
    select e.* into existing_recovery_event
    from public.operation_audit_events e
    where e.actor_id=caller and e.request_id=request_key
      and e.event_type='recovery.created'
    order by e.id desc limit 1;

    if not found or request_event_count <> 2 then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;

    select e.* into existing_parent_event
    from public.operation_audit_events e
    where e.operation_id=target_parent and e.actor_id=caller
      and e.request_id=request_key and e.event_type='recovery.linked';

    select o.* into recovery
    from public.operations o
    where o.id=existing_recovery_event.operation_id;

    if not found
       or recovery.parent_operation_id is distinct from target_parent
       or existing_recovery_event.event_data->>'parent_operation_id' is distinct from target_parent::text
       or existing_recovery_event.event_data->>'sender' is distinct from sender_demo_code
       or existing_recovery_event.event_data->>'carrier' is distinct from carrier_demo_code
       or existing_recovery_event.event_data->>'part' is distinct from btrim(part_description)
       or existing_parent_event.id is null
       or existing_parent_event.event_data->>'recovery_operation_id' is distinct from recovery.id::text
       or existing_parent_event.event_data->>'part' is distinct from btrim(part_description) then
      raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;
    return recovery;
  end if;

  if parent.status <> 'blocked'
     or not exists (
       select 1 from public.operation_incidents i
       where i.operation_id=target_parent and i.status='open' and i.blocks_progress
     ) then
    raise exception 'OPEN_BLOCKING_INCIDENT_REQUIRED' using errcode='23514';
  end if;

  select o.id,o.name into sender_org,sender_name
  from public.organizations o
  where o.demo_code=sender_demo_code and o.is_synthetic;

  select o.id,o.name into carrier_org,carrier_name
  from public.organizations o
  where o.demo_code=carrier_demo_code and o.is_synthetic;

  select op.organization_id,o.name into buyer_org,buyer_name
  from public.operation_participants op
  join public.organizations o on o.id=op.organization_id
  where op.operation_id=target_parent and op.participant_role='buyer'
    and o.is_synthetic;

  if sender_org is null or carrier_org is null or buyer_org is null then
    raise exception 'SYNTHETIC_PARTIES_INCOMPLETE' using errcode='23514';
  end if;
  if sender_org=carrier_org or sender_org=buyer_org or carrier_org=buyer_org then
    raise exception 'THREE_DISTINCT_SYNTHETIC_ORGANIZATIONS_REQUIRED' using errcode='23514';
  end if;

  insert into public.operations(
    reference,title,status,operation_type,parent_operation_id,is_synthetic,
    item_description,origin_label,destination_label,created_by
  )
  values (
    'FIA-REC-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)),
    'Reposición de pieza · ' || btrim(part_description),
    'invited','repair_part_delivery',target_parent,true,
    btrim(part_description),sender_name,buyer_name,caller
  )
  returning * into recovery;

  insert into public.operation_participants(
    operation_id,organization_id,participant_role,status,invited_by,responsibility
  )
  values
    (recovery.id,sender_org,'seller','invited',caller,'Preparar y expedir la pieza de sustitución'),
    (recovery.id,carrier_org,'carrier','invited',caller,'Recoger, transportar y acreditar la entrega de la pieza'),
    (recovery.id,buyer_org,'buyer','invited',caller,'Recibir, revisar y confirmar la pieza antes de reanudar la finalización');

  perform private.append_operation_audit(
    recovery.id,'recovery.created',caller,
    jsonb_build_object(
      'parent_operation_id',target_parent,
      'sender',sender_demo_code,
      'carrier',carrier_demo_code,
      'part',btrim(part_description)
    ),
    request_key
  );
  perform private.append_operation_audit(
    target_parent,'recovery.linked',caller,
    jsonb_build_object('recovery_operation_id',recovery.id,'part',btrim(part_description)),
    request_key
  );
  perform private.enqueue_operation_notice(
    target_parent,'recovery.linked',
    'Se ha creado una suboperación para reponer la pieza y recuperar la entrega.'
  );

  return recovery;
end;
$function$;

revoke all on function public.record_inventory_movement(uuid,text,numeric,text,uuid,uuid) from public, anon;
revoke all on function public.reserve_inventory_item(uuid,uuid,numeric,uuid) from public, anon;
revoke all on function public.create_synthetic_part_recovery(uuid,text,text,text,uuid) from public, anon;
grant execute on function public.record_inventory_movement(uuid,text,numeric,text,uuid,uuid) to authenticated;
grant execute on function public.reserve_inventory_item(uuid,uuid,numeric,uuid) to authenticated;
grant execute on function public.create_synthetic_part_recovery(uuid,text,text,text,uuid) to authenticated;

commit;
