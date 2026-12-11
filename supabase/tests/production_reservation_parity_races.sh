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
trap 'rc=$?; echo "reservation parity failure: line=$LINENO status=$rc command=$BASH_COMMAND"; exit "$rc"' ERR

# Real captured placement RPC -> real captured worker -> real captured cancellation RPC.
# The preceding market-RPC suite intentionally spends the fixture wallet; reset its disposable balance.
"${PSQL[@]}" -c "UPDATE public.wallets SET balance_usdt=1000 WHERE user_id='$USER_ID';" >/dev/null
"${PSQL[@]}" -c "INSERT INTO public.asset_balances(user_id,asset,balance) VALUES('$USER_ID','BTC',0) ON CONFLICT(user_id,asset) DO UPDATE SET balance=0,updated_at=now();" >/dev/null
"${PSQL[@]}" -c "INSERT INTO public.market_prices(symbol,price,source,updated_at) VALUES('BTCUSDT',90,'fixture',now()) ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=now();" >/dev/null
"${PSQL[@]}" -c "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.place_limit_order('BTCUSDT','buy',4,100);" >"$tmp/lifecycle-place.out"
"${PSQL[@]}" -Atc "SELECT reserved_amount::numeric(20,3) FROM public.order_reservations WHERE user_id='$USER_ID' AND status='reserved'" | grep -qx '400.400'
"${PSQL[@]}" -Atc "SELECT public.process_limit_orders()->>'processed'" | grep -qx '1'
ORDER_ID="$("${PSQL[@]}" -Atc "SELECT id FROM public.orders WHERE user_id='$USER_ID' AND status='partially_filled' ORDER BY created_at DESC LIMIT 1")"
"${PSQL[@]}" -Atc "SELECT filled_amount::numeric(20,3)||':'||remaining_amount::numeric(20,3)||':'||status FROM public.orders WHERE id='$ORDER_ID'" | grep -qx '1.000:3.000:partially_filled'
"${PSQL[@]}" -Atc "SELECT consumed_amount::numeric(20,3)||':'||released_amount::numeric(20,3)||':'||status FROM public.order_reservations WHERE order_id='$ORDER_ID'" | grep -qx '90.090:10.010:reserved'
"${PSQL[@]}" -Atc "SELECT balance_usdt::numeric(20,3) FROM public.wallets WHERE user_id='$USER_ID'" | grep -qx '909.910'
ASSET_BALANCE_ACTUAL="$("${PSQL[@]}" -Atc "SELECT COALESCE((SELECT balance::numeric(20,3)::text FROM public.asset_balances WHERE user_id='$USER_ID' AND asset='BTC'),'<missing>')")"
echo "reservation parity BTC asset balance after buy fill: $ASSET_BALANCE_ACTUAL"
"${PSQL[@]}" -Atc "SELECT asset||':'||balance::numeric(20,3)::text FROM public.asset_balances WHERE user_id='$USER_ID' ORDER BY asset"
[[ "$ASSET_BALANCE_ACTUAL" == '1.000' ]]
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.trades WHERE order_id='$ORDER_ID' AND amount=1 AND price=90" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.transactions WHERE user_id='$USER_ID' AND transaction_type='limit_buy' AND amount=90.09" | grep -qx '1'
"${PSQL[@]}" -c "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.cancel_limit_order('$ORDER_ID'::uuid);" >"$tmp/lifecycle-cancel.out"
"${PSQL[@]}" -Atc "SELECT status||':'||remaining_amount::numeric(20,3)::text FROM public.orders WHERE id='$ORDER_ID'" | grep -qx 'cancelled:3.000'
"${PSQL[@]}" -Atc "SELECT consumed_amount::numeric(20,3)||':'||released_amount::numeric(20,3)||':'||status FROM public.order_reservations WHERE order_id='$ORDER_ID'" | grep -qx '90.090:310.310:released'
"${PSQL[@]}" -Atc "SELECT balance_usdt::numeric(20,3) FROM public.wallets WHERE user_id='$USER_ID'" | grep -qx '909.910'

