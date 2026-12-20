\set ON_ERROR_STOP on

-- This script runs only against the ephemeral local Supabase database.
-- It approves the pending synthetic pilot requests created by the UI signup flow.
SELECT private.approve_pilot_access_request(
  r.id,
  statement_timestamp() + interval '7 days',
  gen_random_uuid()
)
FROM public.pilot_access_requests r
JOIN auth.users u ON u.id = r.user_id
JOIN public.organizations o ON o.id = r.organization_id
WHERE u.email = :'buyer_email'
  AND o.demo_code = 'SYN-NARINO'
  AND r.status = 'pending';

SELECT private.approve_pilot_access_request(
  r.id,
  statement_timestamp() + interval '7 days',
  gen_random_uuid()
)
FROM public.pilot_access_requests r
JOIN auth.users u ON u.id = r.user_id
JOIN public.organizations o ON o.id = r.organization_id
WHERE u.email = :'seller_email'
  AND o.demo_code = 'SYN-RECALVO'
  AND r.status = 'pending';
