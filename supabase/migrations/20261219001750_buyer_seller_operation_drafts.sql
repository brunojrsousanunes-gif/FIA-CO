-- Buyer/seller-first operation creation.
-- The draft is created only after the authenticated initiator explicitly
-- confirms start and supplies both organizations, product, quantity and location.
-- Transport is intentionally not a required participant at this stage.

ALTER TABLE public.operations
  ADD COLUMN IF NOT EXISTS quantity numeric(18,3),
  ADD COLUMN IF NOT EXISTS quantity_unit text,
  ADD COLUMN IF NOT EXISTS location_label text;

DO $constraints$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conrelid='public.operations'::regclass
      AND conname='operations_quantity_positive_check'
  ) THEN
    ALTER TABLE public.operations
      ADD CONSTRAINT operations_quantity_positive_check
      CHECK (quantity IS NULL OR quantity > 0);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conrelid='public.operations'::regclass
      AND conname='operations_quantity_unit_check'
  ) THEN
    ALTER TABLE public.operations
      ADD CONSTRAINT operations_quantity_unit_check
      CHECK (quantity_unit IS NULL OR char_length(btrim(quantity_unit)) BETWEEN 1 AND 16);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conrelid='public.operations'::regclass
      AND conname='operations_location_label_check'
  ) THEN
    ALTER TABLE public.operations
      ADD CONSTRAINT operations_location_label_check
      CHECK (location_label IS NULL OR char_length(btrim(location_label)) BETWEEN 2 AND 240);
  END IF;
END
$constraints$;

COMMENT ON COLUMN public.operations.quantity IS
  'Cantidad declarada al crear el expediente comprador-vendedor; no implica aceptación comercial.';
COMMENT ON COLUMN public.operations.quantity_unit IS
  'Unidad de la cantidad declarada en el expediente.';
COMMENT ON COLUMN public.operations.location_label IS
  'Ubicación inicial declarada para identificar la compraventa; puede concretarse posteriormente.';