# Stop-Limit parent -> triggered child Limit -> partial fill -> cancellation -> parent sync.
"${PSQL[@]}" -c "UPDATE public.market_prices SET price=95,updated_at=now() WHERE symbol='BTCUSDT';" >/dev/null
"${PSQL[@]}" -c "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.place_stop_limit_order('BTCUSDT','buy',4,90,100);" >"$tmp/stop-place.out"
STOP_PARENT_ID="$("${PSQL[@]}" -Atc "SELECT id FROM public.orders WHERE user_id='$USER_ID' AND order_type='conditional' AND status='pending' ORDER BY created_at DESC LIMIT 1")"
"${PSQL[@]}" -Atc "SELECT reserved_amount::numeric(20,3) FROM public.order_reservations WHERE order_id='$STOP_PARENT_ID'" | grep -qx '400.400'
"${PSQL[@]}" -Atc "SELECT public.process_stop_limit_orders()->>'triggered'" | grep -qx '1'
CHILD_ID="$("${PSQL[@]}" -Atc "SELECT execution_order_id FROM public.conditional_orders WHERE order_id='$STOP_PARENT_ID'")"
test -n "$CHILD_ID"
"${PSQL[@]}" -Atc "SELECT status FROM public.orders WHERE id='$STOP_PARENT_ID'" | grep -qx 'triggered'
"${PSQL[@]}" -Atc "SELECT status FROM public.conditional_orders WHERE order_id='$STOP_PARENT_ID'" | grep -qx 'triggered'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.order_reservations WHERE order_id='$STOP_PARENT_ID' AND status='released' AND released_amount=400.4" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT reserved_amount::numeric(20,3) FROM public.order_reservations WHERE order_id='$CHILD_ID'" | grep -qx '400.400'
"${PSQL[@]}" -Atc "SELECT public.process_limit_orders()->>'processed'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT filled_amount::numeric(20,3)||':'||remaining_amount::numeric(20,3)||':'||status FROM public.orders WHERE id='$CHILD_ID'" | grep -qx '1.000:3.000:partially_filled'
"${PSQL[@]}" -Atc "SELECT public.process_stop_limit_orders()->>'synced'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT filled_amount::numeric(20,3)||':'||remaining_amount::numeric(20,3)||':'||status FROM public.orders WHERE id='$STOP_PARENT_ID'" | grep -qx '1.000:3.000:triggered'
"${PSQL[@]}" -c "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.cancel_limit_order('$CHILD_ID'::uuid);" >"$tmp/stop-cancel-child.out"
"${PSQL[@]}" -Atc "SELECT public.process_stop_limit_orders()->>'synced'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT status||':'||filled_amount::numeric(20,3)||':'||remaining_amount::numeric(20,3) FROM public.orders WHERE id='$STOP_PARENT_ID'" | grep -qx 'cancelled:1.000:3.000'
"${PSQL[@]}" -Atc "SELECT status FROM public.conditional_orders WHERE order_id='$STOP_PARENT_ID'" | grep -qx 'cancelled'
"${PSQL[@]}" -Atc "SELECT status||':'||consumed_amount::numeric(20,3)||':'||released_amount::numeric(20,3) FROM public.order_reservations WHERE order_id='$CHILD_ID'" | grep -qx 'released:95.095:305.305'
"${PSQL[@]}" -Atc "SELECT balance_usdt::numeric(20,3) FROM public.wallets WHERE user_id='$USER_ID'" | grep -qx '814.815'

