#!/usr/bin/env bash
set -euxo pipefail
export PGPASSWORD="${PGPASSWORD:-postgres}"
DB_NAME="${DB_NAME:-venue_stage_c_test}"
PSQL=(psql -X -h "${DB_HOST:-localhost}" -p "${DB_PORT:-5432}" -U "${DB_USER:-postgres}" -d "$DB_NAME" -v ON_ERROR_STOP=1)
HASH=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
"${PSQL[@]}" -f supabase/tests/venue_ledger_stage_c_fixture.sql
"${PSQL[@]}" <<'SQL'
INSERT INTO venue_fixture.wallets VALUES ('buyer','USDT',1000),('seller','BTC',2),('seller','USDT',0);
SELECT venue_fixture.bind_intent('buyer:buy-1','idem-buy-1','btc-usdt','btc','usdt','buy',2,'Gate.io','BTC_USDT',clock_timestamp()-interval '2 seconds',clock_timestamp(),interval '60 seconds','aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa','fixture-policy-v1',0.001,0.01,'USDT',300);
SQL
"${PSQL[@]}" -Atc "SELECT venue_fixture.apply_fill('buyer:buy-1',1,'buy-fill-1',1,100,100,0.1,'$HASH')" | grep -qx applied
"${PSQL[@]}" -Atc "SELECT venue_fixture.apply_fill('buyer:buy-1',2,'buy-fill-2',1,110,110,0.11,'$HASH')" | grep -qx applied
"${PSQL[@]}" -Atc "SELECT filled_base||':'||remaining_base||':'||status FROM venue_fixture.intents WHERE order_id='buyer:buy-1'" | grep -qx '2.000000000000000000:0.000000000000000000:filled'
"${PSQL[@]}" -Atc "SELECT reserved||':'||consumed||':'||released||':'||remaining FROM venue_fixture.reservations WHERE order_id='buyer:buy-1'" | grep -qx '300.000000000000000000:210.210000000000000000:0.000000000000000000:89.790000000000000000'
"${PSQL[@]}" -Atc "SELECT venue_fixture.apply_fill('buyer:buy-1',3,'buy-fill-2',0.1,10,100,0,'$HASH')" | grep -qx duplicate
if "${PSQL[@]}" -c "SELECT venue_fixture.apply_fill('buyer:buy-1',2,'buy-fill-new',0.1,10,100,0,'$HASH')" >/dev/null 2>&1; then echo "duplicate fill index unexpectedly accepted"; exit 1; fi
# Bound identity and evidence/fill records must not be rewritable.
if "${PSQL[@]}" -c "UPDATE venue_fixture.intents SET canonical_pair_id='other-pair' WHERE order_id='buyer:buy-1'" >/dev/null 2>&1; then echo "intent identity mutation unexpectedly accepted"; exit 1; fi
if "${PSQL[@]}" -c "DELETE FROM venue_fixture.intents WHERE order_id='buyer:buy-1'" >/dev/null 2>&1; then echo "intent deletion unexpectedly accepted"; exit 1; fi
if "${PSQL[@]}" -c "UPDATE venue_fixture.evidence SET venue_symbol='OTHER_USDT' WHERE order_id='buyer:buy-1'" >/dev/null 2>&1; then echo "evidence mutation unexpectedly accepted"; exit 1; fi
if "${PSQL[@]}" -c "DELETE FROM venue_fixture.evidence WHERE order_id='buyer:buy-1'" >/dev/null 2>&1; then echo "evidence deletion unexpectedly accepted"; exit 1; fi
if "${PSQL[@]}" -c "UPDATE venue_fixture.fills SET exact_price=999 WHERE provider_fill_id='buy-fill-1'" >/dev/null 2>&1; then echo "fill mutation unexpectedly accepted"; exit 1; fi
if "${PSQL[@]}" -c "DELETE FROM venue_fixture.fills WHERE provider_fill_id='buy-fill-1'" >/dev/null 2>&1; then echo "fill deletion unexpectedly accepted"; exit 1; fi

