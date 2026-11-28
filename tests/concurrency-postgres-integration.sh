#!/usr/bin/env bash
set -euo pipefail
PGHOST="$(printenv PGHOST || printf localhost)"
PGPORT="$(printenv PGPORT || printf 5432)"
PGUSER="$(printenv PGUSER || printf postgres)"
PGDATABASE="$(printenv PGDATABASE || printf fia_inventory_test)"
PGPASSWORD="$(printenv PGPASSWORD || printf postgres)"
export PGHOST PGPORT PGUSER PGDATABASE PGPASSWORD
tmp_dir="$(mktemp -d)"
holder_pid=""
cleanup() { if [[ -n "$holder_pid" ]]; then kill "$holder_pid" 2>/dev/null || true; fi; rm -rf "$tmp_dir"; }
trap cleanup EXIT
psql_admin() { psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" "$@"; }

# Two authenticated requests race for 7 units each from 10 units of stock.
psql_admin <<'SQL'
insert into public.inventory_items
  (id,organization_id,sku,description,created_by)
values ('40000000-0000-0000-0000-000000000003',
        '20000000-0000-0000-0000-000000000001',
        'SKU-CONCURRENCY','Concurrency test fixture',
        '10000000-0000-0000-0000-000000000001');
set request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';
set role authenticated;
select public.record_inventory_movement(
  '40000000-0000-0000-0000-000000000003','in',10,
  'Concurrency test opening stock',
  '50000000-0000-0000-0000-000000000021',null);
reset role;
SQL

ready_file="$tmp_dir/inventory-lock-ready"
(
  psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" >"$tmp_dir/reservation-a.log" 2>&1 <<SQL
begin;
select id from public.inventory_items where id='40000000-0000-0000-0000-000000000003' for update;
\! touch "$ready_file"
select pg_sleep(2);
set local role authenticated;
set local request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';
select public.reserve_inventory_item(
 '40000000-0000-0000-0000-000000000003',
 '30000000-0000-0000-0000-000000000001',7,
 '50000000-0000-0000-0000-000000000022');
commit;
SQL
) &
holder_pid=$!
for _ in $(seq 1 100); do [[ -f "$ready_file" ]] && break; sleep 0.05; done
[[ -f "$ready_file" ]] || { echo "FAIL: inventory lock holder not ready"; cat "$tmp_dir/reservation-a.log"; exit 1; }

set +e
psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" >"$tmp_dir/reservation-b.log" 2>&1 <<'SQL' &
set role authenticated;
set request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';
select public.reserve_inventory_item(
 '40000000-0000-0000-0000-000000000003',
 '30000000-0000-0000-0000-000000000001',7,
 '50000000-0000-0000-0000-000000000023');
SQL
caller_pid=$!
wait "$holder_pid"; holder_pid=""
wait "$caller_pid"
reservation_b_status=$?
set -e
if [[ "$reservation_b_status" -eq 0 ]] || ! grep -q "INSUFFICIENT_AVAILABLE_STOCK" "$tmp_dir/reservation-b.log"; then
  echo "FAIL: concurrent over-reservation was not rejected"; cat "$tmp_dir/reservation-a.log" "$tmp_dir/reservation-b.log"; exit 1
fi
psql_admin -Atc "select case when count(*)=1 and coalesce(sum(quantity),0)=7 then 'PASS' else 'FAIL' end from public.inventory_reservations where item_id='40000000-0000-0000-0000-000000000003' and status='reserved'" | grep -qx PASS

# Caller passes the first access check, blocks on the operation row, then
# membership is revoked before the RPC's post-lock authorization recheck.
ready_file="$tmp_dir/operation-lock-ready"
(
  psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" >"$tmp_dir/operation-holder.log" 2>&1 <<SQL
begin;
select id from public.operations where id='30000000-0000-0000-0000-000000000001' for update;
\! touch "$ready_file"
select pg_sleep(4);
commit;
SQL
) &
holder_pid=$!
for _ in $(seq 1 100); do [[ -f "$ready_file" ]] && break; sleep 0.05; done
[[ -f "$ready_file" ]] || { echo "FAIL: operation lock holder not ready"; cat "$tmp_dir/operation-holder.log"; exit 1; }

set +e
PGAPPNAME=fia-revocation-race-caller psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" >"$tmp_dir/revocation-caller.log" 2>&1 <<'SQL' &
set role authenticated;
set request.jwt.claim.sub = '10000000-0000-0000-0000-000000000002';
select public.transition_operation(
 '30000000-0000-0000-0000-000000000001','disputed',
 (select version from public.operations where id='30000000-0000-0000-0000-000000000001'),
 '50000000-0000-0000-0000-000000000024');
SQL
caller_pid=$!
set -e

blocked=0
for _ in $(seq 1 100); do
  waiting="$(psql_admin -Atc "select count(*) from pg_stat_activity where application_name='fia-revocation-race-caller' and wait_event_type='Lock'")"
  if [[ "$waiting" -gt 0 ]]; then blocked=1; break; fi
  if ! kill -0 "$caller_pid" 2>/dev/null; then break; fi
  sleep 0.05
done
if [[ "$blocked" -ne 1 ]]; then
  kill "$caller_pid" 2>/dev/null || true
  wait "$caller_pid" 2>/dev/null || true
  wait "$holder_pid" 2>/dev/null || true
  holder_pid=""
  echo "FAIL: caller did not reach expected operation-row lock wait"; cat "$tmp_dir/revocation-caller.log"; exit 1
fi
psql_admin -v ON_ERROR_STOP=1 -c "delete from public.organization_members where organization_id='20000000-0000-0000-0000-000000000002' and user_id='10000000-0000-0000-0000-000000000002'"
wait "$holder_pid"; holder_pid=""
set +e
wait "$caller_pid"
revocation_status=$?
set -e
if [[ "$revocation_status" -eq 0 ]] || ! grep -q "OPERATION_NOT_ACCESSIBLE" "$tmp_dir/revocation-caller.log"; then
  echo "FAIL: transition was not rejected after membership revocation"; cat "$tmp_dir/revocation-caller.log"; exit 1
fi
echo "CONCURRENT INVENTORY RESERVATION + MEMBERSHIP REVOCATION RACE: PASS"

# Two concurrent invitation acceptances by the same multi-company account must
# serialize on the operation row; exactly one role can be bound to that user.
psql_admin <<'SQL'
update public.organization_members
set status='active'
where organization_id='20000000-0000-0000-0000-000000000001'
  and user_id='10000000-0000-0000-0000-000000000001';

insert into public.operations
  (id,reference,title,status,created_by,owner_organization_id)
values
  ('30000000-0000-0000-0000-000000000007',
   'FIA-CONCURRENT-ROLE-001',
   'Concurrent role acceptance test',
   'draft',
   '10000000-0000-0000-0000-000000000006',
   '20000000-0000-0000-0000-000000000001');

insert into public.operation_participants
  (operation_id,organization_id,participant_role,status,invited_by)
values
  ('30000000-0000-0000-0000-000000000007','20000000-0000-0000-0000-000000000001','seller','invited','10000000-0000-0000-0000-000000000006'),
  ('30000000-0000-0000-0000-000000000007','20000000-0000-0000-0000-000000000002','buyer','invited','10000000-0000-0000-0000-000000000006'),
  ('30000000-0000-0000-0000-000000000007','20000000-0000-0000-0000-000000000003','carrier','invited','10000000-0000-0000-0000-000000000006');
SQL

ready_file="$tmp_dir/accept-operation-lock-ready"
(
  psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" >"$tmp_dir/accept-operation-holder.log" 2>&1 <<SQL
begin;
select id from public.operations
where id='30000000-0000-0000-0000-000000000007'
for update;
\\! touch "$ready_file"
select pg_sleep(3);
commit;
SQL
) &
holder_pid=$!
for _ in $(seq 1 100); do [[ -f "$ready_file" ]] && break; sleep 0.05; done
[[ -f "$ready_file" ]] || { echo "FAIL: accept-operation lock holder not ready"; cat "$tmp_dir/accept-operation-holder.log"; exit 1; }

set +e
PGAPPNAME=fia-accept-seller psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" >"$tmp_dir/accept-seller.log" 2>&1 <<'SQL' &
set role authenticated;
set request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';
select public.accept_operation_invitation(
 '30000000-0000-0000-0000-000000000007','seller',
 '50000000-0000-0000-0000-000000000129');
SQL
accept_seller_pid=$!
PGAPPNAME=fia-accept-buyer psql -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" >"$tmp_dir/accept-buyer.log" 2>&1 <<'SQL' &
set role authenticated;
set request.jwt.claim.sub = '10000000-0000-0000-0000-000000000001';
select public.accept_operation_invitation(
 '30000000-0000-0000-0000-000000000007','buyer',
 '50000000-0000-0000-0000-000000000130');
SQL
accept_buyer_pid=$!
set -e

blocked=0
for _ in $(seq 1 100); do
  waiting="$(psql_admin -Atc "select count(*) from pg_stat_activity where application_name in ('fia-accept-seller','fia-accept-buyer') and wait_event_type='Lock'")"
  if [[ "$waiting" -eq 2 ]]; then blocked=1; break; fi
  if ! kill -0 "$accept_seller_pid" 2>/dev/null && ! kill -0 "$accept_buyer_pid" 2>/dev/null; then break; fi
  sleep 0.05
done
if [[ "$blocked" -ne 1 ]]; then
  kill "$accept_seller_pid" "$accept_buyer_pid" 2>/dev/null || true
  wait "$accept_seller_pid" 2>/dev/null || true
  wait "$accept_buyer_pid" 2>/dev/null || true
  wait "$holder_pid" 2>/dev/null || true
  holder_pid=""
  echo "FAIL: both role acceptance calls did not reach the operation-row lock"; cat "$tmp_dir/accept-seller.log" "$tmp_dir/accept-buyer.log"; exit 1
fi

wait "$holder_pid"; holder_pid=""
set +e
wait "$accept_seller_pid"; accept_seller_status=$?
wait "$accept_buyer_pid"; accept_buyer_status=$?
set -e
if [[ "$accept_seller_status" -eq "$accept_buyer_status" ]]; then
  echo "FAIL: expected exactly one role acceptance to succeed"; cat "$tmp_dir/accept-seller.log" "$tmp_dir/accept-buyer.log"; exit 1
fi
if [[ "$accept_seller_status" -ne 0 ]] && ! grep -q "IDENTITY_ALREADY_BOUND_TO_ANOTHER_ROLE" "$tmp_dir/accept-seller.log"; then
  echo "FAIL: seller acceptance failed for an unexpected reason"; cat "$tmp_dir/accept-seller.log"; exit 1
fi
if [[ "$accept_buyer_status" -ne 0 ]] && ! grep -q "IDENTITY_ALREADY_BOUND_TO_ANOTHER_ROLE" "$tmp_dir/accept-buyer.log"; then
  echo "FAIL: buyer acceptance failed for an unexpected reason"; cat "$tmp_dir/accept-buyer.log"; exit 1
fi
psql_admin -Atc "select case when count(*)=1 and count(*) filter (where accepted_by='10000000-0000-0000-0000-000000000001')=1 then 'PASS' else 'FAIL' end from public.operation_participants where operation_id='30000000-0000-0000-0000-000000000007' and status='accepted'" | grep -qx PASS

psql_admin -c "update public.organization_members set status='suspended' where organization_id='20000000-0000-0000-0000-000000000001' and user_id='10000000-0000-0000-0000-000000000001'"
echo "CONCURRENT DISTINCT ROLE ACCEPTANCE RACE: PASS"

