\set ON_ERROR_STOP on

-- Hosted TEST / isolated CI PostgreSQL integration test.
-- All fixtures, Auth rows, grants and operations are rolled back at the end.
BEGIN;

INSERT INTO auth.users(
  id,aud,role,email,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at
) VALUES
 ('91000000-0000-0000-0000-000000000001','authenticated','authenticated','fia-buyer-test@example.invalid',now(),'{}','{}',now(),now()),
 ('91000000-0000-0000-0000-000000000002','authenticated','authenticated','fia-seller-test@example.invalid',now(),'{}','{}',now(),now()),
 ('91000000-0000-0000-0000-000000000003','authenticated','authenticated','fia-no-grant-test@example.invalid',now(),'{}','{}',now(),now());

INSERT INTO public.pilot_access_requests(
  id,user_id,organization_id,requested_member_role,status,reviewed_by,reviewed_at,created_at,updated_at
) VALUES
 ('92000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001',
  (SELECT id FROM public.organizations WHERE demo_code='SYN-NARINO'),
  'member','approved','91000000-0000-0000-0000-000000000001',now(),now(),now()),
 ('92000000-0000-0000-0000-000000000002','91000000-0000-0000-0000-000000000002',
  (SELECT id FROM public.organizations WHERE demo_code='SYN-RECALVO'),
  'member','approved','91000000-0000-0000-0000-000000000002',now(),now(),now());

INSERT INTO public.organization_members(organization_id,user_id,member_role,status)
VALUES
 ((SELECT id FROM public.organizations WHERE demo_code='SYN-NARINO'),'91000000-0000-0000-0000-000000000001','member','active'),
 ((SELECT id FROM public.organizations WHERE demo_code='SYN-RECALVO'),'91000000-0000-0000-0000-000000000002','member','active'),
 ((SELECT id FROM public.organizations WHERE demo_code='SYN-RECALVO'),'91000000-0000-0000-0000-000000000003','member','active');

INSERT INTO private.pilot_access_grants(
  id,request_id,user_id,organization_id,request_key,approved_at,approved_by_db_role,expires_at
) VALUES
 ('93000000-0000-0000-0000-000000000001','92000000-0000-0000-0000-000000000001',
  '91000000-0000-0000-0000-000000000001',
  (SELECT id FROM public.organizations WHERE demo_code='SYN-NARINO'),
  '94000000-0000-0000-0000-000000000001',now(),'postgres',now()+interval '7 days'),
 ('93000000-0000-0000-0000-000000000002','92000000-0000-0000-0000-000000000002',
  '91000000-0000-0000-0000-000000000002',
  (SELECT id FROM public.organizations WHERE demo_code='SYN-RECALVO'),
  '94000000-0000-0000-0000-000000000002',now(),'postgres',now()+interval '7 days');

CREATE TEMP TABLE buyer_seller_test_results(
  case_name text PRIMARY KEY,
  operation_id uuid
);
GRANT INSERT,SELECT ON buyer_seller_test_results TO authenticated;

-- Buyer starts. A retry with the same request key and payload must return
-- the same operation. Missing explicit confirmation and invalid quantity fail.
SET LOCAL request.jwt.claim.sub='91000000-0000-0000-0000-000000000001';
SET LOCAL ROLE authenticated;
DO $buyer_starts_and_retry_is_idempotent$
DECLARE
  first_id uuid;
  retry_id uuid;
  owner_org uuid;
  counterparty_org uuid;
