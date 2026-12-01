#!/usr/bin/env bash
set -euo pipefail

: "${PGPASSWORD:=postgres}"
export PGPASSWORD
DB_HOST="${PGHOST:-localhost}"
DB_PORT="${PGPORT:-5432}"
DB_USER="${PGUSER:-postgres}"
DB_NAME="${PGDATABASE:-digiarz_iran_exchange_candidate_test}"

psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 <<'SQL'
INSERT INTO public.crypto_assets
  (coingecko_id, symbol, name, is_active, current_price_usd, last_updated)
VALUES
  ('concurrency-canonical-a', 'CONCURX', 'Concurrency Fixture A', true, 1, now()),
  ('concurrency-canonical-b', 'CONCURX', 'Concurrency Fixture B', true, 1, now());

INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_payload, is_active)
VALUES
  ('kifpool', 'CONCURX', 'CONCURX', NULL, 'Concurrency Fixture A', '{"nameId":"concurrency-canonical-a"}'::jsonb, false),
  ('bit24', 'CONCURXIRT', 'CONCURX', 'IRT', 'Concurrency Fixture B', '{"base_coin":{"symbol":"CONCURX","name":"Concurrency Fixture B"},"quote_coin":{"symbol":"IRT","name":"Toman"}}'::jsonb, false);
SQL

# Session A acquires the per-ticker advisory transaction lock and deliberately
# holds it while session B attempts to curate the same ticker.
psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 > /tmp/digiarz-concurrency-a.log 2>&1 <<'SQL' &
BEGIN;
UPDATE public.exchange_asset_observations
SET match_status='matched', coingecko_id='concurrency-canonical-a'
WHERE exchange='kifpool' AND market_symbol='CONCURX';
SELECT pg_sleep(2);
COMMIT;
SQL
pid_a=$!

sleep 0.25
psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 > /tmp/digiarz-concurrency-b.log 2>&1 <<'SQL'
BEGIN;
UPDATE public.exchange_asset_observations
SET match_status='matched', coingecko_id='concurrency-canonical-b'
WHERE exchange='bit24' AND market_symbol='CONCURXIRT';
COMMIT;
SQL
wait "$pid_a"

psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 <<'SQL'
DO $assert_concurrent_admission$
BEGIN
  IF (SELECT count(*) FROM public.admin_market_listings
      WHERE coingecko_id IN ('concurrency-canonical-a','concurrency-canonical-b')) <> 1 THEN
    RAISE EXCEPTION 'Concurrent same-ticker admissions must curate exactly one canonical asset';
  END IF;

  IF (SELECT count(*) FROM public.exchange_asset_observations
      WHERE exchange='kifpool'
        AND ((exchange='kifpool' AND market_symbol='CONCURX') OR (exchange='bit24' AND market_symbol='CONCURXIRT'))
        AND match_status='matched'
        AND coingecko_id IN ('concurrency-canonical-a','concurrency-canonical-b')) <> 2 THEN
    RAISE EXCEPTION 'Both concurrent observations must retain their matched canonical identities';
  END IF;
END;
$assert_concurrent_admission$;

DELETE FROM public.exchange_asset_observations
WHERE (exchange='kifpool' AND market_symbol='CONCURX') OR (exchange='bit24' AND market_symbol='CONCURXIRT');
DELETE FROM public.admin_market_listings
WHERE coingecko_id IN ('concurrency-canonical-a','concurrency-canonical-b');
DELETE FROM public.crypto_assets
WHERE coingecko_id IN ('concurrency-canonical-a','concurrency-canonical-b');

SELECT 'two-session same-ticker admission serialization: PASS' AS result;
SQL
