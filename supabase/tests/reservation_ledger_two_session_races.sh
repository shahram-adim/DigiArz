#!/usr/bin/env bash
set -euo pipefail
DB_NAME="${DB_NAME:-digiarz_reservation_race_test}"
DB_ARGS=(-h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1)
psql "${DB_ARGS[@]}" -f supabase/tests/reservation_ledger_concurrency_setup.sql
psql "${DB_ARGS[@]}" <<'SQL'
INSERT INTO reservation_lab.wallets VALUES
 ('u1','USDT',1000,0),('u1','BTC',2,0),('u2','USDT',1000,0);
SELECT reservation_lab.reserve_order('dup-order','u1','buy','BTC','USDT',100, NULL,0.001);
SQL
# Two sessions submit the same provider fill concurrently. Exactly one applies; the other is idempotent.
(psql "${DB_ARGS[@]}" -Atc "SELECT pg_sleep(0.15); SELECT reservation_lab.apply_fill('dup-order','provider-fill-1',0.01,100);" > /tmp/res-ledger-a.out) & A=$!
(psql "${DB_ARGS[@]}" -Atc "SELECT reservation_lab.apply_fill('dup-order','provider-fill-1',0.01,100);" > /tmp/res-ledger-b.out) & B=$!
wait "$A"; wait "$B"
RESULTS="$(cat /tmp/res-ledger-a.out /tmp/res-ledger-b.out | grep -E '^(applied|duplicate)$' | sort | tr '\n' ' ')"
if [ "$RESULTS" != "applied duplicate " ]; then echo "Unexpected duplicate-fill race results: $RESULTS"; exit 1; fi
psql "${DB_ARGS[@]}" -c "SELECT reservation_lab.close_order('dup-order');"
psql "${DB_ARGS[@]}" <<'SQL'
DO $$
BEGIN
 IF (SELECT count(*) FROM reservation_lab.fills WHERE provider_fill_id='provider-fill-1')<>1 THEN RAISE EXCEPTION 'duplicate fill persisted'; END IF;
 IF (SELECT available FROM reservation_lab.wallets WHERE user_id='u1' AND asset='BTC')<>2.01 THEN RAISE EXCEPTION 'base credit mismatch'; END IF;
 IF (SELECT reserved FROM reservation_lab.wallets WHERE user_id='u1' AND asset='USDT')<>0 THEN RAISE EXCEPTION 'quote reserve leak'; END IF;
END $$;
SELECT reservation_lab.reserve_order('oversub-sell','u1','sell','BTC','USDT',NULL,1,0.001);
SQL
# Two independent fills whose combined size exceeds reserved base: one must be rejected.
(psql "${DB_ARGS[@]}" -c "SELECT reservation_lab.apply_fill('oversub-sell','sell-fill-a',0.7,70);" >/tmp/res-ledger-c.out 2>&1 || echo rejected >/tmp/res-ledger-c.status) & C=$!
(psql "${DB_ARGS[@]}" -c "SELECT reservation_lab.apply_fill('oversub-sell','sell-fill-b',0.7,70);" >/tmp/res-ledger-d.out 2>&1 || echo rejected >/tmp/res-ledger-d.status) & D=$!
wait "$C" || true; wait "$D" || true
psql "${DB_ARGS[@]}" <<'SQL'
DO $$
DECLARE n integer; q numeric;
BEGIN
 SELECT count(*) INTO n FROM reservation_lab.fills WHERE order_id='oversub-sell';
 IF n<>1 THEN RAISE EXCEPTION 'expected exactly one oversubscription fill, got %',n; END IF;
 SELECT reserved INTO q FROM reservation_lab.wallets WHERE user_id='u1' AND asset='BTC';
 IF q<>0.3 THEN RAISE EXCEPTION 'unexpected remaining base reservation %',q; END IF;
END $$;
SELECT reservation_lab.close_order('oversub-sell');
DO $$
BEGIN
 IF (SELECT status FROM reservation_lab.orders WHERE order_id='oversub-sell')<>'cancelled' THEN RAISE EXCEPTION 'partial sell should close cancelled'; END IF;
 IF (SELECT reserved FROM reservation_lab.wallets WHERE user_id='u1' AND asset='BTC')<>0 THEN RAISE EXCEPTION 'base reserve leak after close'; END IF;
END $$;
SQL
# Two concurrent reservations of 700 against 1000: only one may commit.
(psql "${DB_ARGS[@]}" -c "SELECT reservation_lab.reserve_order('reserve-race-a','u2','buy','ETH','USDT',700,NULL,0.001);" >/tmp/res-ledger-e.out 2>&1 || echo rejected >/tmp/res-ledger-e.status) & E=$!
(psql "${DB_ARGS[@]}" -c "SELECT reservation_lab.reserve_order('reserve-race-b','u2','buy','ETH','USDT',700,NULL,0.001);" >/tmp/res-ledger-f.out 2>&1 || echo rejected >/tmp/res-ledger-f.status) & F=$!
wait "$E" || true; wait "$F" || true
psql "${DB_ARGS[@]}" <<'SQL'
DO $$
BEGIN
 IF (SELECT count(*) FROM reservation_lab.orders WHERE order_id IN ('reserve-race-a','reserve-race-b'))<>1 THEN RAISE EXCEPTION 'reservation race did not produce exactly one order'; END IF;
 IF (SELECT reserved FROM reservation_lab.wallets WHERE user_id='u2' AND asset='USDT')<>700.7 THEN RAISE EXCEPTION 'reservation race reserved wrong amount'; END IF;
 IF (SELECT available FROM reservation_lab.wallets WHERE user_id='u2' AND asset='USDT')<>299.3 THEN RAISE EXCEPTION 'reservation race available balance mismatch'; END IF;
END $$;
SQL
# Two simultaneous cancels after a partial sell fill must release the remainder exactly once.
psql "${DB_ARGS[@]}" <<'SQL'
SELECT reservation_lab.reserve_order('cancel-race','u1','sell','BTC','USDT',NULL,0.5,0.001);
SELECT reservation_lab.apply_fill('cancel-race','cancel-fill-1',0.2,20);
SQL
(psql "${DB_ARGS[@]}" -Atc "SELECT reservation_lab.close_order('cancel-race');" >/tmp/res-ledger-g.out) & G=$!
(psql "${DB_ARGS[@]}" -Atc "SELECT reservation_lab.close_order('cancel-race');" >/tmp/res-ledger-h.out) & H=$!
wait "$G"; wait "$H"
psql "${DB_ARGS[@]}" <<'SQL'
DO $$
BEGIN
 IF (SELECT status FROM reservation_lab.orders WHERE order_id='cancel-race')<>'cancelled' THEN RAISE EXCEPTION 'partial order not cancelled'; END IF;
 IF (SELECT reserved FROM reservation_lab.wallets WHERE user_id='u1' AND asset='BTC')<>0 THEN RAISE EXCEPTION 'concurrent cancel left reservation'; END IF;
 IF (SELECT available FROM reservation_lab.wallets WHERE user_id='u1' AND asset='BTC')<>1.11 THEN RAISE EXCEPTION 'concurrent cancel released remainder more than once or wrong balance'; END IF;
END $$;
SQL
echo "Two-session duplicate-fill, oversubscription, concurrent-reserve and concurrent-cancel assertions passed."
