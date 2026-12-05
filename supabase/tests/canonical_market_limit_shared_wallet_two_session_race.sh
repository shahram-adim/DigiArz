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


# Race 3: cancellation wins the shared wallet mutex; the waiting Market order
# may reserve only after the Limit release has committed.
OWNER_CANCEL_FIRST="ffffffff-ffff-4fff-8fff-fffffffffff8"
OWNER_MARKET_FIRST="ffffffff-ffff-4fff-8fff-fffffffffff9"
CANCEL_FIRST_KEY="ffffffff-ffff-4fff-8fff-ffffffffffa1"
MARKET_FIRST_KEY="ffffffff-ffff-4fff-8fff-ffffffffffa2"
LIMIT_CANCEL_FIRST_KEY="ffffffff-ffff-4fff-8fff-ffffffffffa3"
LIMIT_MARKET_FIRST_KEY="ffffffff-ffff-4fff-8fff-ffffffffffa4"
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 <<SQL
INSERT INTO public.canonical_demo_wallets(user_id,balance)
VALUES ('$OWNER_CANCEL_FIRST',25),('$OWNER_MARKET_FIRST',25);
SQL

ORDER_CANCEL_FIRST=$(psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c \
  "BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_CANCEL_FIRST'; SELECT public.place_canonical_limit_order('$PAIR','buy','1','6','$LIMIT_CANCEL_FIRST_KEY')->>'order_id'; COMMIT;")
SQL_CANCEL_FIRST="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_CANCEL_FIRST'; SELECT public.cancel_canonical_limit_order('$ORDER_CANCEL_FIRST'); SELECT pg_sleep(2); COMMIT;"
SQL_MARKET_AFTER_CANCEL="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_CANCEL_FIRST'; SELECT public.place_canonical_market_order('$PAIR','buy','0.8','$CANCEL_FIRST_KEY'); COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_CANCEL_FIRST" > /tmp/digiarz-cancel-first.log &
PID=$!
sleep 0.25
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_MARKET_AFTER_CANCEL" > /tmp/digiarz-market-after-cancel.log
wait "$PID"
grep -q '"cancelled": true' /tmp/digiarz-cancel-first.log
grep -q '"status": "pending"' /tmp/digiarz-market-after-cancel.log

# Race 4: Market wins the mutex while the Limit reservation is still active.
# It must fail closed; the subsequent cancellation releases exactly 6 USDT.
ORDER_MARKET_FIRST=$(psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c \
  "BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_MARKET_FIRST'; SELECT public.place_canonical_limit_order('$PAIR','buy','1','6','$LIMIT_MARKET_FIRST_KEY')->>'order_id'; COMMIT;")
SQL_MARKET_FIRST_BLOCKED="BEGIN; SELECT 1 FROM public.canonical_demo_wallets WHERE user_id='$OWNER_MARKET_FIRST' FOR UPDATE; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_MARKET_FIRST'; DO \\$race\\$ BEGIN BEGIN PERFORM public.place_canonical_market_order('$PAIR','buy','0.8','$MARKET_FIRST_KEY'); RAISE EXCEPTION 'Market unexpectedly spent funds reserved by Limit'; EXCEPTION WHEN SQLSTATE 'P0001' THEN IF SQLERRM NOT LIKE 'Insufficient available USDT%' THEN RAISE; END IF; RAISE NOTICE 'EXPECTED_BLOCKED: %',SQLERRM; END; END \\$race\\$; SELECT pg_sleep(2); COMMIT;"
SQL_CANCEL_AFTER_MARKET="BEGIN; SET ROLE authenticated; SET request.jwt.claim.sub='$OWNER_MARKET_FIRST'; SELECT public.cancel_canonical_limit_order('$ORDER_MARKET_FIRST'); COMMIT;"
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "$SQL_MARKET_FIRST_BLOCKED" > /tmp/digiarz-market-first-blocked.log 2>&1 &
PID=$!
sleep 0.25
psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "$SQL_CANCEL_AFTER_MARKET" > /tmp/digiarz-cancel-after-market.log
wait "$PID"
grep -q 'EXPECTED_BLOCKED: Insufficient available USDT' /tmp/digiarz-market-first-blocked.log
grep -q '"cancelled": true' /tmp/digiarz-cancel-after-market.log

# Verify exact cancellation conservation and that the Market-after-cancel order
# is the only accepted Market request for these two owners.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 <<SQL
DO \\$cancel_race_verify\\$
DECLARE
  v_status text;
  v_released numeric(50,24);
  v_release_entries integer;
  v_market_orders integer;
  v_active_reserved numeric(50,24);
BEGIN
  SELECT status INTO v_status FROM public.canonical_demo_orders
   WHERE id='$ORDER_CANCEL_FIRST' AND user_id='$OWNER_CANCEL_FIRST';
  SELECT released_amount INTO v_released FROM public.canonical_order_reservations
   WHERE order_id='$ORDER_CANCEL_FIRST' AND user_id='$OWNER_CANCEL_FIRST';
  SELECT count(*) INTO v_release_entries FROM public.canonical_demo_ledger_entries
   WHERE order_id='$ORDER_CANCEL_FIRST' AND user_id='$OWNER_CANCEL_FIRST'
     AND entry_type='release' AND amount=6;
  SELECT count(*) INTO v_market_orders FROM public.canonical_demo_orders
   WHERE user_id='$OWNER_CANCEL_FIRST' AND order_type='market';
  IF v_status<>'cancelled' OR v_released<>6 OR v_release_entries<>1 OR v_market_orders<>1 THEN
    RAISE EXCEPTION 'Cancel-first conservation failed: status %, released %, ledger %, market %',
      v_status,v_released,v_release_entries,v_market_orders;
  END IF;

  SELECT status INTO v_status FROM public.canonical_demo_orders
   WHERE id='$ORDER_MARKET_FIRST' AND user_id='$OWNER_MARKET_FIRST';
  SELECT released_amount INTO v_released FROM public.canonical_order_reservations
   WHERE order_id='$ORDER_MARKET_FIRST' AND user_id='$OWNER_MARKET_FIRST';
  SELECT count(*) INTO v_release_entries FROM public.canonical_demo_ledger_entries
   WHERE order_id='$ORDER_MARKET_FIRST' AND user_id='$OWNER_MARKET_FIRST'
     AND entry_type='release' AND amount=6;
  SELECT count(*) INTO v_market_orders FROM public.canonical_demo_orders
   WHERE user_id='$OWNER_MARKET_FIRST' AND order_type='market';
  SELECT COALESCE(sum(reserved_amount-consumed_amount-released_amount),0)
    INTO v_active_reserved FROM public.canonical_order_reservations
   WHERE user_id='$OWNER_MARKET_FIRST' AND status IN ('reserved','partially_consumed');
  IF v_status<>'cancelled' OR v_released<>6 OR v_release_entries<>1
     OR v_market_orders<>0 OR v_active_reserved<>0 THEN
    RAISE EXCEPTION 'Market-first conservation failed: status %, released %, ledger %, market %, active %',
      v_status,v_released,v_release_entries,v_market_orders,v_active_reserved;
  END IF;
END
\\$cancel_race_verify\\$;
SQL

echo "canonical Limit cancellation vs Market intake: PASS (both mutex orders; exact release conservation)"
