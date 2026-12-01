-- Verify that the checked-in catalog refresh snapshots are byte-for-byte
-- equivalent to the recovered pg_get_functiondef() definitions.
-- This test only creates function definitions in disposable PostgreSQL.
-- It never calls either function and therefore cannot enqueue network requests.

CREATE SCHEMA IF NOT EXISTS private;
CREATE SCHEMA IF NOT EXISTS net;

\i supabase/tests/fixtures/recovered_catalog_refresh_functions_2026-12-01.sql

DO $$
DECLARE
  v_crypto_md5 text;
  v_prices_md5 text;
BEGIN
  SELECT md5(pg_get_functiondef('public.refresh_crypto_assets()'::regprocedure))
  INTO v_crypto_md5;

  SELECT md5(pg_get_functiondef('public.refresh_market_prices()'::regprocedure))
  INTO v_prices_md5;

  IF v_crypto_md5 <> 'f14765ffd1166380f58e391b34163259' THEN
    RAISE EXCEPTION
      'refresh_crypto_assets fixture fingerprint mismatch: %', v_crypto_md5;
  END IF;

  IF v_prices_md5 <> '4c45f1aab59eb15194638bd930015e51' THEN
    RAISE EXCEPTION
      'refresh_market_prices fixture fingerprint mismatch: %', v_prices_md5;
  END IF;

  RAISE NOTICE
    'PASS: recovered refresh function fingerprints match (% / %)',
    v_crypto_md5, v_prices_md5;
END;
$$;
