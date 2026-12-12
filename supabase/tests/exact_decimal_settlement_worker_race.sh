#!/usr/bin/env bash
set -euo pipefail
: "${DB_NAME:=digiarz_exact_decimal_worker_race_test}"
: "${PGHOST:=localhost}"
: "${PGUSER:=postgres}"
: "${PGPASSWORD:=postgres}"
export PGPASSWORD
DB=(-h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -v ON_ERROR_STOP=1)
psql -h "$PGHOST" -U "$PGUSER" -d postgres -v ON_ERROR_STOP=1 -c "CREATE DATABASE $DB_NAME;"
psql "${DB[@]}" -f supabase/tests/exact_decimal_settlement_worker_race_setup.sql

# Session A owns the worker's global transaction-scoped advisory lock.
PGAPPNAME=digiarz_candidate_worker_lock_holder psql "${DB[@]}" >/tmp/digiarz-worker-lock-holder.log 2>&1 <<'SQL' &
BEGIN;
SELECT pg_advisory_xact_lock(739201126);
SELECT pg_sleep(4);
COMMIT;
SQL
HOLDER_PID=$!
READY=0
for attempt in $(seq 1 80); do
  ACTIVE="$(psql "${DB[@]}" -At -c "SELECT count(*) FROM pg_stat_activity WHERE application_name='digiarz_candidate_worker_lock_holder' AND state='active' AND query LIKE '%pg_sleep(4)%';")"
  if [[ "$ACTIVE" == "1" ]]; then READY=1; break; fi
  sleep 0.1
done
if [[ "$READY" != "1" ]]; then
  cat /tmp/digiarz-worker-lock-holder.log
  kill "$HOLDER_PID" 2>/dev/null || true
  echo "FAIL: session A did not acquire and hold the advisory lock."
  exit 1
fi

# Session B must fail fast without touching any order/accounting rows.
BUSY="$(PGAPPNAME=digiarz_candidate_worker_busy psql "${DB[@]}" -At -c "SELECT public.process_limit_orders()->>'processed';")"
if [[ "$BUSY" != "0" ]]; then
  wait "$HOLDER_PID" || true
  echo "FAIL: competing worker should return processed=0, got '$BUSY'."
  exit 1
fi
wait "$HOLDER_PID"

# After the lock is released, one worker invocation may settle exactly one partial fill.
RESULT="$(PGAPPNAME=digiarz_candidate_worker_execute psql "${DB[@]}" -At -c "SELECT public.process_limit_orders()->>'processed';")"
if [[ "$RESULT" != "1" ]]; then
  echo "FAIL: expected exactly one processed fill after lock release, got '$RESULT'."
  exit 1
fi

psql "${DB[@]}" -At -c "DO \$assert\$
DECLARE n_trades bigint; n_tx bigint; n_fills numeric; n_consumed numeric; n_wallet numeric; n_ledger numeric;
BEGIN
 SELECT count(*),COALESCE(sum(amount),0) INTO n_trades,n_fills FROM public.trades
 WHERE order_id='b1000000-0000-0000-0000-000000000001';
 SELECT count(*),COALESCE(sum(amount),0) INTO n_tx,n_ledger FROM public.transactions
 WHERE user_id='a1000000-0000-0000-0000-000000000001';
 SELECT consumed_amount INTO n_consumed FROM public.order_reservations
 WHERE order_id='b1000000-0000-0000-0000-000000000001';
 SELECT 100-balance_usdt INTO n_wallet FROM public.wallets
 WHERE user_id='a1000000-0000-0000-0000-000000000001';
 IF n_trades<>1 OR n_tx<>1 OR n_fills<>0.25 OR n_consumed<>2.5025
    OR n_wallet<>2.5025 OR n_ledger<>n_wallet THEN
   RAISE EXCEPTION 'worker race invariant failure: trades %, tx %, fill %, consumed %, wallet debit %, ledger %',
     n_trades,n_tx,n_fills,n_consumed,n_wallet,n_ledger;
 END IF;
END
\$assert\$;"
echo "PASS: advisory-lock exclusion (busy worker processed=0), post-release single fill, and wallet/ledger/reservation consistency."
