-- Keep the identified counterparty private until the initiator sends the proposal.
ALTER TABLE public.operations
  ADD COLUMN IF NOT EXISTS counterparty_organization_id uuid,
  ADD COLUMN IF NOT EXISTS initiator_role text,
  ADD COLUMN IF NOT EXISTS counterparty_role text;

DO $constraints$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_constraint WHERE conrelid='public.operations'::regclass AND conname='operations_counterparty_organization_id_fkey') THEN
    ALTER TABLE public.operations ADD CONSTRAINT operations_counterparty_organization_id_fkey
      FOREIGN KEY (counterparty_organization_id) REFERENCES public.organizations(id) ON DELETE RESTRICT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_constraint WHERE conrelid='public.operations'::regclass AND conname='operations_buyer_seller_roles_check') THEN
    ALTER TABLE public.operations ADD CONSTRAINT operations_buyer_seller_roles_check
      CHECK (
        (counterparty_organization_id IS NULL AND initiator_role IS NULL AND counterparty_role IS NULL)
        OR (
          counterparty_organization_id IS NOT NULL AND owner_organization_id IS NOT NULL
          AND counterparty_organization_id <> owner_organization_id
          AND initiator_role IN ('buyer','seller')
          AND counterparty_role IN ('buyer','seller')
          AND counterparty_role <> initiator_role
        )
      );
  END IF;
END
$constraints$;

COMMENT ON COLUMN public.operations.counterparty_organization_id IS
  'Contraparte identificada durante el borrador; no implica invitación ni acceso antes del envío de la propuesta.';
COMMENT ON COLUMN public.operations.initiator_role IS
  'Papel de la organización iniciadora en la compraventa comprador-vendedor.';
COMMENT ON COLUMN public.operations.counterparty_role IS
  'Papel previsto de la contraparte; no implica aceptación ni participación activa antes del envío.';
GRANT SELECT (counterparty_organization_id, initiator_role, counterparty_role)
  ON public.operations TO authenticated, service_role;

