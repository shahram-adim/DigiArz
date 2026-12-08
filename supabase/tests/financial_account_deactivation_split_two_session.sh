#!/usr/bin/env bash
set -euo pipefail
DB_NAME="${DB_NAME:-digiarz_deactivation_split_test}"
DB_ARGS=(-h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1)
wait_for() {
  local sql="$1" label="$2"
  for attempt in $(seq 1 120); do
    if [ "$(psql "${DB_ARGS[@]}" -At -c "$sql")" = "1" ]; then return 0; fi
    sleep 0.1
  done
  echo "Timed out waiting for: $label"
  return 1
}

# Case 1: worker holds order/reservation/wallet; profile-only deactivation must commit
# without waiting for reservation. Worker then reaches the real FOR SHARE trigger and fails closed.
PGAPPNAME=digiarz_split_worker psql "${DB_ARGS[@]}" > /tmp/digiarz-split-worker.log 2>&1 <<'SQL' &
BEGIN;
SELECT id FROM public.orders WHERE id='22222222-2222-4222-8222-222222222222' FOR UPDATE;
SELECT id FROM public.order_reservations WHERE order_id='22222222-2222-4222-8222-222222222222' FOR UPDATE;
SELECT user_id FROM public.wallets WHERE user_id='11111111-1111-4111-8111-111111111111' FOR UPDATE;
SELECT pg_sleep(4);
INSERT INTO public.trades(order_id,user_id)
VALUES ('22222222-2222-4222-8222-222222222222','11111111-1111-4111-8111-111111111111');
COMMIT;
SQL
WORKER_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_split_worker' AND state='active' AND query LIKE '%pg_sleep(4)%';" "worker holds financial locks"

PGAPPNAME=digiarz_split_deactivate psql "${DB_ARGS[@]}" > /tmp/digiarz-split-deactivate.log 2>&1 <<'SQL' &
BEGIN;
SELECT public.deactivate_profile_only();
COMMIT;
SQL
DEACTIVATE_PID=$!
wait "$DEACTIVATE_PID"
# The worker must fail at the live account guard because deactivation has committed.
WORKER_FAILED=0
wait "$WORKER_PID" || WORKER_FAILED=1
if [ "$WORKER_FAILED" -ne 1 ] || ! grep -Eiq 'Account is inactive' /tmp/digiarz-split-worker.log; then
  cat /tmp/digiarz-split-worker.log
  echo "Expected worker to fail closed after profile-only deactivation."
  exit 1
fi
psql "${DB_ARGS[@]}" -c "SELECT public.cleanup_inactive_account_fixture();" >/dev/null
psql "${DB_ARGS[@]}" -At -c "DO \$check\$ BEGIN
  IF (SELECT is_active FROM public.profiles WHERE id='11111111-1111-4111-8111-111111111111') IS DISTINCT FROM false
     OR (SELECT status FROM public.orders WHERE id='22222222-2222-4222-8222-222222222222') <> 'cancelled'
     OR (SELECT status FROM public.order_reservations WHERE order_id='22222222-2222-4222-8222-222222222222') <> 'released'
     OR (SELECT count(*) FROM public.trades) <> 0 THEN
    RAISE EXCEPTION 'split deactivation fail-closed / cleanup invariant failed';
  END IF;
END; \$check\$;" >/dev/null

# Case 2: a new placement holds FOR SHARE on profiles through commit. Deactivation must wait,
# then mark inactive; the newly committed order is subsequently handled by the second cleanup tx.
psql "${DB_ARGS[@]}" -v ON_ERROR_STOP=1 -c "UPDATE public.profiles SET is_active=true,deactivated_at=NULL WHERE id='11111111-1111-4111-8111-111111111111'; UPDATE public.orders SET status='pending',remaining_amount=amount-filled_amount WHERE id='22222222-2222-4222-8222-222222222222'; UPDATE public.order_reservations SET released_amount=0,status='reserved' WHERE order_id='22222222-2222-4222-8222-222222222222';" >/dev/null

PGAPPNAME=digiarz_split_intake psql "${DB_ARGS[@]}" > /tmp/digiarz-split-intake.log 2>&1 <<'SQL' &
BEGIN;
DO \$intake\$ DECLARE v_active boolean; BEGIN
  SELECT is_active INTO v_active FROM public.profiles
  WHERE id='11111111-1111-4111-8111-111111111111' FOR SHARE;
  IF v_active IS DISTINCT FROM true THEN RAISE EXCEPTION 'inactive'; END IF;
END; \$intake\$;
SELECT pg_sleep(3);
INSERT INTO public.orders(id,user_id,order_type,status,amount,filled_amount,remaining_amount)
VALUES ('44444444-4444-4444-8444-444444444444','11111111-1111-4111-8111-111111111111','limit','pending',5,0,5);
INSERT INTO public.order_reservations(id,order_id,user_id,reserved_amount,consumed_amount,released_amount,status)
VALUES ('55555555-5555-4555-8555-555555555555','44444444-4444-4444-8444-444444444444','11111111-1111-4111-8111-111111111111',50,0,0,'reserved');
COMMIT;
SQL
INTAKE_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_split_intake' AND state='active' AND query LIKE '%pg_sleep(3)%';" "intake holds profile FOR SHARE"

PGAPPNAME=digiarz_split_deactivate_2 psql "${DB_ARGS[@]}" > /tmp/digiarz-split-deactivate-2.log 2>&1 <<'SQL' &
BEGIN;
SELECT public.deactivate_profile_only();
COMMIT;
SQL
DEACTIVATE2_PID=$!
wait_for "SELECT CASE WHEN count(*)=1 THEN 1 ELSE 0 END FROM pg_stat_activity WHERE application_name='digiarz_split_deactivate_2' AND wait_event_type='Lock';" "deactivation waits for intake's shared profile lock"
wait "$INTAKE_PID"
wait "$DEACTIVATE2_PID"
psql "${DB_ARGS[@]}" -c "SELECT public.cleanup_inactive_account_fixture();" >/dev/null
psql "${DB_ARGS[@]}" -At -c "DO \$check\$ BEGIN
  IF (SELECT is_active FROM public.profiles WHERE id='11111111-1111-4111-8111-111111111111') IS DISTINCT FROM false
     OR EXISTS (SELECT 1 FROM public.orders WHERE user_id='11111111-1111-4111-8111-111111111111' AND status IN ('pending','partially_filled'))
     OR EXISTS (SELECT 1 FROM public.order_reservations WHERE user_id='11111111-1111-4111-8111-111111111111' AND status='reserved') THEN
    RAISE EXCEPTION 'intake/deactivation serialization or cleanup invariant failed';
  END IF;
END; \$check\$;" >/dev/null

echo "PASS: split profile deactivation does not wait on worker reservations; worker fails closed; FOR SHARE intake serializes against deactivation; second-phase cleanup is repeatable."
