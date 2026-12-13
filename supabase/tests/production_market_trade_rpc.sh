#!/usr/bin/env bash
set -euo pipefail
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_USER="${DB_USER:-postgres}"
DB_NAME="${DB_NAME:-digiarz_prod_shape_test}"
export PGPASSWORD="${PGPASSWORD:-postgres}"
PSQL=(psql -X -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1)
USER_ID='20000000-0000-4000-8000-000000000001'
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Assert the installed RPC body is byte-for-byte the live Production snapshot captured 2026-12-07.
"${PSQL[@]}" -Atc "SELECT md5(pg_get_functiondef('public.execute_demo_trade(text,text,numeric,numeric)'::regprocedure))" | grep -qx '4289e358b0c7293fc33f86c2511486d7'

expect_reject() {
  local expected="$1"
  local sql="$2"
  if "${PSQL[@]}" -c "$sql" >"$tmp/reject.out" 2>&1; then
    echo "Expected RPC rejection containing: $expected"
    cat "$tmp/reject.out"
    exit 1
  fi
  if ! grep -Fq "$expected" "$tmp/reject.out"; then
    echo "RPC rejected for an unexpected reason; expected: $expected"
    cat "$tmp/reject.out"
    exit 1
  fi
}

# Unauthenticated execution must fail before any financial write.
expect_reject "Authentication required" "SELECT set_config('request.jwt.claim.sub','',false); SELECT public.execute_demo_trade('BTCUSDT','buy',1,1);"
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.orders" | grep -qx '0'

# Market buy uses the fresh server price, not the caller-supplied p_price.
"${PSQL[@]}" -c "INSERT INTO public.market_prices(symbol,price,source,updated_at) VALUES('BTCUSDT',100,'fixture',now()) ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,updated_at=now(); SELECT set_config('request.jwt.claim.sub','$USER_ID',false);"
BUY_PRICE="$("${PSQL[@]}" -Atc "WITH auth_context AS MATERIALIZED (SELECT set_config('request.jwt.claim.sub','$USER_ID',false)) SELECT public.execute_demo_trade('BTCUSDT','buy',1,1)->>'price' FROM auth_context")"
test "$BUY_PRICE" = "100"
"${PSQL[@]}" -Atc "SELECT balance_usdt::numeric(20,2) FROM public.wallets WHERE user_id='$USER_ID'" | grep -qx '899.90'
"${PSQL[@]}" -Atc "SELECT balance::numeric(20,8) FROM public.asset_balances WHERE user_id='$USER_ID' AND asset='BTC'" | grep -qx '1.00000000'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.orders WHERE user_id='$USER_ID' AND order_type='market' AND side='buy' AND status='filled' AND amount=1 AND price=100" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.trades WHERE user_id='$USER_ID' AND side='buy' AND amount=1 AND price=100" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.transactions WHERE user_id='$USER_ID' AND transaction_type='buy' AND amount=100.1" | grep -qx '1'

# Active USDT reservations reduce the amount available to a market buy.
"${PSQL[@]}" -c "INSERT INTO public.orders(user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount) VALUES('$USER_ID','BTCUSDT','buy','limit',9,100,'pending',0,9); INSERT INTO public.order_reservations(order_id,user_id,asset,reserved_amount) SELECT id,'$USER_ID','USDT',850 FROM public.orders WHERE user_id='$USER_ID' AND order_type='limit' AND side='buy';"
expect_reject "Insufficient available USDT balance" "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.execute_demo_trade('BTCUSDT','buy',1,100);"
"${PSQL[@]}" -c "DELETE FROM public.orders WHERE user_id='$USER_ID' AND order_type='limit' AND side='buy';"

