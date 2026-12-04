#!/usr/bin/env bash
set -euo pipefail
: "${DB_NAME:?DB_NAME is required}"
USER_ID="00000000-0000-0000-0000-000000000001"
PAIR_ID=$(psql -X -h localhost -U postgres -d "$DB_NAME" -At -v ON_ERROR_STOP=1 \
  -c "SELECT pair_id FROM public.canonical_demo_pairs WHERE base_coingecko_id='aero' AND is_enabled IS TRUE")
if [ -z "$PAIR_ID" ]; then echo "Missing enabled AERO pair fixture"; exit 1; fi

psql -X -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -c "UPDATE public.wallets SET balance_usdt=100 WHERE user_id='$USER_ID';"

TMP_DIR=$(mktemp -d)
cleanup(){ rm -rf "$TMP_DIR"; }
trap cleanup EXIT

# Hold the common wallet row so both entry RPCs queue behind the same lock.
PGAPPNAME=escrow_wallet_blocker psql -X -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -c "BEGIN; SELECT 1 FROM public.wallets WHERE user_id='$USER_ID' FOR UPDATE; SELECT pg_sleep(10); COMMIT;" \
  >"$TMP_DIR/blocker.log" 2>&1 &
BLOCKER_PID=$!

READY=0
for attempt in $(seq 1 80); do
  ACTIVE=$(psql -X -h localhost -U postgres -d "$DB_NAME" -At \
    -c "SELECT count(*) FROM pg_stat_activity WHERE application_name='escrow_wallet_blocker' AND state='active' AND query LIKE '%pg_sleep(10)%';")
  if [ "$ACTIVE" = "1" ]; then READY=1; break; fi
  sleep 0.1
done
if [ "$READY" != "1" ]; then cat "$TMP_DIR/blocker.log"; kill "$BLOCKER_PID" || true; echo "Wallet blocker did not acquire its lock"; exit 1; fi

PGAPPNAME=escrow_legacy_entry psql -X -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -c "BEGIN; SELECT set_config('request.jwt.claim.sub','$USER_ID',true); SELECT public.place_limit_order('AEROUSDT','buy',1,60); COMMIT;" \
  >"$TMP_DIR/legacy.log" 2>&1 &
LEGACY_PID=$!

PGAPPNAME=escrow_canonical_entry psql -X -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -c "BEGIN; SELECT set_config('request.jwt.claim.sub','$USER_ID',true); SELECT public.place_canonical_limit_order('$PAIR_ID','buy',1,60); COMMIT;" \
  >"$TMP_DIR/canonical.log" 2>&1 &
CANONICAL_PID=$!

WAITING=0
for attempt in $(seq 1 80); do
  WAITING=$(psql -X -h localhost -U postgres -d "$DB_NAME" -At \
    -c "SELECT count(*) FROM pg_stat_activity WHERE application_name IN ('escrow_legacy_entry','escrow_canonical_entry') AND wait_event_type='Lock';")
  if [ "$WAITING" = "2" ]; then break; fi
  sleep 0.1
done
if [ "$WAITING" != "2" ]; then
  cat "$TMP_DIR/legacy.log" "$TMP_DIR/canonical.log"
  kill "$BLOCKER_PID" "$LEGACY_PID" "$CANONICAL_PID" 2>/dev/null || true
  echo "Both entry RPCs did not queue behind the shared wallet lock"
  exit 1
fi

wait "$BLOCKER_PID"
LEGACY_STATUS=0; wait "$LEGACY_PID" || LEGACY_STATUS=$?
CANONICAL_STATUS=0; wait "$CANONICAL_PID" || CANONICAL_STATUS=$?

if { [ "$LEGACY_STATUS" -eq 0 ] && [ "$CANONICAL_STATUS" -eq 0 ]; } || \
   { [ "$LEGACY_STATUS" -ne 0 ] && [ "$CANONICAL_STATUS" -ne 0 ]; }; then
  cat "$TMP_DIR/legacy.log" "$TMP_DIR/canonical.log"
  echo "Expected exactly one successful reservation across the two engines"
  exit 1
fi

if ! grep -q "Insufficient available USDT balance" "$TMP_DIR/legacy.log" "$TMP_DIR/canonical.log"; then
  cat "$TMP_DIR/legacy.log" "$TMP_DIR/canonical.log"
  echo "Losing entry RPC failed for an unexpected reason"
  exit 1
fi

psql -X -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 <<SQL
DO \$\$
DECLARE v_total numeric; v_wallet numeric; v_count integer;
BEGIN
  v_total := private.demo_usdt_outstanding_reservations('$USER_ID');
  SELECT balance_usdt INTO v_wallet FROM public.wallets WHERE user_id='$USER_ID';
  SELECT
    (SELECT count(*) FROM public.order_reservations WHERE user_id='$USER_ID' AND status='reserved')
    +
    (SELECT count(*) FROM public.canonical_order_reservations WHERE user_id='$USER_ID' AND status='reserved')
  INTO v_count;
  IF v_total <> 60.06 OR v_count <> 1 OR v_wallet <> 100 THEN
    RAISE EXCEPTION 'Cross-engine reservation race invariant failed: total %, rows %, wallet %',v_total,v_count,v_wallet;
  END IF;
END
\$\$;
SQL

echo "Shared USDT escrow race passed: exactly one of legacy/canonical placement reserved 60.06 USDT."
