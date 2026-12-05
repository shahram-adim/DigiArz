#!/usr/bin/env bash
set -euo pipefail
: "${PGPASSWORD:?PGPASSWORD must be set}"
DB_NAME="${DB_NAME:-digiarz_market_quote_lock_test}"
OWNER="aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
PAIR="eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1"
KEY="eeeeeeee-eeee-4eee-8eee-eeeeeeeeee21"
export PGPASSWORD

# Make the valid quote expire while the intake is blocked on the owner's wallet.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c \
  "UPDATE public.canonical_market_quotes SET observed_at=clock_timestamp()-interval '58 seconds' WHERE pair_id='$PAIR';"

PGAPPNAME=canonical_quote_wallet_blocker psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -c "BEGIN; SELECT user_id FROM public.canonical_demo_wallets WHERE user_id='$OWNER' FOR UPDATE; SELECT pg_sleep(6); COMMIT;" \
  >/tmp/canonical-quote-lock-blocker.log 2>&1 &
BLOCKER_PID=$!
READY=0
for attempt in $(seq 1 50); do
  ACTIVE=$(psql -h localhost -U postgres -d "$DB_NAME" -At -c \
    "SELECT count(*) FROM pg_stat_activity WHERE application_name='canonical_quote_wallet_blocker' AND state='active' AND query LIKE '%pg_sleep(6)%';")
  if [ "$ACTIVE" = "1" ]; then READY=1; break; fi
  sleep 0.2
done
if [ "$READY" != "1" ]; then
  cat /tmp/canonical-quote-lock-blocker.log
  kill "$BLOCKER_PID" 2>/dev/null || true
  echo "Wallet blocker failed to acquire its row lock."
  exit 1
fi

if psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -c "SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER'; SELECT public.place_canonical_market_order('$PAIR','buy','1.0000','$KEY');" \
  >/tmp/canonical-quote-lock-intake.log 2>&1; then
  wait "$BLOCKER_PID"
  cat /tmp/canonical-quote-lock-intake.log
  echo "Stale quote was unexpectedly accepted after waiting for the wallet lock."
  exit 1
fi
wait "$BLOCKER_PID"
if ! grep -Eiq 'quote missing, stale, future-dated, or invalid' /tmp/canonical-quote-lock-intake.log; then
  cat /tmp/canonical-quote-lock-intake.log
  echo "Market intake failed for an unexpected reason."
  exit 1
fi

psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 <<SQL
DO \$\$
DECLARE
  v_orders integer;
  v_reservations integer;
  v_ledger integer;
  v_outbox integer;
BEGIN
  SELECT count(*) INTO v_orders FROM public.canonical_demo_orders
   WHERE user_id='$OWNER' AND idempotency_key='$KEY';
  SELECT count(*) INTO v_reservations FROM public.canonical_order_reservations r
   JOIN public.canonical_demo_orders o ON o.id=r.order_id
   WHERE o.user_id='$OWNER' AND o.idempotency_key='$KEY';
  SELECT count(*) INTO v_ledger FROM public.canonical_demo_ledger_entries l
   JOIN public.canonical_demo_orders o ON o.id=l.order_id
   WHERE o.user_id='$OWNER' AND o.idempotency_key='$KEY';
  SELECT count(*) INTO v_outbox FROM public.canonical_order_outbox q
   JOIN public.canonical_demo_orders o ON o.id=q.order_id
   WHERE o.user_id='$OWNER' AND o.idempotency_key='$KEY';
  IF v_orders<>0 OR v_reservations<>0 OR v_ledger<>0 OR v_outbox<>0 THEN
    RAISE EXCEPTION 'Stale quote rejection left residue: orders %, reservations %, ledger %, outbox %',
      v_orders,v_reservations,v_ledger,v_outbox;
  END IF;
END
\$\$;
SQL
echo "PASS: quote was revalidated after wallet lock; stale intake left no durable effects."
