#!/usr/bin/env bash
set -euo pipefail
: "${DB_NAME:?DB_NAME is required}"
: "${PGPASSWORD:?PGPASSWORD is required}"

wait_for_lock_waiter() {
  local app_name="$1"
  for _ in $(seq 1 50); do
    local waiting
    waiting=$(psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 \
      -c "SELECT count(*) FROM pg_stat_activity WHERE application_name='$app_name' AND wait_event_type='Lock';")
    if [[ "$waiting" -ge 1 ]]; then return 0; fi
    sleep 0.1
  done
  echo "Timed out waiting for PostgreSQL lock waiter: $app_name" >&2
  return 1
}
PAIR="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee01"
ASSET="canonical-sell-race-asset"
O1="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11"
O2="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee12"
O3="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee13"
O4="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee14"
K1="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee21"
K2="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee22"
K3="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee23"
K4="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee24"
LK1="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee31"
LK2="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee32"
LK3="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee33"
LK4="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee34"

# Market sell obtains the base-balance mutex first; Limit sell must fail closed.
SQL_M_FIRST="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$O1'; SELECT public.place_canonical_market_order('$PAIR','sell','0.7','$K1'); SELECT pg_sleep(5); COMMIT;"
SQL_L_BLOCKED="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$O1'; DO \$race\$ BEGIN BEGIN PERFORM public.place_canonical_limit_order('$PAIR','sell','0.6','10','$LK1'); RAISE EXCEPTION 'Limit unexpectedly overspent shared base balance'; EXCEPTION WHEN SQLSTATE 'P0001' THEN IF SQLERRM NOT LIKE 'Insufficient available BASE%' THEN RAISE; END IF; RAISE NOTICE 'EXPECTED_BLOCKED: %',SQLERRM; END; END \$race\$; COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_M_FIRST" > /tmp/digiarz-sell-market-first.log &
PID=$!; sleep 0.25
PGAPPNAME=digiarz_sell_limit_waiter psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "$SQL_L_BLOCKED" > /tmp/digiarz-sell-limit-blocked.log 2>&1 &
PID_B=$!
wait_for_lock_waiter digiarz_sell_limit_waiter
wait "$PID_B"
wait "$PID"
grep -q '"status": "pending"' /tmp/digiarz-sell-market-first.log
grep -q 'EXPECTED_BLOCKED: Insufficient available BASE' /tmp/digiarz-sell-limit-blocked.log

# Reverse lock order: Limit sell owns the mutex; Market sell must fail closed.
SQL_L_FIRST="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$O2'; SELECT public.place_canonical_limit_order('$PAIR','sell','0.6','10','$LK2'); SELECT pg_sleep(2); COMMIT;"
SQL_M_BLOCKED="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$O2'; DO \$race\$ BEGIN BEGIN PERFORM public.place_canonical_market_order('$PAIR','sell','0.7','$K2'); RAISE EXCEPTION 'Market unexpectedly overspent shared base balance'; EXCEPTION WHEN SQLSTATE 'P0001' THEN IF SQLERRM NOT LIKE 'Insufficient available base asset%' THEN RAISE; END IF; RAISE NOTICE 'EXPECTED_BLOCKED: %',SQLERRM; END; END \$race\$; COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_L_FIRST" > /tmp/digiarz-sell-limit-first.log &
PID=$!; sleep 0.25
PGAPPNAME=digiarz_sell_market_waiter psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "$SQL_M_BLOCKED" > /tmp/digiarz-sell-market-blocked.log 2>&1 &
PID_B=$!
wait_for_lock_waiter digiarz_sell_market_waiter
wait "$PID_B"
wait "$PID"
grep -q '"status": "pending"' /tmp/digiarz-sell-limit-first.log
grep -q 'EXPECTED_BLOCKED: Insufficient available base asset' /tmp/digiarz-sell-market-blocked.log

# Cancellation wins the base mutex; a waiting Market sell proceeds only after release commits.
ORDER3=$(psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "SET ROLE authenticated; SET request.jwt.claim.sub='$O3'; SELECT public.place_canonical_limit_order('$PAIR','sell','0.6','10','$LK3')->>'order_id';")
SQL_CANCEL_FIRST="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$O3'; SELECT public.cancel_canonical_limit_order('$ORDER3'); SELECT pg_sleep(2); COMMIT;"
SQL_MARKET_AFTER="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$O3'; SELECT public.place_canonical_market_order('$PAIR','sell','0.7','$K3'); COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_CANCEL_FIRST" > /tmp/digiarz-sell-cancel-first.log &
PID=$!; sleep 0.25
PGAPPNAME=digiarz_sell_market_after_cancel_waiter psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_MARKET_AFTER" > /tmp/digiarz-sell-market-after-cancel.log &
PID_B=$!
wait_for_lock_waiter digiarz_sell_market_after_cancel_waiter
wait "$PID_B"
wait "$PID"
grep -q '"cancelled": true' /tmp/digiarz-sell-cancel-first.log
grep -q '"status": "pending"' /tmp/digiarz-sell-market-after-cancel.log

