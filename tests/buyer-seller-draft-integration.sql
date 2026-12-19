\set ON_ERROR_STOP on

-- RED contract test: the buyer/seller draft RPC must exist before its
-- implementation is considered available. This test is intentionally
-- expected to fail against the current TEST schema.
DO $buyer_seller_draft_rpc_must_exist$
BEGIN
  IF to_regprocedure(
    'public.create_buyer_seller_operation_draft(uuid,text,uuid,text,uuid,text,numeric,text,text,boolean,uuid)'
  ) IS NULL THEN
    RAISE EXCEPTION 'BUYER_SELLER_DRAFT_RPC_MISSING';
  END IF;
END
$buyer_seller_draft_rpc_must_exist$;