# Market sell respects active base-asset reservations, then settles the unreserved quantity.
"${PSQL[@]}" -c "UPDATE public.asset_balances SET balance=1 WHERE user_id='$USER_ID' AND asset='BTC'; INSERT INTO public.orders(user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount) VALUES('$USER_ID','BTCUSDT','sell', 'limit',0.5,100,'pending',0,0.5); INSERT INTO public.order_reservations(order_id,user_id,asset,reserved_amount) SELECT id,'$USER_ID','BTC',0.5 FROM public.orders WHERE user_id='$USER_ID' AND order_type='limit' AND side='sell';"
expect_reject "Insufficient available asset balance" "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.execute_demo_trade('BTCUSDT','sell',0.6,100);"
"${PSQL[@]}" -c "DELETE FROM public.orders WHERE user_id='$USER_ID' AND order_type='limit' AND side='sell';"
SELL_PRICE="$("${PSQL[@]}" -Atc "WITH auth_context AS MATERIALIZED (SELECT set_config('request.jwt.claim.sub','$USER_ID',false)) SELECT public.execute_demo_trade('BTCUSDT','sell',0.5,999)->>'price' FROM auth_context")"
test "$SELL_PRICE" = "100"
"${PSQL[@]}" -Atc "SELECT balance_usdt::numeric(20,2) FROM public.wallets WHERE user_id='$USER_ID'" | grep -qx '949.85'
"${PSQL[@]}" -Atc "SELECT balance::numeric(20,8) FROM public.asset_balances WHERE user_id='$USER_ID' AND asset='BTC'" | grep -qx '0.50000000'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.orders WHERE user_id='$USER_ID' AND order_type='market' AND side='sell' AND status='filled' AND amount=0.5 AND price=100" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.trades WHERE user_id='$USER_ID' AND side='sell' AND amount=0.5 AND price=100" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.transactions WHERE user_id='$USER_ID' AND transaction_type='sell' AND amount=49.95" | grep -qx '1'

# Inactive account, disabled pair and stale/missing market price fail closed.
"${PSQL[@]}" -c "UPDATE public.profiles SET is_active=false WHERE id='$USER_ID';"
expect_reject "Account is inactive" "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.execute_demo_trade('BTCUSDT','buy',0.1,100);"
"${PSQL[@]}" -c "UPDATE public.profiles SET is_active=true WHERE id='$USER_ID'; UPDATE public.demo_trading_pairs SET is_enabled=false WHERE pair_symbol='BTCUSDT';"
expect_reject "Trading pair is not enabled" "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.execute_demo_trade('BTCUSDT','buy',0.1,100);"
"${PSQL[@]}" -c "UPDATE public.demo_trading_pairs SET is_enabled=true WHERE pair_symbol='BTCUSDT'; UPDATE public.market_prices SET updated_at=now()-interval '2 minutes' WHERE symbol='BTCUSDT';"
expect_reject "Market price unavailable or outdated" "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.execute_demo_trade('BTCUSDT','buy',0.1,100);"

# Two independent sessions contend for one wallet: only one 600-USDT buy may commit.
"${PSQL[@]}" -c "UPDATE public.market_prices SET updated_at=now(),price=100 WHERE symbol='BTCUSDT'; UPDATE public.wallets SET balance_usdt=1000 WHERE user_id='$USER_ID'; DELETE FROM public.order_reservations WHERE user_id='$USER_ID'; DELETE FROM public.orders WHERE user_id='$USER_ID'; DELETE FROM public.trades WHERE user_id='$USER_ID'; DELETE FROM public.transactions WHERE user_id='$USER_ID'; DELETE FROM public.asset_balances WHERE user_id='$USER_ID';"
cat > "$tmp/market-buy.sql" <<SQL
SELECT set_config('request.jwt.claim.sub','$USER_ID',false);
SELECT public.execute_demo_trade('BTCUSDT','buy',6,100);
SQL
set +e
"${PSQL[@]}" -f "$tmp/market-buy.sql" >"$tmp/buy1.out" 2>&1 & p1=$!
"${PSQL[@]}" -f "$tmp/market-buy.sql" >"$tmp/buy2.out" 2>&1 & p2=$!
wait "$p1"; s1=$?
wait "$p2"; s2=$?
set -e
if ! { [[ $s1 -eq 0 && $s2 -ne 0 ]] || [[ $s2 -eq 0 && $s1 -ne 0 ]]; }; then
  echo "Expected exactly one concurrent market buy to commit; statuses=$s1,$s2"
  cat "$tmp/buy1.out" "$tmp/buy2.out"
  exit 1
fi
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.orders WHERE user_id='$USER_ID' AND order_type='market' AND side='buy' AND status='filled'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT balance_usdt::numeric(20,2) FROM public.wallets WHERE user_id='$USER_ID'" | grep -qx '399.40'
"${PSQL[@]}" -Atc "SELECT balance::numeric(20,8) FROM public.asset_balances WHERE user_id='$USER_ID' AND asset='BTC'" | grep -qx '6.00000000'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.trades WHERE user_id='$USER_ID'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.transactions WHERE user_id='$USER_ID'" | grep -qx '1'

echo "Captured Production execute_demo_trade snapshot passed: auth, server price, buy/sell settlement, reservation accounting, inactive/disabled/stale guards, and two-session wallet race."