# Existing Limit reservation blocks Market; cancellation then releases exact base amount.
ORDER4=$(psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "SET ROLE authenticated; SET request.jwt.claim.sub='$O4'; SELECT public.place_canonical_limit_order('$PAIR','sell','0.6','10','$LK4')->>'order_id';")
SQL_M_BLOCKED_AFTER="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$O4'; DO \$race\$ BEGIN BEGIN PERFORM public.place_canonical_market_order('$PAIR','sell','0.7','$K4'); RAISE EXCEPTION 'Market unexpectedly spent Limit-reserved base'; EXCEPTION WHEN SQLSTATE 'P0001' THEN IF SQLERRM NOT LIKE 'Insufficient available base asset%' THEN RAISE; END IF; RAISE NOTICE 'EXPECTED_BLOCKED: %',SQLERRM; END; END \$race\$; COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "$SQL_M_BLOCKED_AFTER" > /tmp/digiarz-sell-market-blocked-after.log 2>&1
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "SET ROLE authenticated; SET request.jwt.claim.sub='$O4'; SELECT public.cancel_canonical_limit_order('$ORDER4');" > /tmp/digiarz-sell-cancel-after.log
grep -q 'EXPECTED_BLOCKED: Insufficient available base asset' /tmp/digiarz-sell-market-blocked-after.log
grep -q '"cancelled": true' /tmp/digiarz-sell-cancel-after.log

# Verify exact reservation/ledger conservation and that cancelled funds are fully released.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 <<SQL
DO \$verify\$
DECLARE
  v_orders integer; v_reservations integer; v_ledger integer; v_outbox integer;
  v_reserved numeric(50,24); v_release numeric(50,24); v_status text;
BEGIN
  SELECT count(*) INTO v_orders FROM public.canonical_demo_orders WHERE user_id='$O1';
  SELECT count(*) INTO v_reservations FROM public.canonical_order_reservations WHERE user_id='$O1' AND status='reserved';
  SELECT count(*),COALESCE(sum(amount),0) INTO v_ledger,v_release FROM public.canonical_demo_ledger_entries WHERE user_id='$O1' AND entry_type='reserve';
  SELECT count(*) INTO v_outbox FROM public.canonical_order_outbox WHERE user_id='$O1';
  SELECT COALESCE(sum(reserved_amount-consumed_amount-released_amount),0) INTO v_reserved FROM public.canonical_order_reservations WHERE user_id='$O1' AND reserved_asset='BASE' AND status IN ('reserved','partially_consumed');
  IF v_orders<>1 OR v_reservations<>1 OR v_ledger<>1 OR v_outbox<>1 OR v_reserved<>0.7 OR v_release<>-0.7 OR v_reserved>1 THEN
    RAISE EXCEPTION 'Market-first sell conservation failed: orders %, reservations %, ledger %, outbox %, reserved %, ledger total %',v_orders,v_reservations,v_ledger,v_outbox,v_reserved,v_release;
  END IF;

  SELECT count(*) INTO v_orders FROM public.canonical_demo_orders WHERE user_id='$O2';
  SELECT count(*) INTO v_reservations FROM public.canonical_order_reservations WHERE user_id='$O2' AND status='reserved';
  SELECT count(*),COALESCE(sum(amount),0) INTO v_ledger,v_release FROM public.canonical_demo_ledger_entries WHERE user_id='$O2' AND entry_type='reserve';
  SELECT count(*) INTO v_outbox FROM public.canonical_order_outbox WHERE user_id='$O2';
  SELECT COALESCE(sum(reserved_amount-consumed_amount-released_amount),0) INTO v_reserved FROM public.canonical_order_reservations WHERE user_id='$O2' AND reserved_asset='BASE' AND status IN ('reserved','partially_consumed');
  IF v_orders<>1 OR v_reservations<>1 OR v_ledger<>1 OR v_outbox<>1 OR v_reserved<>0.6 OR v_release<>-0.6 OR v_reserved>1 THEN
    RAISE EXCEPTION 'Limit-first sell conservation failed: orders %, reservations %, ledger %, outbox %, reserved %, ledger total %',v_orders,v_reservations,v_ledger,v_outbox,v_reserved,v_release;
  END IF;

  SELECT status INTO v_status FROM public.canonical_demo_orders WHERE id='$ORDER3' AND user_id='$O3';
  SELECT released_amount INTO v_release FROM public.canonical_order_reservations WHERE order_id='$ORDER3' AND user_id='$O3';
  SELECT count(*) INTO v_ledger FROM public.canonical_demo_ledger_entries WHERE order_id='$ORDER3' AND user_id='$O3' AND entry_type='release' AND amount=0.6;
  IF v_status<>'cancelled' OR v_release<>0.6 OR v_ledger<>1 THEN RAISE EXCEPTION 'Cancel-first sell release mismatch'; END IF;
  SELECT count(*) INTO v_orders FROM public.canonical_demo_orders WHERE user_id='$O3' AND order_type='market';
  IF v_orders<>1 THEN RAISE EXCEPTION 'Market after committed cancel was not accepted exactly once'; END IF;

  SELECT status INTO v_status FROM public.canonical_demo_orders WHERE id='$ORDER4' AND user_id='$O4';
  SELECT released_amount INTO v_release FROM public.canonical_order_reservations WHERE order_id='$ORDER4' AND user_id='$O4';
  SELECT count(*) INTO v_ledger FROM public.canonical_demo_ledger_entries WHERE order_id='$ORDER4' AND user_id='$O4' AND entry_type='release' AND amount=0.6;
  SELECT COALESCE(sum(reserved_amount-consumed_amount-released_amount),0) INTO v_reserved FROM public.canonical_order_reservations WHERE user_id='$O4' AND reserved_asset='BASE' AND status IN ('reserved','partially_consumed');
  IF v_status<>'cancelled' OR v_release<>0.6 OR v_ledger<>1 OR v_reserved<>0 THEN RAISE EXCEPTION 'Market-blocked/cancel sell conservation mismatch'; END IF;
  SELECT count(*) INTO v_orders FROM public.canonical_demo_orders WHERE user_id='$O4' AND order_type='market';
  IF v_orders<>0 THEN RAISE EXCEPTION 'Blocked Market sell was unexpectedly persisted'; END IF;
END
\$verify\$;
SQL
echo "canonical sell-side Market/Limit/cancel two-session reservation races: PASS"