GRANT SELECT (quantity, quantity_unit, location_label)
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
  IF caller IS NULL THEN
    RAISE EXCEPTION 'AUTH_REQUIRED' USING errcode='42501';
  END IF;

  IF request_key IS NULL THEN
    RAISE EXCEPTION 'REQUEST_KEY_REQUIRED' USING errcode='22023';
  END IF;

  IF target_confirm_start IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'START_CONFIRMATION_REQUIRED' USING errcode='22023';
  END IF;

  IF target_owner_role IS NULL OR target_owner_role NOT IN ('seller','buyer') THEN
    RAISE EXCEPTION 'INITIATOR_ROLE_MUST_BE_BUYER_OR_SELLER' USING errcode='22023';
  END IF;

  IF target_owner_organization IS NULL
     OR target_counterparty_organization IS NULL
     OR target_owner_organization=target_counterparty_organization THEN
    RAISE EXCEPTION 'TWO_DISTINCT_ORGANIZATIONS_REQUIRED' USING errcode='22023';
  END IF;

  IF target_item_description IS NULL
     OR char_length(btrim(target_item_description)) NOT BETWEEN 2 AND 240 THEN
    RAISE EXCEPTION 'INVALID_PRODUCT_DESCRIPTION' USING errcode='22023';
  END IF;

  IF target_quantity IS NULL OR target_quantity <= 0
     OR target_quantity <> round(target_quantity,3) THEN
    RAISE EXCEPTION 'INVALID_QUANTITY' USING errcode='22023';
  END IF;

  IF target_quantity_unit IS NULL
     OR char_length(btrim(target_quantity_unit)) NOT BETWEEN 1 AND 16 THEN
    RAISE EXCEPTION 'INVALID_QUANTITY_UNIT' USING errcode='22023';
  END IF;

  IF target_location_label IS NULL
     OR char_length(btrim(target_location_label)) NOT BETWEEN 2 AND 240 THEN
    RAISE EXCEPTION 'INVALID_LOCATION' USING errcode='22023';
  END IF;

  operation_title := left('Compraventa: ' || btrim(target_item_description),180);
  counterparty_role := CASE WHEN target_owner_role='seller' THEN 'buyer' ELSE 'seller' END;

  -- Serialize retries for the same authenticated actor and request key.
  PERFORM pg_advisory_xact_lock(
    hashtextextended(caller::text || ':' || request_key::text,0)
  );

  -- Lock both organizations in a deterministic order so suspension cannot
  -- race with creation and concurrent requests do not deadlock each other.
  PERFORM 1
  FROM public.organizations o
  WHERE o.id IN (target_owner_organization,target_counterparty_organization)
    AND o.status='active'
  ORDER BY o.id
  FOR UPDATE;
  GET DIAGNOSTICS active_org_count = ROW_COUNT;

  IF active_org_count <> 2 THEN
    RAISE EXCEPTION 'BOTH_PARTICIPATING_ORGANIZATIONS_MUST_BE_ACTIVE'
      USING errcode='42501';
  END IF;

  SELECT o.is_synthetic INTO owner_is_synthetic
  FROM public.organizations o
  WHERE o.id=target_owner_organization;

  SELECT o.is_synthetic INTO counterparty_is_synthetic
  FROM public.organizations o
  WHERE o.id=target_counterparty_organization;

  -- The initiating organization must have an active member. Synthetic
  -- pilot organizations additionally require an approved, unexpired grant.
  PERFORM 1
  FROM public.organization_members om
  WHERE om.organization_id=target_owner_organization
    AND om.user_id=caller
    AND om.status='active'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'ACTIVE_INITIATOR_MEMBERSHIP_REQUIRED' USING errcode='42501';
  END IF;

  IF owner_is_synthetic THEN
    IF NOT private.has_active_pilot_access(target_owner_organization) THEN
      RAISE EXCEPTION 'ACTIVE_PILOT_ACCESS_REQUIRED' USING errcode='42501';
    END IF;
  ELSIF NOT EXISTS (
    SELECT 1
    FROM public.business_registration_requests r
    WHERE r.organization_id=target_owner_organization
      AND r.status='approved'
  ) THEN
    RAISE EXCEPTION 'APPROVED_INITIATOR_ORGANIZATION_REQUIRED' USING errcode='42501';
  END IF;

  -- Idempotency is checked only after authority and organization state
  -- have been revalidated under their row locks.
  SELECT count(*) INTO existing_event_count
  FROM public.operation_audit_events e
  WHERE e.actor_id=caller AND e.request_id=request_key;

  IF existing_event_count > 1 THEN
    RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED' USING errcode='22023';
  END IF;

  SELECT e.* INTO existing_event
  FROM public.operation_audit_events e
  WHERE e.actor_id=caller
    AND e.request_id=request_key
    AND e.event_type='operation.created'
  ORDER BY e.id DESC
  LIMIT 1;

  IF FOUND THEN
    SELECT o.* INTO existing_operation
    FROM public.operations o
    WHERE o.id=existing_event.operation_id;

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
       OR existing_operation.item_description IS DISTINCT FROM btrim(target_item_description)
       OR existing_operation.quantity IS DISTINCT FROM target_quantity
       OR existing_operation.quantity_unit IS DISTINCT FROM btrim(target_quantity_unit)
       OR existing_operation.location_label IS DISTINCT FROM btrim(target_location_label) THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED' USING errcode='22023';
    END IF;

    RETURN existing_event.operation_id;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.operation_audit_events e
    WHERE e.actor_id=caller AND e.request_id=request_key
  ) THEN
    RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED' USING errcode='22023';
  END IF;

  generated_reference := 'FIA-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,16));

  INSERT INTO public.operations(
    reference,title,status,operation_type,created_by,owner_organization_id,
    is_synthetic,item_description,quantity,quantity_unit,location_label
  )
  VALUES(
    generated_reference,operation_title,'draft','standard',caller,target_owner_organization,
    (owner_is_synthetic OR counterparty_is_synthetic),
    btrim(target_item_description),target_quantity,btrim(target_quantity_unit),
    btrim(target_location_label)
  )
  RETURNING id INTO new_operation_id;

  -- The initiator is recorded as a participant, not as having accepted
  -- commercial terms. The counterparty receives an independent invitation.
  INSERT INTO public.operation_participants(
    operation_id,organization_id,participant_role,status,invited_by,
    accepted_by,accepted_at,responsibility
  )
  VALUES
    (new_operation_id,target_owner_organization,target_owner_role,'accepted',caller,
     caller,clock_timestamp(),'Parte iniciadora; pendiente de completar y enviar la propuesta comercial'),
    (new_operation_id,target_counterparty_organization,counterparty_role,'invited',caller,
     NULL,NULL,'Revisar la propuesta y aceptar, rechazar o solicitar cambios');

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
      'carrier_required',false
    ),
    request_key
  );

  RETURN new_operation_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.create_buyer_seller_operation_draft(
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
LANGUAGE sql
SECURITY INVOKER
SET search_path TO ''
AS $function$
  SELECT private.create_buyer_seller_operation_draft(
    $1,$2,$3,$4,$5,$6,$7,$8,$9
  )
$function$;

REVOKE ALL ON FUNCTION private.create_buyer_seller_operation_draft(
  uuid,text,uuid,text,numeric,text,text,boolean,uuid
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.create_buyer_seller_operation_draft(
  uuid,text,uuid,text,numeric,text,text,boolean,uuid
) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.create_buyer_seller_operation_draft(
  uuid,text,uuid,text,numeric,text,text,boolean,uuid
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_buyer_seller_operation_draft(
  uuid,text,uuid,text,numeric,text,text,boolean,uuid
) TO authenticated, service_role;

COMMENT ON FUNCTION public.create_buyer_seller_operation_draft(
  uuid,text,uuid,text,numeric,text,text,boolean,uuid
) IS
  'Creates an audited draft for two buyer/seller organizations after explicit initiator confirmation. No carrier or commercial acceptance is implied.';
