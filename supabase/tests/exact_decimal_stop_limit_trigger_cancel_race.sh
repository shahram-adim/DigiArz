#!/usr/bin/env bash
set -euo pipefail

DB_NAME="${DB_NAME:-digiarz_stop_limit_trigger_cancel_race_test}"
DB_ARGS=(-h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1)

wait_for() {
  local sql="$1"
  local label="$2"
  for attempt in $(seq 1 100); do
    if [ "$(psql "${DB_ARGS[@]}" -At -c "$sql")" = "1" ]; then
      return 0
    fi
    sleep 0.1
  done
  echo "Timed out waiting for: $label"
  return 1
}

# Race 1: trigger worker owns the pending conditional and parent while its
# child INSERT is paused; cancellation must wait, then cancel the one child.
PGAPPNAME=digiarz_stop_trigger_worker psql "${DB_ARGS[@]}" \
  -c "SELECT public.process_stop_limit_orders();" \
  >/tmp/digiarz-stop-trigger-worker.log 2>&1 &
WORKER_PID=$!

wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END
  FROM pg_stat_activity
  WHERE application_name='digiarz_stop_trigger_worker'
    AND state='active' AND query LIKE '%process_stop_limit_orders%'
    AND wait_event='PgSleep';" "trigger worker paused inside child Limit insertion"

PGAPPNAME=digiarz_stop_trigger_cancel_wait psql "${DB_ARGS[@]}" \
  -c "BEGIN;
      SELECT set_config('request.jwt.claim.sub','81000000-0000-0000-0000-000000000001',true);
      SELECT public.cancel_stop_limit_order('81000000-0000-0000-0000-000000000011');
      COMMIT;" \
  >/tmp/digiarz-stop-trigger-cancel-wait.log 2>&1 &
CANCEL_PID=$!

wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END
  FROM pg_stat_activity
  WHERE application_name='digiarz_stop_trigger_cancel_wait'
    AND state='active' AND wait_event_type='Lock';" "cancellation waiting for trigger worker row locks"

wait "$WORKER_PID"
wait "$CANCEL_PID"

# Race 2: cancellation owns the pending parent/conditional/reservation locks;
# the trigger worker must SKIP LOCKED and must not create a child.
psql "${DB_ARGS[@]}" -c \
  "UPDATE public.profiles SET is_active=true
   WHERE id='82000000-0000-0000-0000-000000000002';"

PGAPPNAME=digiarz_stop_cancel_first psql "${DB_ARGS[@]}" \
  -c "BEGIN;
      SELECT set_config('request.jwt.claim.sub','82000000-0000-0000-0000-000000000002',true);
      SELECT public.cancel_stop_limit_order('82000000-0000-0000-0000-000000000012');
      SELECT pg_sleep(2);
      COMMIT;" \
  >/tmp/digiarz-stop-cancel-first.log 2>&1 &
CANCEL_FIRST_PID=$!

wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END
  FROM pg_stat_activity
  WHERE application_name='digiarz_stop_cancel_first'
    AND state='active' AND query LIKE '%pg_sleep(2)%'
    AND wait_event='PgSleep';" "cancel-first transaction holding parent and conditional locks"

TRIGGERED_DURING_CANCEL=$(PGAPPNAME=digiarz_stop_worker_skipped psql "${DB_ARGS[@]}" -At \
  -c "SELECT COALESCE((public.process_stop_limit_orders()->>'triggered')::int,0);")
if [ "$TRIGGERED_DURING_CANCEL" != "0" ]; then
  wait "$CANCEL_FIRST_PID" || true
  echo "Trigger worker unexpectedly processed a row locked by cancellation: $TRIGGERED_DURING_CANCEL"
  exit 1
fi

wait "$CANCEL_FIRST_PID"

TRIGGERED_AFTER_CANCEL=$(PGAPPNAME=digiarz_stop_worker_after_cancel psql "${DB_ARGS[@]}" -At \
  -c "SELECT COALESCE((public.process_stop_limit_orders()->>'triggered')::int,0);")
if [ "$TRIGGERED_AFTER_CANCEL" != "0" ]; then
  echo "Cancelled Stop-Limit unexpectedly triggered on the next worker cycle: $TRIGGERED_AFTER_CANCEL"
  exit 1
fi

psql "${DB_ARGS[@]}" -f supabase/tests/exact_decimal_stop_limit_trigger_cancel_race_verify.sql
