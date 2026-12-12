-- RECOVERED SOURCE SNAPSHOT 20261203120000 (add_atomic_toman_market_history_writer), captured 2026-12-04 from the approved Toman rollout branch.
-- DO NOT REPLAY: this is an evidence archive, not a Production migration replay instruction.
-- The Production ledger records version/name, not SQL bytes; exact deployed statement parity is unverified.
-- Adds the atomic writer used by refresh-toman-market-prices.
-- This migration is safe to rehearse in CI but MUST NOT be applied to Production
-- until the Kifpool matched-catalog precision audit and independent security review pass.
-- The existing market_toman_price_history table is provisioned separately; fail
-- clearly rather than silently creating an incomplete table if schema is missing.

DO $preflight$
BEGIN
  IF pg_catalog.to_regclass('public.market_toman_price_history') IS NULL THEN
    RAISE EXCEPTION 'Required table public.market_toman_price_history is missing';
  END IF;
END
$preflight$;

CREATE OR REPLACE FUNCTION public.record_toman_market_price_history(
  p_rows jsonb,
  p_recorded_at timestamptz
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_recorded_at timestamptz := COALESCE(p_recorded_at, pg_catalog.clock_timestamp());
  v_key record;
  v_inserted integer := 0;
BEGIN
  IF p_rows IS NULL OR pg_catalog.jsonb_typeof(p_rows) <> 'array' THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'p_rows must be a JSON array';
  END IF;

  IF pg_catalog.jsonb_array_length(p_rows) > 5000 THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'p_rows exceeds the 5000-row limit';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_catalog.jsonb_to_recordset(p_rows) AS r(
      exchange text,
      asset_symbol text,
      price_toman numeric,
      bid_toman numeric,
      ask_toman numeric,
      change_24h_pct numeric,
      volume_24h_toman numeric
    )
    WHERE r.exchange IS NULL
       OR pg_catalog.lower(pg_catalog.btrim(r.exchange)) NOT IN (
         'nobitex', 'wallex', 'bit24', 'kifpool', 'iran_market', 'bitpin',
         'ramzinex', 'tabdeal', 'ompfinex', 'exir', 'balinex',
         'abantether', 'okex', 'tetherland'
       )
       OR r.asset_symbol IS NULL
       OR pg_catalog.upper(pg_catalog.btrim(r.asset_symbol)) !~ '^[A-Z0-9]{2,20}$'
       OR r.price_toman IS NULL
       OR r.price_toman <= 0
       OR r.price_toman::text IN ('NaN', 'Infinity', '-Infinity')
       OR (r.bid_toman IS NOT NULL AND (
         r.bid_toman <= 0 OR r.bid_toman::text IN ('NaN', 'Infinity', '-Infinity')
       ))
       OR (r.ask_toman IS NOT NULL AND (
         r.ask_toman <= 0 OR r.ask_toman::text IN ('NaN', 'Infinity', '-Infinity')
       ))
       OR (r.change_24h_pct IS NOT NULL AND
         r.change_24h_pct::text IN ('NaN', 'Infinity', '-Infinity'))
       OR (r.volume_24h_toman IS NOT NULL AND (
         r.volume_24h_toman < 0 OR r.volume_24h_toman::text IN ('NaN', 'Infinity', '-Infinity')
       ))
  ) THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'p_rows contains an invalid market-history row';
  END IF;

  FOR v_key IN
    SELECT DISTINCT
      pg_catalog.lower(pg_catalog.btrim(r.exchange)) AS exchange,
      pg_catalog.upper(pg_catalog.btrim(r.asset_symbol)) AS asset_symbol
    FROM pg_catalog.jsonb_to_recordset(p_rows) AS r(exchange text, asset_symbol text)
    ORDER BY 1, 2
  LOOP
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(
        'digiarz:toman-history:' || v_key.exchange || ':' || v_key.asset_symbol,
        0
      )
    );
  END LOOP;

  WITH input_rows AS (
    SELECT
      pg_catalog.lower(pg_catalog.btrim(r.exchange)) AS exchange,
      pg_catalog.upper(pg_catalog.btrim(r.asset_symbol)) AS asset_symbol,
      r.price_toman,
      r.bid_toman,
      r.ask_toman,
      r.change_24h_pct,
      r.volume_24h_toman,
      r.asset_name_fa,
      r.asset_name_en,
      item.ordinality
    FROM pg_catalog.jsonb_array_elements(p_rows) WITH ORDINALITY AS item(value, ordinality)
    CROSS JOIN LATERAL pg_catalog.jsonb_to_record(item.value) AS r(
      exchange text,
      asset_symbol text,
      price_toman numeric,
      bid_toman numeric,
      ask_toman numeric,
      change_24h_pct numeric,
      volume_24h_toman numeric,
      asset_name_fa text,
      asset_name_en text
    )
  ),
  deduped AS (
    SELECT DISTINCT ON (exchange, asset_symbol)
      exchange, asset_symbol, price_toman, bid_toman, ask_toman,
      change_24h_pct, volume_24h_toman, asset_name_fa, asset_name_en
    FROM input_rows
    ORDER BY exchange, asset_symbol, ordinality
  )
  INSERT INTO public.market_toman_price_history (
    exchange, asset_symbol, price_toman, bid_toman, ask_toman,
    change_24h_pct, volume_24h_toman, asset_name_fa, asset_name_en, recorded_at
  )
  SELECT
    candidate.exchange, candidate.asset_symbol, candidate.price_toman,
    candidate.bid_toman, candidate.ask_toman, candidate.change_24h_pct,
    candidate.volume_24h_toman, candidate.asset_name_fa, candidate.asset_name_en,
    v_recorded_at
  FROM deduped AS candidate
  WHERE NOT EXISTS (
    SELECT 1
    FROM public.market_toman_price_history AS existing
    WHERE existing.exchange = candidate.exchange
      AND existing.asset_symbol = candidate.asset_symbol
      AND existing.recorded_at >= v_recorded_at - INTERVAL '6 hours'
  );

  GET DIAGNOSTICS v_inserted = ROW_COUNT;
  RETURN v_inserted;
END;
$function$;

ALTER FUNCTION public.record_toman_market_price_history(jsonb, timestamptz) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.record_toman_market_price_history(jsonb, timestamptz) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.record_toman_market_price_history(jsonb, timestamptz) TO service_role;

COMMENT ON FUNCTION public.record_toman_market_price_history(jsonb, timestamptz)
IS 'Atomically records at most one Toman market-history snapshot per exchange/asset in a rolling six-hour window; service_role only.';
