#!/usr/bin/env bash
set -euo pipefail
DB_HOST="\${DB_HOST:-localhost}"
DB_PORT="\${DB_PORT:-5432}"
DB_USER="\${DB_USER:-postgres}"
DB_NAME="\${DB_NAME:-digiarz_prod_shape_test}"
export PGPASSWORD="\${PGPASSWORD:-postgres}"
PSQL=(psql -X -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1)
USER_ID='20000000-0000-4000-8000-000000000001'
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
place_sql() {
  cat <<SQL
SELECT set_config('request.jwt.claim.sub','$USER_ID',false);
SELECT public.place_limit_order('BTCUSDT','buy',700,1);
SQL
}
place_sql > "$tmp/place.sql"
set +e
"\${PSQL[@]}" -f "$tmp/place.sql" >"$tmp/place1.out" 2>"$tmp/place1.err" & p1=$!
"\${PSQL[@]}" -f "$tmp/place.sql" >"$tmp/place2.out" 2>"$tmp/place2.err" & p2=$!
wait "$p1"; s1=$?
wait "$p2"; s2=$?
set -e
if ! { [[ $s1 -eq 0 && $s2 -ne 0 ]] || [[ $s2 -eq 0 && $s1 -ne 0 ]]; }; then
 echo "Expected exactly one concurrent placement to succeed; statuses=$s1,$s2"
 cat "$tmp/place1.err" "$tmp/place2.err"; exit 1
fi
"\${PSQL[@]}" -Atc "SELECT count(*) FROM public.orders WHERE user_id='$USER_ID' AND status='pending' AND order_type='limit'" | grep -qx '1'
"\${PSQL[@]}" -Atc "SELECT reserved_amount::numeric(20,3) FROM public.order_reservations WHERE user_id='$USER_ID' AND status='reserved'" | grep -qx '700.700'
ORDER_ID="$("\${PSQL[@]}" -Atc "SELECT id FROM public.orders WHERE user_id='$USER_ID' AND status='pending'")"
"\${PSQL[@]}" -c "UPDATE public.orders SET filled_amount=100,remaining_amount=600,status='partially_filled' WHERE id='$ORDER_ID'; UPDATE public.order_reservations SET consumed_amount=100.1 WHERE order_id='$ORDER_ID';" >/dev/null
cat > "$tmp/cancel.sql" <<SQL
SELECT set_config('request.jwt.claim.sub','$USER_ID',false);
SELECT public.cancel_limit_order('$ORDER_ID'::uuid);
SQL
set +e
"\${PSQL[@]}" -f "$tmp/cancel.sql" >"$tmp/cancel1.out" 2>"$tmp/cancel1.err" & c1=$!
"\${PSQL[@]}" -f "$tmp/cancel.sql" >"$tmp/cancel2.out" 2>"$tmp/cancel2.err" & c2=$!
wait "$c1"; cs1=$?
wait "$c2"; cs2=$?
set -e
if ! { [[ $cs1 -eq 0 && $cs2 -ne 0 ]] || [[ $cs2 -eq 0 && $cs1 -ne 0 ]]; }; then
 echo "Expected exactly one concurrent cancellation to succeed; statuses=$cs1,$cs2"
 cat "$tmp/cancel1.err" "$tmp/cancel2.err"; exit 1
fi
"\${PSQL[@]}" -Atc "SELECT status || ':' || remaining_amount::text FROM public.orders WHERE id='$ORDER_ID'" | grep -qx 'cancelled:600'
"\${PSQL[@]}" -Atc "SELECT status || ':' || consumed_amount::numeric(20,3)::text || ':' || released_amount::numeric(20,3)::text FROM public.order_reservations WHERE order_id='$ORDER_ID'" | grep -qx 'released:100.100:600.600'
"\${PSQL[@]}" -Atc "SELECT count(*) FROM public.order_reservations WHERE user_id='$USER_ID' AND consumed_amount+released_amount>reserved_amount" | grep -qx '0'
echo "Production-shaped actual RPC race assertions passed."
