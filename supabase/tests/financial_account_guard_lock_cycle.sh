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
# Worker lock order mirrors the live Limit path's relevant slice:
# order -> reservation -> INSERT trade (whose BEFORE trigger takes profiles FOR SHARE).
PGAPPNAME=digiarz_guard_cycle_worker psql "${DB_ARGS[@]}" > /tmp/digiarz-guard-cycle-worker.log 2>&1 <<'SQL' &
BEGIN;
SET deadlock_timeout='100ms';
SELECT id FROM public.orders WHERE id='22222222-2222-4222-8222-222222222222' FOR UPDATE;
SELECT order_id FROM public.order_reservations WHERE order_id='22222222-2222-4222-8222-222222222222' FOR UPDATE;
SELECT pg_sleep(5);
INSERT INTO public.trades(order_id,user_id)
VALUES ('22222222-2222-4222-8222-222222222222','11111111-1111-4111-8111-111111111111');
COMMIT;
SQL
WORKER_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_guard_cycle_worker' AND state='active' AND query LIKE '%pg_sleep(5)%';" "worker holds order and reservation locks"
# Deactivation lock order mirrors the live function's relevant slice:
# UPDATE profile first, then UPDATE reservation. It waits on the worker's reservation.
PGAPPNAME=digiarz_guard_cycle_deactivation psql "${DB_ARGS[@]}" > /tmp/digiarz-guard-cycle-deactivation.log 2>&1 <<'SQL' &
BEGIN;
SET deadlock_timeout='100ms';
UPDATE public.profiles SET is_active=false WHERE id='11111111-1111-4111-8111-111111111111';
UPDATE public.order_reservations SET status='released' WHERE order_id='22222222-2222-4222-8222-222222222222';
UPDATE public.orders SET status='cancelled' WHERE id='22222222-2222-4222-8222-222222222222';
COMMIT;
SQL
DEACTIVATION_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_guard_cycle_deactivation' AND wait_event_type='Lock' AND query LIKE 'UPDATE public.order_reservations%';" "deactivation holds profile lock and waits on reservation"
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
echo "PASS: exact account-guard trigger lock edge plus synthetic worker/deactivation lock slices produced a PostgreSQL deadlock."
