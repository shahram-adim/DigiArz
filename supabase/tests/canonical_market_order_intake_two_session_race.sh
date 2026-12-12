#!/usr/bin/env bash
set -euo pipefail
: "$DB_NAME"
: "$PGPASSWORD"
OWNER="ffffffff-ffff-4fff-8fff-fffffffffff2"
PAIR="ffffffff-ffff-4fff-8fff-fffffffffff1"
KEY="ffffffff-ffff-4fff-8fff-fffffffffff3"
AMOUNT="1.2500"
SQL_A="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER'; SELECT x->>'order_id',x->>'replayed' FROM (SELECT public.place_canonical_market_order('$PAIR','buy','$AMOUNT','$KEY') AS x) q; SELECT pg_sleep(2); COMMIT;"
SQL_B="SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER'; SELECT x->>'order_id',x->>'replayed' FROM (SELECT public.place_canonical_market_order('$PAIR','buy','$AMOUNT','$KEY') AS x) q;"
psql -h localhost -U postgres -d "$DB_NAME" -qAt -F '|' -v ON_ERROR_STOP=1 -c "$SQL_A" > /tmp/digiarz-market-race-a.log &
PID_A=$!
sleep 0.2
psql -h localhost -U postgres -d "$DB_NAME" -qAt -F '|' -v ON_ERROR_STOP=1 -c "$SQL_B" > /tmp/digiarz-market-race-b.log
wait "$PID_A"
A_RESULT="$(grep -E '^[0-9a-f-]{36}[|]false$' /tmp/digiarz-market-race-a.log | tail -n 1 || true)"
B_RESULT="$(grep -E '^[0-9a-f-]{36}[|]true$' /tmp/digiarz-market-race-b.log | tail -n 1 || true)"
if [[ -z "$A_RESULT" || -z "$B_RESULT" ]]; then
  cat /tmp/digiarz-market-race-a.log
  cat /tmp/digiarz-market-race-b.log
  echo "Concurrent Market requests did not produce one create and one replay."
  exit 1
fi
A_ID="$(printf '%s' "$A_RESULT" | cut -d '|' -f 1)"
B_ID="$(printf '%s' "$B_RESULT" | cut -d '|' -f 1)"
if [[ "$A_ID" != "$B_ID" ]]; then
  echo "Concurrent Market retries returned different order IDs: $A_ID vs $B_ID"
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
  SELECT count(*) INTO v_reservations FROM public.canonical_order_reservations
   WHERE order_id='$A_ID';
  SELECT count(*) INTO v_ledger FROM public.canonical_demo_ledger_entries
   WHERE order_id='$A_ID' AND entry_type='reserve';
  SELECT count(*) INTO v_outbox FROM public.canonical_order_outbox
   WHERE order_id='$A_ID';
  IF v_orders<>1 OR v_reservations<>1 OR v_ledger<>1 OR v_outbox<>1 THEN
    RAISE EXCEPTION 'Concurrent Market intake duplicated effects: orders %, reservations %, ledger %, outbox %',
      v_orders,v_reservations,v_ledger,v_outbox;
  END IF;
END
\$\$;
SQL
echo "canonical Market two-session idempotency race: PASS ($A_ID)"