# Stop-Limit sell-side parent -> triggered child Limit -> partial fill -> cancellation -> parent sync.
"${PSQL[@]}" -c "INSERT INTO public.asset_balances(user_id,asset,balance) VALUES('$USER_ID','BTC',1) ON CONFLICT(user_id,asset) DO UPDATE SET balance=EXCLUDED.balance; UPDATE public.market_prices SET price=95,updated_at=now() WHERE symbol='BTCUSDT';" >/dev/null
"${PSQL[@]}" -c "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.place_stop_limit_order('BTCUSDT','sell',1,100,90);" >"$tmp/stop-sell-place.out"
SELL_PARENT_ID="$("${PSQL[@]}" -Atc "SELECT id FROM public.orders WHERE user_id='$USER_ID' AND order_type='conditional' AND side='sell' AND status='pending' ORDER BY created_at DESC LIMIT 1")"
"${PSQL[@]}" -Atc "SELECT reserved_amount::numeric(20,3) FROM public.order_reservations WHERE order_id='$SELL_PARENT_ID'" | grep -qx '1.000'
"${PSQL[@]}" -Atc "SELECT public.process_stop_limit_orders()->>'triggered'" | grep -qx '1'
SELL_CHILD_ID="$("${PSQL[@]}" -Atc "SELECT execution_order_id FROM public.conditional_orders WHERE order_id='$SELL_PARENT_ID'")"
test -n "$SELL_CHILD_ID"
"${PSQL[@]}" -Atc "SELECT side||':'||status FROM public.orders WHERE id='$SELL_CHILD_ID'" | grep -qx 'sell:pending'
"${PSQL[@]}" -Atc "SELECT public.process_limit_orders()->>'processed'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT filled_amount::numeric(20,3)||':'||remaining_amount::numeric(20,3)||':'||status FROM public.orders WHERE id='$SELL_CHILD_ID'" | grep -qx '0.250:0.750:partially_filled'
"${PSQL[@]}" -Atc "SELECT public.process_stop_limit_orders()->>'synced'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT filled_amount::numeric(20,3)||':'||remaining_amount::numeric(20,3)||':'||status FROM public.orders WHERE id='$SELL_PARENT_ID'" | grep -qx '0.250:0.750:triggered'
"${PSQL[@]}" -c "SELECT set_config('request.jwt.claim.sub','$USER_ID',false); SELECT public.cancel_limit_order('$SELL_CHILD_ID'::uuid);" >"$tmp/stop-sell-cancel-child.out"
"${PSQL[@]}" -Atc "SELECT public.process_stop_limit_orders()->>'synced'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT status||':'||filled_amount::numeric(20,3)||':'||remaining_amount::numeric(20,3) FROM public.orders WHERE id='$SELL_PARENT_ID'" | grep -qx 'cancelled:0.250:0.750'
"${PSQL[@]}" -Atc "SELECT status FROM public.conditional_orders WHERE order_id='$SELL_PARENT_ID'" | grep -qx 'cancelled'
"${PSQL[@]}" -Atc "SELECT status||':'||consumed_amount::numeric(20,3)||':'||released_amount::numeric(20,3) FROM public.order_reservations WHERE order_id='$SELL_CHILD_ID'" | grep -qx 'released:0.250:0.750'
"${PSQL[@]}" -Atc "SELECT balance::numeric(20,3) FROM public.asset_balances WHERE user_id='$USER_ID' AND asset='BTC'" | grep -qx '0.750'

