#!/usr/bin/env bash
set -euo pipefail
: "$DB_NAME"
: "$PGPASSWORD"
PAIR="ffffffff-ffff-4fff-8fff-fffffffffff1"
OWNER_MARKET="ffffffff-ffff-4fff-8fff-fffffffffff2"
OWNER_LIMIT="ffffffff-ffff-4fff-8fff-fffffffffff4"
MARKET_KEY="ffffffff-ffff-4fff-8fff-fffffffffff3"
LIMIT_KEY="ffffffff-ffff-4fff-8fff-fffffffffff5"
REVERSE_LIMIT_KEY="ffffffff-ffff-4fff-8fff-fffffffffff6"
REVERSE_MARKET_KEY="ffffffff-ffff-4fff-8fff-fffffffffff7"

# Race 1: Market gets the shared USDT wallet mutex first; Limit must then fail.
SQL_MARKET_FIRST="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_MARKET'; SELECT public.place_canonical_market_order('$PAIR','buy','0.8','$MARKET_KEY'); SELECT pg_sleep(2); COMMIT;"
SQL_LIMIT_BLOCKED="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_MARKET'; DO \$race\$ BEGIN BEGIN PERFORM public.place_canonical_limit_order('$PAIR','buy','1','6','$LIMIT_KEY'); RAISE EXCEPTION 'Limit unexpectedly passed shared-wallet ceiling'; EXCEPTION WHEN SQLSTATE 'P0001' THEN IF SQLERRM NOT LIKE 'Insufficient available USDT%' THEN RAISE; END IF; RAISE NOTICE 'EXPECTED_BLOCKED: %',SQLERRM; END; END \$race\$; COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_MARKET_FIRST" > /tmp/digiarz-market-limit-market-first.log &
PID=$!
sleep 0.25
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "$SQL_LIMIT_BLOCKED" > /tmp/digiarz-market-limit-limit-blocked.log 2>&1
wait "$PID"
grep -q '"status": "pending"' /tmp/digiarz-market-limit-market-first.log
grep -q 'EXPECTED_BLOCKED: Insufficient available USDT' /tmp/digiarz-market-limit-limit-blocked.log

# Race 2: Limit gets the same wallet mutex first; Market must then fail.
SQL_LIMIT_FIRST="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_LIMIT'; SELECT public.place_canonical_limit_order('$PAIR','buy','1','6','$REVERSE_LIMIT_KEY'); SELECT pg_sleep(2); COMMIT;"
SQL_MARKET_BLOCKED="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_LIMIT'; DO \$race\$ BEGIN BEGIN PERFORM public.place_canonical_market_order('$PAIR','buy','0.8','$REVERSE_MARKET_KEY'); RAISE EXCEPTION 'Market unexpectedly passed shared-wallet ceiling'; EXCEPTION WHEN SQLSTATE 'P0001' THEN IF SQLERRM NOT LIKE 'Insufficient available USDT%' THEN RAISE; END IF; RAISE NOTICE 'EXPECTED_BLOCKED: %',SQLERRM; END; END \$race\$; COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_LIMIT_FIRST" > /tmp/digiarz-market-limit-limit-first.log &
PID=$!
sleep 0.25
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "$SQL_MARKET_BLOCKED" > /tmp/digiarz-market-limit-market-blocked.log 2>&1
wait "$PID"
grep -q '"status": "pending"' /tmp/digiarz-market-limit-limit-first.log
grep -q 'EXPECTED_BLOCKED: Insufficient available USDT' /tmp/digiarz-market-limit-market-blocked.log

# Assert conservation: exactly one order/reservation/ledger reserve/outbox per owner,
# and the sum of active reservations never exceeds the 25 USDT wallet.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 <<SQL
DO \$verify\$
DECLARE
  v_orders integer;
  v_reservations integer;
  v_ledger integer;
  v_outbox integer;
  v_reserved numeric(50,24);
  v_ledger_total numeric(50,24);
  v_type text;
BEGIN
  SELECT count(*),min(order_type) INTO v_orders,v_type
    FROM public.canonical_demo_orders
   WHERE user_id='$OWNER_MARKET';
  IF v_orders<>1 OR v_type<>'market' THEN
    RAISE EXCEPTION 'Market-first race should accept only one Market order; count %, type %',v_orders,v_type;
  END IF;
  SELECT count(*) INTO v_reservations FROM public.canonical_order_reservations
   WHERE user_id='$OWNER_MARKET' AND status='reserved';
  SELECT COALESCE(sum(reserved_amount-consumed_amount-released_amount),0)
    INTO v_reserved FROM public.canonical_order_reservations
   WHERE user_id='$OWNER_MARKET' AND status IN ('reserved','partially_consumed');
  SELECT count(*),COALESCE(sum(amount),0) INTO v_ledger,v_ledger_total
    FROM public.canonical_demo_ledger_entries
   WHERE user_id='$OWNER_MARKET' AND entry_type='reserve';
  SELECT count(*) INTO v_outbox FROM public.canonical_order_outbox WHERE user_id='$OWNER_MARKET';
  IF v_reservations<>1 OR v_ledger<>1 OR v_outbox<>1
     OR v_reserved<>20.2 OR v_ledger_total<>-20.2 OR v_reserved>25 THEN
    RAISE EXCEPTION 'Market-first conservation failed: reservations %, ledger %, outbox %, reserved %, ledger total %',
      v_reservations,v_ledger,v_outbox,v_reserved,v_ledger_total;
  END IF;

  SELECT count(*),min(order_type) INTO v_orders,v_type
    FROM public.canonical_demo_orders
   WHERE user_id='$OWNER_LIMIT';
  IF v_orders<>1 OR v_type<>'limit' THEN
    RAISE EXCEPTION 'Limit-first race should accept only one Limit order; count %, type %',v_orders,v_type;
  END IF;
  SELECT count(*) INTO v_reservations FROM public.canonical_order_reservations
   WHERE user_id='$OWNER_LIMIT' AND status='reserved';
  SELECT COALESCE(sum(reserved_amount-consumed_amount-released_amount),0)
    INTO v_reserved FROM public.canonical_order_reservations
   WHERE user_id='$OWNER_LIMIT' AND status IN ('reserved','partially_consumed');
  SELECT count(*),COALESCE(sum(amount),0) INTO v_ledger,v_ledger_total
    FROM public.canonical_demo_ledger_entries
   WHERE user_id='$OWNER_LIMIT' AND entry_type='reserve';
  SELECT count(*) INTO v_outbox FROM public.canonical_order_outbox WHERE user_id='$OWNER_LIMIT';
  IF v_reservations<>1 OR v_ledger<>1 OR v_outbox<>1
     OR v_reserved<>6 OR v_ledger_total<>-6 OR v_reserved>25 THEN
    RAISE EXCEPTION 'Limit-first conservation failed: reservations %, ledger %, outbox %, reserved %, ledger total %',
      v_reservations,v_ledger,v_outbox,v_reserved,v_ledger_total;
  END IF;
END
\$verify\$;
SQL

echo "canonical Market/Limit shared-wallet two-session race: PASS (both lock orders; no overspend)"
