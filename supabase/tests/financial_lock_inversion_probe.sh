#!/usr/bin/env bash
set -euo pipefail
DB_NAME="${DB_NAME:-digiarz_lock_inversion_test}"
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
# Session A reproduces worker ordering: parent order first, then reservation.
PGAPPNAME=digiarz_lock_probe_worker psql "${DB_ARGS[@]}" > /tmp/digiarz-lock-probe-worker.log 2>&1 <<'SQL' &
BEGIN;
SET deadlock_timeout='100ms';
SELECT id FROM public.digiarz_lock_probe_orders WHERE id=1 FOR UPDATE;
SELECT pg_sleep(3);
SELECT order_id FROM public.digiarz_lock_probe_reservations WHERE order_id=1 FOR UPDATE;
COMMIT;
SQL
A_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_lock_probe_worker' AND state='active' AND query LIKE '%pg_sleep(3)%';" "worker holds parent-order lock"
# Session B reproduces deactivation ordering: reservation first, then parent order.
PGAPPNAME=digiarz_lock_probe_deactivation psql "${DB_ARGS[@]}" > /tmp/digiarz-lock-probe-deactivation.log 2>&1 <<'SQL' &
BEGIN;
SET deadlock_timeout='100ms';
SELECT order_id FROM public.digiarz_lock_probe_reservations WHERE order_id=1 FOR UPDATE;
SELECT pg_sleep(1);
SELECT id FROM public.digiarz_lock_probe_orders WHERE id=1 FOR UPDATE;
COMMIT;
SQL
B_PID=$!
A_FAILED=0
B_FAILED=0
wait "$A_PID" || A_FAILED=1
wait "$B_PID" || B_FAILED=1
cat /tmp/digiarz-lock-probe-worker.log
cat /tmp/digiarz-lock-probe-deactivation.log
if [ "$A_FAILED" = "0" ] && [ "$B_FAILED" = "0" ]; then
  echo "Expected PostgreSQL to detect the deliberately constructed lock cycle, but both sessions committed."
  exit 1
fi
if ! grep -Eiq 'deadlock detected' /tmp/digiarz-lock-probe-worker.log /tmp/digiarz-lock-probe-deactivation.log; then
  echo "A session failed, but PostgreSQL did not report the expected deadlock."
  exit 1
fi
echo "PASS: PostgreSQL detected the synthetic parent-order/reservation lock inversion."
