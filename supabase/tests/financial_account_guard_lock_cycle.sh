#!/usr/bin/env bash
set -euo pipefail
DB_NAME="${DB_NAME:-digiarz_account_guard_lock_cycle_test}"
DB_ARGS=(-h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1)
wait_for() {
  local sql="$1" label="$2"
  for attempt in $(seq 1 100); do
    if [ "$(psql "${DB_ARGS[@]}" -At -c "$sql")" = "1" ]; then return 0; fi
    sleep 0.1
  done
  echo "Timed out waiting for: $label"
  return 1
}
# Mirrors the captured Limit worker's relevant lock order: order -> reservation -> wallet,
# then INSERT trade and transaction (both invoke the captured Production guard trigger).
PGAPPNAME=digiarz_guard_cycle_worker psql "${DB_ARGS[@]}" > /tmp/digiarz-guard-cycle-worker.log 2>&1 <<'SQL' &
BEGIN;
SET deadlock_timeout='100ms';
SELECT id FROM public.orders WHERE id='22222222-2222-4222-8222-222222222222' FOR UPDATE;
SELECT id FROM public.order_reservations WHERE order_id='22222222-2222-4222-8222-222222222222' FOR UPDATE;
SELECT user_id FROM public.wallets WHERE user_id='11111111-1111-4111-8111-111111111111' FOR UPDATE;
SELECT pg_sleep(5);
INSERT INTO public.trades(order_id,user_id)
VALUES ('22222222-2222-4222-8222-222222222222','11111111-1111-4111-8111-111111111111');
INSERT INTO public.transactions(user_id)
VALUES ('11111111-1111-4111-8111-111111111111');
COMMIT;
SQL
WORKER_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_guard_cycle_worker' AND state='active' AND query LIKE '%pg_sleep(5)%';" "worker holds order, reservation and wallet locks"
# Execute the exact captured Production deactivation function; its first UPDATE locks profile,
# then its reservation UPDATE waits for the worker. The guard trigger then needs profile FOR SHARE.
PGAPPNAME=digiarz_guard_cycle_deactivation psql "${DB_ARGS[@]}" > /tmp/digiarz-guard-cycle-deactivation.log 2>&1 <<'SQL' &
BEGIN;
SET deadlock_timeout='100ms';
SELECT public.deactivate_my_account();
COMMIT;
SQL
DEACTIVATION_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_guard_cycle_deactivation' AND wait_event_type='Lock' AND query LIKE 'UPDATE public.order_reservations%';" "actual deactivation function holds profile lock and waits on reservation"
WORKER_FAILED=0
DEACTIVATION_FAILED=0
wait "$WORKER_PID" || WORKER_FAILED=1
wait "$DEACTIVATION_PID" || DEACTIVATION_FAILED=1
cat /tmp/digiarz-guard-cycle-worker.log
cat /tmp/digiarz-guard-cycle-deactivation.log
if ! grep -Eiq 'deadlock detected' /tmp/digiarz-guard-cycle-worker.log /tmp/digiarz-guard-cycle-deactivation.log; then
  echo "Expected PostgreSQL to detect the profile-trigger/reservation lock cycle."
  exit 1
fi
if [ "$WORKER_FAILED" -eq 0 ] && [ "$DEACTIVATION_FAILED" -eq 0 ]; then
  echo "Both transactions committed despite the deliberately constructed lock cycle."
  exit 1
fi
# The deadlock victim rolls back atomically; either the worker's trade+transaction pair commits,
# or both are absent. Deactivation must leave the account inactive and reservation consistent.
psql "${DB_ARGS[@]}" -At -c "DO \$check\$ DECLARE t bigint; x bigint; active boolean; s text; BEGIN SELECT count(*) INTO t FROM public.trades; SELECT count(*) INTO x FROM public.transactions; SELECT is_active INTO active FROM public.profiles WHERE id='11111111-1111-4111-8111-111111111111'; SELECT status INTO s FROM public.order_reservations WHERE order_id='22222222-2222-4222-8222-222222222222'; IF t <> x OR t > 1 OR active IS DISTINCT FROM false OR s NOT IN ('released','consumed') THEN RAISE EXCEPTION 'post-deadlock invariant failure: trades %, transactions %, active %, reservation %',t,x,active,s; END IF; END; \$check\$;"
echo "PASS: exact deactivation function and all three Production guard triggers reproduced the lock cycle; atomic ledger and reservation invariants hold."