BEFORE=$("${PSQL[@]}" -Atc "SELECT count(*)||':'||(SELECT consumed FROM venue_fixture.reservations WHERE order_id='buyer:buy-1') FROM venue_fixture.fills WHERE order_id='buyer:buy-1'")
if "${PSQL[@]}" -c "SELECT venue_fixture.apply_fill('buyer:buy-1',3,'bad-hash-fill',0.1,10,100,0,'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb')" >/dev/null 2>&1; then echo "hash mismatch unexpectedly accepted"; exit 1; fi
AFTER=$("${PSQL[@]}" -Atc "SELECT count(*)||':'||(SELECT consumed FROM venue_fixture.reservations WHERE order_id='buyer:buy-1') FROM venue_fixture.fills WHERE order_id='buyer:buy-1'")
[[ "$BEFORE" == "$AFTER" ]]
if "${PSQL[@]}" -c "SELECT venue_fixture.bind_intent('buyer:stale','idem-stale','btc-usdt','btc','usdt','buy',1,'Gate.io','BTC_USDT',clock_timestamp()-interval '5 minutes',clock_timestamp(),interval '60 seconds','$HASH','fixture-policy-v1',0.001,0.01,'USDT',10)" >/dev/null 2>&1; then echo "stale snapshot accepted"; exit 1; fi
if "${PSQL[@]}" -c "SELECT venue_fixture.bind_intent('buyer:future','idem-future','btc-usdt','btc','usdt','buy',1,'Gate.io','BTC_USDT',clock_timestamp()+interval '5 minutes',clock_timestamp(),interval '60 seconds','$HASH','fixture-policy-v1',0.001,0.01,'USDT',10)" >/dev/null 2>&1; then echo "future snapshot accepted"; exit 1; fi
"${PSQL[@]}" -c "SELECT venue_fixture.close_intent('buyer:buy-1')" >/dev/null
"${PSQL[@]}" -Atc "SELECT consumed||':'||released||':'||remaining FROM venue_fixture.reservations WHERE order_id='buyer:buy-1'" | grep -qx '210.210000000000000000:89.790000000000000000:0.000000000000000000'
"${PSQL[@]}" -Atc "SELECT available FROM venue_fixture.wallets WHERE owner_id='buyer' AND asset_id='USDT'" | grep -qx '789.790000000000000000'
"${PSQL[@]}" <<'SQL'
SELECT venue_fixture.bind_intent('seller:sell-1','idem-sell-1','btc-usdt','btc','usdt','sell',1,'KuCoin','BTC-USDT',clock_timestamp()-interval '2 seconds',clock_timestamp(),interval '60 seconds','aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa','fixture-policy-v1',0.001,0.01,'BTC',1);
SQL
"${PSQL[@]}" -Atc "SELECT venue_fixture.apply_fill('seller:sell-1',1,'sell-fill-1',0.4,40,100,0.04,'$HASH')" | grep -qx applied
"${PSQL[@]}" -c "SELECT venue_fixture.close_intent('seller:sell-1')" >/dev/null
"${PSQL[@]}" -Atc "SELECT consumed||':'||released||':'||remaining FROM venue_fixture.reservations WHERE order_id='seller:sell-1'" | grep -qx '0.400000000000000000:0.600000000000000000:0.000000000000000000'
"${PSQL[@]}" -Atc "SELECT available FROM venue_fixture.wallets WHERE owner_id='seller' AND asset_id='BTC'" | grep -qx '1.600000000000000000'
"${PSQL[@]}" -Atc "SELECT available FROM venue_fixture.wallets WHERE owner_id='seller' AND asset_id='USDT'" | grep -qx '39.960000000000000000'
bind_race() { "${PSQL[@]}" -c "SELECT venue_fixture.bind_intent('buyer:race','idem-race','btc-usdt','btc','usdt','buy',1,'Gate.io','BTC_USDT',clock_timestamp()-interval '1 second',clock_timestamp(),interval '60 seconds','$HASH','fixture-policy-v1',0.001,0.01,'USDT',10)" >/dev/null 2>&1; }
bind_race & A=$!
bind_race & B=$!
wait "$A" || true
wait "$B" || true
"${PSQL[@]}" -Atc "SELECT count(*) FROM venue_fixture.intents WHERE idempotency_key='idem-race'" | grep -qx '1'
"${PSQL[@]}" -Atc "SELECT count(*) FROM venue_fixture.evidence e JOIN venue_fixture.intents i USING(order_id) WHERE i.idempotency_key='idem-race'" | grep -qx '1'
echo "Stage C isolated venue-ledger assertions passed."