# Restore isolated fixture balance; test concurrent placement and cancellation.
"${PSQL[@]}" -c "UPDATE public.wallets SET balance_usdt=1000 WHERE user_id='$USER_ID';" >/dev/null
echo "reservation parity pre-concurrency active reservations:"
"${PSQL[@]}" -Atc "SELECT r.order_id||'|'||o.side||'|'||o.status||'|'||r.asset||'|'||r.reserved_amount::numeric(20,3)||'|'||r.consumed_amount::numeric(20,3)||'|'||r.released_amount::numeric(20,3) FROM public.order_reservations r JOIN public.orders o ON o.id=r.order_id WHERE r.user_id='$USER_ID' AND r.status='reserved' ORDER BY o.created_at" 
cat > "$tmp/place.sql" <<SQL
SELECT set_config('request.jwt.claim.sub','$USER_ID',false);
SELECT public.place_limit_order('BTCUSDT','buy',700,1);
SQL
# Expected loser exit codes are inspected below; suppress the global ERR trap while waiting.
trap - ERR
set +e
"${PSQL[@]}" -f "$tmp/place.sql" >"$tmp/place1.out" 2>"$tmp/place1.err" & p1=$!
"${PSQL[@]}" -f "$tmp/place.sql" >"$tmp/place2.out" 2>"$tmp/place2.err" & p2=$!
wait "$p1"; s1=$?
wait "$p2"; s2=$?
set -e
trap 'rc=$?; echo "reservation parity failure: line=$LINENO status=$rc command=$BASH_COMMAND"; exit "$rc"' ERR
if ! { [[ $s1 -eq 0 && $s2 -ne 0 ]] || [[ $s2 -eq 0 && $s1 -ne 0 ]]; }; then
 echo "Expected exactly one concurrent placement to succeed; statuses=$s1,$s2"
 cat "$tmp/place1.err" "$tmp/place2.err"; exit 1
fi
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.orders WHERE user_id='$USER_ID' AND status='pending' AND order_type='limit'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT reserved_amount::numeric(20,3) FROM public.order_reservations WHERE user_id='$USER_ID' AND status='reserved'" | grep -qx '700.700'
RACE_ORDER_ID="$("${PSQL[@]}" -Atc "SELECT id FROM public.orders WHERE user_id='$USER_ID' AND status='pending'")"
"${PSQL[@]}" -c "UPDATE public.orders SET filled_amount=100,remaining_amount=600,status='partially_filled' WHERE id='$RACE_ORDER_ID'; UPDATE public.order_reservations SET consumed_amount=100.1 WHERE order_id='$RACE_ORDER_ID';" >/dev/null
cat > "$tmp/cancel.sql" <<SQL
SELECT set_config('request.jwt.claim.sub','$USER_ID',false);
SELECT public.cancel_limit_order('$RACE_ORDER_ID'::uuid);
SQL
# One concurrent cancellation is expected to lose; capture both statuses before asserting.
trap - ERR
set +e
"${PSQL[@]}" -f "$tmp/cancel.sql" >"$tmp/cancel1.out" 2>"$tmp/cancel1.err" & c1=$!
"${PSQL[@]}" -f "$tmp/cancel.sql" >"$tmp/cancel2.out" 2>"$tmp/cancel2.err" & c2=$!
wait "$c1"; cs1=$?
wait "$c2"; cs2=$?
set -e
trap 'rc=$?; echo "reservation parity failure: line=$LINENO status=$rc command=$BASH_COMMAND"; exit "$rc"' ERR
if ! { [[ $cs1 -eq 0 && $cs2 -ne 0 ]] || [[ $cs2 -eq 0 && $cs1 -ne 0 ]]; }; then
 echo "Expected exactly one concurrent cancellation to succeed; statuses=$cs1,$cs2"
 cat "$tmp/cancel1.err" "$tmp/cancel2.err"; exit 1
fi
"${PSQL[@]}" -Atc "SELECT status||':'||remaining_amount::text FROM public.orders WHERE id='$RACE_ORDER_ID'" | grep -qx 'cancelled:600'
"${PSQL[@]}" -Atc "SELECT status||':'||consumed_amount::numeric(20,3)::text||':'||released_amount::numeric(20,3)::text FROM public.order_reservations WHERE order_id='$RACE_ORDER_ID'" | grep -qx 'released:100.100:600.600'
"${PSQL[@]}" -Atc "SELECT count(*) FROM public.order_reservations WHERE user_id='$USER_ID' AND consumed_amount+released_amount>reserved_amount" | grep -qx '0'
echo "Production-shaped end-to-end placement -> worker partial fill -> cancellation, concurrent reservation, and concurrent cancellation assertions passed."
