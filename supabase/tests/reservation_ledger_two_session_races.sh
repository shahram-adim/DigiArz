#!/usr/bin/env bash
set -euo pipefail
DB_NAME="${DB_NAME:-digiarz_reservation_race_test}"
psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -f supabase/tests/reservation_ledger_concurrency_setup.sql
psql -v ON_ERROR_STOP=1 -d "$DB_NAME" <<'SQL'
INSERT INTO reservation_lab.wallets VALUES
 ('u1','USDT',1000,0),('u1','BTC',2,0);
SELECT reservation_lab.reserve_order('dup-order','u1','buy','BTC','USDT',100, NULL,0.001);
SQL
# Two sessions submit the same provider fill concurrently. Exactly one applies; the other is idempotent.
(psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -Atc "SELECT pg_sleep(0.15); SELECT reservation_lab.apply_fill('dup-order','provider-fill-1',0.01,100);" > /tmp/res-ledger-a.out) & A=$!
(psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -Atc "SELECT reservation_lab.apply_fill('dup-order','provider-fill-1',0.01,100);" > /tmp/res-ledger-b.out) & B=$!
wait "$A"; wait "$B"
RESULTS="$(cat /tmp/res-ledger-a.out /tmp/res-ledger-b.out | grep -E '^(applied|duplicate)$' | sort | tr '\n' ' ')"
if [ "$RESULTS" != "applied duplicate " ]; then echo "Unexpected duplicate-fill race results: $RESULTS"; exit 1; fi
psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -c "SELECT reservation_lab.close_order('dup-order');"
psql -v ON_ERROR_STOP=1 -d "$DB_NAME" <<'SQL'
DO $$
BEGIN
 IF (SELECT count(*) FROM reservation_lab.fills WHERE provider_fill_id='provider-fill-1')<>1 THEN RAISE EXCEPTION 'duplicate fill persisted'; END IF;
 IF (SELECT available FROM reservation_lab.wallets WHERE user_id='u1' AND asset='BTC')<>2.01 THEN RAISE EXCEPTION 'base credit mismatch'; END IF;
 IF (SELECT reserved FROM reservation_lab.wallets WHERE user_id='u1' AND asset='USDT')<>0 THEN RAISE EXCEPTION 'quote reserve leak'; END IF;
END $$;
-- Race two independent fills whose combined size exceeds the reserved base. One succeeds, one is rejected.
SELECT reservation_lab.reserve_order('oversub-sell','u1','sell','BTC','USDT',NULL,1,0.001);
SQL
(psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -c "SELECT reservation_lab.apply_fill('oversub-sell','sell-fill-a',0.7,70);" >/tmp/res-ledger-c.out 2>&1 || echo rejected >/tmp/res-ledger-c.status) & C=$!
(psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -c "SELECT reservation_lab.apply_fill('oversub-sell','sell-fill-b',0.7,70);" >/tmp/res-ledger-d.out 2>&1 || echo rejected >/tmp/res-ledger-d.status) & D=$!
wait "$C" || true; wait "$D" || true
APPLIED=$(grep -l 'apply_fill' /tmp/res-ledger-c.out /tmp/res-ledger-d.out | wc -l)
# Assert precisely one fill row exists; failed session must not mutate ledger.
psql -v ON_ERROR_STOP=1 -d "$DB_NAME" <<'SQL'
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
echo "Two-session reservation/fill idempotency and oversubscription race assertions passed."