CREATE OR REPLACE FUNCTION private.create_buyer_seller_operation_draft(
  target_owner_organization uuid,
  target_owner_role text,
  target_counterparty_organization uuid,
  target_item_description text,
  target_quantity numeric,
  target_quantity_unit text,
  target_location_label text,
  target_confirm_start boolean,
  request_key uuid
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  caller uuid := (SELECT auth.uid());
  owner_is_synthetic boolean;
  counterparty_is_synthetic boolean;
  new_operation_id uuid;
  generated_reference text;
  counterparty_role text;
  existing_event public.operation_audit_events;
  existing_operation public.operations;
  active_org_count integer;
  existing_event_count integer;
  operation_title text;
BEGIN
  IF caller IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED' USING errcode='42501'; END IF;
  IF request_key IS NULL THEN RAISE EXCEPTION 'REQUEST_KEY_REQUIRED' USING errcode='22023'; END IF;
  IF target_confirm_start IS DISTINCT FROM TRUE THEN RAISE EXCEPTION 'START_CONFIRMATION_REQUIRED' USING errcode='22023'; END IF;
  IF target_owner_role IS NULL OR target_owner_role NOT IN ('seller','buyer') THEN RAISE EXCEPTION 'INITIATOR_ROLE_MUST_BE_BUYER_OR_SELLER' USING errcode='22023'; END IF;
  IF target_owner_organization IS NULL OR target_counterparty_organization IS NULL
     OR target_owner_organization=target_counterparty_organization THEN
    RAISE EXCEPTION 'TWO_DISTINCT_ORGANIZATIONS_REQUIRED' USING errcode='22023';
  END IF;
  IF target_item_description IS NULL OR char_length(btrim(target_item_description)) NOT BETWEEN 2 AND 240 THEN
    RAISE EXCEPTION 'INVALID_PRODUCT_DESCRIPTION' USING errcode='22023';
  END IF;
  IF target_quantity IS NULL OR target_quantity <= 0 OR target_quantity <> round(target_quantity,3) THEN
    RAISE EXCEPTION 'INVALID_QUANTITY' USING errcode='22023';
  END IF;
  IF target_quantity_unit IS NULL OR char_length(btrim(target_quantity_unit)) NOT BETWEEN 1 AND 16 THEN
    RAISE EXCEPTION 'INVALID_QUANTITY_UNIT' USING errcode='22023';
  END IF;
  IF target_location_label IS NULL OR char_length(btrim(target_location_label)) NOT BETWEEN 2 AND 240 THEN
    RAISE EXCEPTION 'INVALID_LOCATION' USING errcode='22023';
  END IF;

  operation_title := left('Compraventa: ' || btrim(target_item_description),180);
  counterparty_role := CASE WHEN target_owner_role='seller' THEN 'buyer' ELSE 'seller' END;

  PERFORM pg_advisory_xact_lock(hashtextextended(caller::text || ':' || request_key::text,0));

  PERFORM 1 FROM public.organizations o
  WHERE o.id IN (target_owner_organization,target_counterparty_organization) AND o.status='active'
  ORDER BY o.id FOR UPDATE;
  GET DIAGNOSTICS active_org_count = ROW_COUNT;
  IF active_org_count <> 2 THEN
    RAISE EXCEPTION 'BOTH_PARTICIPATING_ORGANIZATIONS_MUST_BE_ACTIVE' USING errcode='42501';
  END IF;

  SELECT o.is_synthetic INTO owner_is_synthetic FROM public.organizations o WHERE o.id=target_owner_organization;
  SELECT o.is_synthetic INTO counterparty_is_synthetic FROM public.organizations o WHERE o.id=target_counterparty_organization;

  PERFORM 1 FROM public.organization_members om
  WHERE om.organization_id=target_owner_organization AND om.user_id=caller AND om.status='active'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'ACTIVE_INITIATOR_MEMBERSHIP_REQUIRED' USING errcode='42501'; END IF;

  IF owner_is_synthetic THEN
    IF NOT private.has_active_pilot_access(target_owner_organization) THEN
      RAISE EXCEPTION 'ACTIVE_PILOT_ACCESS_REQUIRED' USING errcode='42501';
    END IF;
  ELSIF NOT EXISTS (
    SELECT 1 FROM public.business_registration_requests r
    WHERE r.organization_id=target_owner_organization AND r.status='approved'
  ) THEN
    RAISE EXCEPTION 'APPROVED_INITIATOR_ORGANIZATION_REQUIRED' USING errcode='42501';
  END IF;

  SELECT count(*) INTO existing_event_count FROM public.operation_audit_events e
  WHERE e.actor_id=caller AND e.request_id=request_key;
  IF existing_event_count > 1 THEN RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED' USING errcode='22023'; END IF;

  SELECT e.* INTO existing_event FROM public.operation_audit_events e
  WHERE e.actor_id=caller AND e.request_id=request_key AND e.event_type='operation.created'
  ORDER BY e.id DESC LIMIT 1;

  IF FOUND THEN
    SELECT o.* INTO existing_operation FROM public.operations o WHERE o.id=existing_event.operation_id;
    IF NOT FOUND
       OR existing_event.event_data->>'creation_flow' IS DISTINCT FROM 'BUYER_SELLER_DRAFT_V1'
       OR NOT (existing_event.event_data @> jsonb_build_object(
         'owner_organization_id',target_owner_organization,
         'owner_role',target_owner_role,
         'counterparty_organization_id',target_counterparty_organization,
         'counterparty_role',counterparty_role,
         'item_description',btrim(target_item_description),
         'quantity',target_quantity,
         'quantity_unit',btrim(target_quantity_unit),
         'location_label',btrim(target_location_label),
         'initiator_confirmed',true
       ))
       OR existing_operation.title IS DISTINCT FROM operation_title
       OR existing_operation.owner_organization_id IS DISTINCT FROM target_owner_organization
       OR existing_operation.counterparty_organization_id IS DISTINCT FROM target_counterparty_organization
       OR existing_operation.initiator_role IS DISTINCT FROM target_owner_role
       OR existing_operation.counterparty_role IS DISTINCT FROM counterparty_role
       OR existing_operation.item_description IS DISTINCT FROM btrim(target_item_description)
       OR existing_operation.quantity IS DISTINCT FROM target_quantity
       OR existing_operation.quantity_unit IS DISTINCT FROM btrim(target_quantity_unit)
       OR existing_operation.location_label IS DISTINCT FROM btrim(target_location_label) THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED' USING errcode='22023';
    END IF;
    RETURN existing_event.operation_id;
  END IF;

  IF EXISTS (SELECT 1 FROM public.operation_audit_events e WHERE e.actor_id=caller AND e.request_id=request_key) THEN
    RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED' USING errcode='22023';
  END IF;

  generated_reference := 'FIA-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,16));
  INSERT INTO public.operations(
    reference,title,status,operation_type,created_by,owner_organization_id,
    is_synthetic,item_description,quantity,quantity_unit,location_label,
    counterparty_organization_id,initiator_role,counterparty_role
  )
  VALUES(
    generated_reference,operation_title,'draft','standard',caller,target_owner_organization,
    (owner_is_synthetic OR counterparty_is_synthetic),
    btrim(target_item_description),target_quantity,btrim(target_quantity_unit),btrim(target_location_label),
    target_counterparty_organization,target_owner_role,counterparty_role
  )
  RETURNING id INTO new_operation_id;

  -- Only the initiator is a participant in an unsent draft. The counterpart
  -- is stored on the operation but receives no invitation or RLS access yet.
  INSERT INTO public.operation_participants(
    operation_id,organization_id,participant_role,status,invited_by,accepted_by,accepted_at,responsibility
  )
  VALUES(
    new_operation_id,target_owner_organization,target_owner_role,'accepted',caller,caller,clock_timestamp(),
    'Parte iniciadora; pendiente de completar y enviar la propuesta comercial'
  );

  PERFORM private.append_operation_audit(
    new_operation_id,'operation.created',caller,
    jsonb_build_object(
      'creation_flow','BUYER_SELLER_DRAFT_V1',
      'owner_organization_id',target_owner_organization,
      'owner_role',target_owner_role,
      'counterparty_organization_id',target_counterparty_organization,
      'counterparty_role',counterparty_role,
      'item_description',btrim(target_item_description),
      'quantity',target_quantity,
      'quantity_unit',btrim(target_quantity_unit),
      'location_label',btrim(target_location_label),
      'initiator_confirmed',true,
      'commercial_terms_accepted',false,
      'counterparty_invited',false,
      'carrier_required',false
    ),
    request_key
  );
  RETURN new_operation_id;
END;
$function$;

COMMENT ON FUNCTION public.create_buyer_seller_operation_draft(
  uuid,text,uuid,text,numeric,text,text,boolean,uuid
) IS
  'Creates an audited unsent draft for two identified buyer/seller organizations. Only the initiator is a participant until a separate proposal-send action. No commercial acceptance or carrier is implied.';