BEGIN
  SELECT id INTO owner_org FROM public.organizations WHERE demo_code='SYN-NARINO';
  SELECT id INTO counterparty_org FROM public.organizations WHERE demo_code='SYN-RECALVO';

  first_id := public.create_buyer_seller_operation_draft(
    owner_org,'buyer',counterparty_org,'Maíz ecológico',12.500,'toneladas',
    'Almacén de Nariño',true,'95000000-0000-0000-0000-000000000001'
  );
  retry_id := public.create_buyer_seller_operation_draft(
    owner_org,'buyer',counterparty_org,'Maíz ecológico',12.500,'toneladas',
    'Almacén de Nariño',true,'95000000-0000-0000-0000-000000000001'
  );
  IF first_id IS DISTINCT FROM retry_id THEN
    RAISE EXCEPTION 'IDEMPOTENT_RETRY_RETURNED_DIFFERENT_OPERATION';
  END IF;
  INSERT INTO buyer_seller_test_results VALUES ('buyer_initiates',first_id);

  BEGIN
    PERFORM public.create_buyer_seller_operation_draft(
      owner_org,'buyer',counterparty_org,'Maíz ecológico',12.500,'toneladas',
      'Almacén de Nariño',false,'95000000-0000-0000-0000-000000000002'
    );
    RAISE EXCEPTION 'MISSING_EXPLICIT_CONFIRMATION_WAS_ACCEPTED';
  EXCEPTION WHEN invalid_parameter_value THEN
    IF SQLERRM <> 'START_CONFIRMATION_REQUIRED' THEN RAISE; END IF;
  END;

  BEGIN
    PERFORM public.create_buyer_seller_operation_draft(
      owner_org,'buyer',counterparty_org,'Maíz ecológico',0,'toneladas',
      'Almacén de Nariño',true,'95000000-0000-0000-0000-000000000003'
    );
    RAISE EXCEPTION 'ZERO_QUANTITY_WAS_ACCEPTED';
  EXCEPTION WHEN invalid_parameter_value THEN
    IF SQLERRM <> 'INVALID_QUANTITY' THEN RAISE; END IF;
  END;

  BEGIN
    PERFORM public.create_buyer_seller_operation_draft(
      owner_org,'buyer',owner_org,'Maíz ecológico',12.500,'toneladas',
      'Almacén de Nariño',true,'95000000-0000-0000-0000-000000000006'
    );
    RAISE EXCEPTION 'SAME_ORGANIZATION_USED_FOR_BOTH_PARTIES';
  EXCEPTION WHEN invalid_parameter_value THEN
    IF SQLERRM <> 'TWO_DISTINCT_ORGANIZATIONS_REQUIRED' THEN RAISE; END IF;
  END;

  BEGIN
    PERFORM public.create_buyer_seller_operation_draft(
      owner_org,'buyer',counterparty_org,'Maíz ecológico modificado',12.500,'toneladas',
      'Almacén de Nariño',true,'95000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD_WAS_ACCEPTED';
  EXCEPTION WHEN invalid_parameter_value THEN
    IF SQLERRM <> 'IDEMPOTENCY_KEY_REUSED' THEN RAISE; END IF;
  END;
END
$buyer_starts_and_retry_is_idempotent$;
RESET ROLE;

-- The selected counterparty must not see an unsent draft or its participant rows.
SET LOCAL request.jwt.claim.sub='91000000-0000-0000-0000-000000000002';
SET LOCAL ROLE authenticated;
DO $counterparty_cannot_read_unsent_buyer_draft$
DECLARE op_id uuid;
BEGIN
  SELECT operation_id INTO op_id FROM buyer_seller_test_results WHERE case_name='buyer_initiates';
  IF EXISTS (SELECT 1 FROM public.operations WHERE id=op_id) THEN
    RAISE EXCEPTION 'COUNTERPARTY_CAN_READ_UNSENT_DRAFT';
  END IF;
  IF EXISTS (SELECT 1 FROM public.operation_participants WHERE operation_id=op_id) THEN
    RAISE EXCEPTION 'COUNTERPARTY_CAN_READ_UNSENT_PARTICIPANTS';
  END IF;
END
$counterparty_cannot_read_unsent_buyer_draft$;
RESET ROLE;

-- Seller can start the same buyer/seller flow in the opposite direction.
SET LOCAL request.jwt.claim.sub='91000000-0000-0000-0000-000000000002';
SET LOCAL ROLE authenticated;
DO $seller_can_also_initiate$
DECLARE
  op_id uuid;
  owner_org uuid;
  counterparty_org uuid;
BEGIN
  SELECT id INTO owner_org FROM public.organizations WHERE demo_code='SYN-RECALVO';
  SELECT id INTO counterparty_org FROM public.organizations WHERE demo_code='SYN-NARINO';
  op_id := public.create_buyer_seller_operation_draft(
    owner_org,'seller',counterparty_org,'Tractor agrícola',1,'unidad',
    'Finca de demostración',true,'95000000-0000-0000-0000-000000000004'
  );
  INSERT INTO buyer_seller_test_results VALUES ('seller_initiates',op_id);
END
$seller_can_also_initiate$;
RESET ROLE;

-- The buyer must likewise be unable to read the seller's unsent draft.
SET LOCAL request.jwt.claim.sub='91000000-0000-0000-0000-000000000001';
SET LOCAL ROLE authenticated;
DO $counterparty_cannot_read_unsent_seller_draft$
DECLARE op_id uuid;
BEGIN
  SELECT operation_id INTO op_id FROM buyer_seller_test_results WHERE case_name='seller_initiates';
  IF EXISTS (SELECT 1 FROM public.operations WHERE id=op_id) THEN
    RAISE EXCEPTION 'COUNTERPARTY_CAN_READ_UNSENT_SELLER_DRAFT';
  END IF;
END
$counterparty_cannot_read_unsent_seller_draft$;
RESET ROLE;

-- Active membership alone is not enough for a synthetic pilot organization:
-- the caller must have an active, unexpired pilot grant.
SET LOCAL request.jwt.claim.sub='91000000-0000-0000-0000-000000000003';
SET LOCAL ROLE authenticated;
DO $membership_without_pilot_grant_is_rejected$
DECLARE owner_org uuid; counterparty_org uuid;
BEGIN
  SELECT id INTO owner_org FROM public.organizations WHERE demo_code='SYN-RECALVO';
  SELECT id INTO counterparty_org FROM public.organizations WHERE demo_code='SYN-NARINO';
  BEGIN
    PERFORM public.create_buyer_seller_operation_draft(
      owner_org,'seller',counterparty_org,'Pieza ficticia',2,'unidades',
      'Almacén',true,'95000000-0000-0000-0000-000000000005'
    );
    RAISE EXCEPTION 'MEMBERSHIP_WITHOUT_PILOT_GRANT_WAS_ACCEPTED';
  EXCEPTION WHEN insufficient_privilege THEN
    IF SQLERRM <> 'ACTIVE_PILOT_ACCESS_REQUIRED' THEN RAISE; END IF;
  END;
END
$membership_without_pilot_grant_is_rejected$;
RESET ROLE;

-- Unauthenticated requests are rejected even if the request payload is valid.
SET LOCAL request.jwt.claim.sub='';
SET LOCAL ROLE authenticated;
DO $anonymous_cannot_create$
DECLARE owner_org uuid; counterparty_org uuid;
BEGIN
  SELECT id INTO owner_org FROM public.organizations WHERE demo_code='SYN-NARINO';
  SELECT id INTO counterparty_org FROM public.organizations WHERE demo_code='SYN-RECALVO';
  BEGIN
    PERFORM public.create_buyer_seller_operation_draft(
      owner_org,'buyer',counterparty_org,'Maíz',1,'tonelada',
      'Almacén',true,'95000000-0000-0000-0000-000000000007'
    );
    RAISE EXCEPTION 'UNAUTHENTICATED_CREATION_WAS_ACCEPTED';
  EXCEPTION WHEN insufficient_privilege THEN
    IF SQLERRM <> 'AUTH_REQUIRED' THEN RAISE; END IF;
  END;
END
$anonymous_cannot_create$;
RESET ROLE;

DO $buyer_seller_draft_invariants$
DECLARE
  op_id uuid;
  op public.operations;
  participant_count integer;
  carrier_count integer;
  initiator_count integer;
  counterparty_count integer;
BEGIN
  SELECT operation_id INTO op_id FROM buyer_seller_test_results WHERE case_name='buyer_initiates';
  SELECT * INTO op FROM public.operations WHERE id=op_id;

  IF op.status <> 'draft'
     OR op.amount_cents IS NOT NULL
     OR op.quantity <> 12.500
     OR op.quantity_unit <> 'toneladas'
     OR op.location_label <> 'Almacén de Nariño'
     OR op.item_description <> 'Maíz ecológico'
     OR NOT op.is_synthetic THEN
    RAISE EXCEPTION 'BUYER_DRAFT_FIELDS_OR_STATE_INVALID';
  END IF;

  SELECT count(*) INTO participant_count
  FROM public.operation_participants WHERE operation_id=op_id;
  SELECT count(*) INTO carrier_count
  FROM public.operation_participants WHERE operation_id=op_id AND participant_role='carrier';
  SELECT count(*) INTO initiator_count
  FROM public.operation_participants
  WHERE operation_id=op_id AND status='accepted' AND accepted_by='91000000-0000-0000-0000-000000000001';
  SELECT count(*) INTO counterparty_count
  FROM public.operation_participants
  WHERE operation_id=op_id AND status='invited' AND participant_role='seller';

  IF participant_count <> 1 OR carrier_count <> 0 OR initiator_count <> 1 OR counterparty_count <> 0 THEN
    RAISE EXCEPTION 'UNSENT_DRAFT_MUST_HAVE_ONLY_THE_INITIATOR_AS_PARTICIPANT';
  END IF;
  IF op.counterparty_organization_id IS DISTINCT FROM
       (SELECT id FROM public.organizations WHERE demo_code='SYN-RECALVO')
     OR op.initiator_role IS DISTINCT FROM 'buyer'
     OR op.counterparty_role IS DISTINCT FROM 'seller' THEN
    RAISE EXCEPTION 'COUNTERPARTY_MUST_BE_IDENTIFIED_WITHOUT_BEING_INVITED';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.operation_audit_events
    WHERE operation_id=op_id AND event_type='operation.created'
      AND event_data->>'creation_flow'='BUYER_SELLER_DRAFT_V1'
      AND event_data->>'initiator_confirmed'='true'
      AND event_data->>'commercial_terms_accepted'='false'
      AND event_data->>'counterparty_invited'='false'
      AND event_data->>'carrier_required'='false'
  ) THEN
    RAISE EXCEPTION 'DRAFT_AUDIT_EVENT_MISSING_OR_INCORRECT';
  END IF;

  IF (SELECT count(*) FROM buyer_seller_test_results) <> 2 THEN
    RAISE EXCEPTION 'BOTH_INITIATOR_ROLES_NOT_TESTED';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE schemaname='public' AND indexname='operations_counterparty_organization_id_idx'
  ) THEN
    RAISE EXCEPTION 'COUNTERPARTY_FOREIGN_KEY_INDEX_MISSING';
  END IF;
END
$buyer_seller_draft_invariants$;

SELECT case_name,operation_id FROM buyer_seller_test_results ORDER BY case_name;
ROLLBACK;
