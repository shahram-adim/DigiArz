-- RECOVERED SOURCE SNAPSHOT 20261204103000 (widen_toman_price_precision_preserve_view), captured 2026-12-04 from the approved Toman rollout branch.
-- DO NOT REPLAY: this is an evidence archive, not a Production migration replay instruction.
-- The Production ledger records version/name, not SQL bytes; exact deployed statement parity is unverified.
-- Preserve exact provider decimals while safely rebuilding the sole dependent view.
-- The production view is security_invoker and has no dependent views/materialized views.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

LOCK TABLE public.market_toman_prices, public.market_toman_price_history IN ACCESS EXCLUSIVE MODE;

DO $preflight$
DECLARE
  v_table text;
  v_column text;
  v_columns text[];
  v_precision integer;
  v_scale integer;
  v_invalid boolean;
BEGIN
  FOREACH v_table IN ARRAY ARRAY['market_toman_prices','market_toman_price_history'] LOOP
    IF pg_catalog.to_regclass('public.' || v_table) IS NULL THEN
      RAISE EXCEPTION 'Required table public.% is missing', v_table;
    END IF;
    IF v_table = 'market_toman_prices' THEN
      v_columns := ARRAY['price_toman','bid_toman','ask_toman','high_24h_toman','low_24h_toman'];
    ELSE
      v_columns := ARRAY['price_toman','bid_toman','ask_toman'];
    END IF;
    FOREACH v_column IN ARRAY v_columns LOOP
      SELECT c.numeric_precision,c.numeric_scale INTO v_precision,v_scale
      FROM information_schema.columns c
      WHERE c.table_schema='public' AND c.table_name=v_table AND c.column_name=v_column AND c.data_type='numeric';
      IF NOT FOUND OR v_precision <> 30 OR v_scale <> 10 THEN
        RAISE EXCEPTION 'Unexpected numeric type for public.%.% (%,%)',v_table,v_column,v_precision,v_scale;
      END IF;
      EXECUTE pg_catalog.format(
        'SELECT EXISTS (SELECT 1 FROM public.%I WHERE %I IS NOT NULL AND (abs(%I) >= 1000000000000000000::numeric OR scale(%I) > 22))',
        v_table,v_column,v_column,v_column
      ) INTO v_invalid;
      IF v_invalid THEN RAISE EXCEPTION 'Values in public.%.% exceed numeric(40,22) capacity',v_table,v_column; END IF;
    END LOOP;
  END LOOP;
  IF pg_catalog.to_regclass('public.market_toman_performance') IS NULL THEN
    RAISE EXCEPTION 'Required dependent view public.market_toman_performance is missing';
  END IF;
END
$preflight$;

-- This is the only dependent view found in Production. Recreate it verbatim
-- with its original owner, security_invoker option, and grants after widening.
DROP VIEW public.market_toman_performance;

ALTER TABLE public.market_toman_prices
  ALTER COLUMN price_toman TYPE numeric(40,22) USING price_toman::numeric(40,22),
  ALTER COLUMN bid_toman TYPE numeric(40,22) USING bid_toman::numeric(40,22),
  ALTER COLUMN ask_toman TYPE numeric(40,22) USING ask_toman::numeric(40,22),
  ALTER COLUMN high_24h_toman TYPE numeric(40,22) USING high_24h_toman::numeric(40,22),
  ALTER COLUMN low_24h_toman TYPE numeric(40,22) USING low_24h_toman::numeric(40,22);

ALTER TABLE public.market_toman_price_history
  ALTER COLUMN price_toman TYPE numeric(40,22) USING price_toman::numeric(40,22),
  ALTER COLUMN bid_toman TYPE numeric(40,22) USING bid_toman::numeric(40,22),
  ALTER COLUMN ask_toman TYPE numeric(40,22) USING ask_toman::numeric(40,22);

CREATE VIEW public.market_toman_performance WITH (security_invoker=true) AS
WITH latest AS (
  SELECT DISTINCT ON (p.exchange,p.asset_symbol)
    p.exchange,p.asset_symbol,p.price_toman,p.bid_toman,p.ask_toman,
    p.high_24h_toman,p.low_24h_toman,p.change_24h_pct,p.volume_24h_toman,
    p.fetched_at,p.asset_name_fa,p.asset_name_en
  FROM public.market_toman_prices p
  WHERE p.quote_currency='TOMAN'
  ORDER BY p.exchange,p.asset_symbol,p.fetched_at DESC
)
SELECT l.exchange,l.asset_symbol,l.price_toman,l.bid_toman,l.ask_toman,
       l.high_24h_toman,l.low_24h_toman,l.change_24h_pct,l.volume_24h_toman,
       l.fetched_at,
       CASE WHEN l.exchange='iran_market' AND l.fetched_at >= (now()-interval '00:45:00') THEN false
            WHEN l.exchange<>'iran_market' AND l.fetched_at >= (now()-interval '00:05:00') THEN false
            ELSE true END AS is_stale,
       CASE WHEN h7.price_toman>0 THEN round((l.price_toman/h7.price_toman-1)*100,4) ELSE NULL END AS return_7d_pct,
       CASE WHEN h30.price_toman>0 THEN round((l.price_toman/h30.price_toman-1)*100,4) ELSE NULL END AS return_30d_pct,
       CASE WHEN h90.price_toman>0 THEN round((l.price_toman/h90.price_toman-1)*100,4) ELSE NULL END AS return_90d_pct,
       CASE WHEN h365.price_toman>0 THEN round((l.price_toman/h365.price_toman-1)*100,4) ELSE NULL END AS return_365d_pct,
       l.asset_name_fa,l.asset_name_en
FROM latest l
LEFT JOIN LATERAL (
  SELECT h.price_toman FROM public.market_toman_price_history h
  WHERE h.exchange=l.exchange AND h.asset_symbol=l.asset_symbol AND h.recorded_at <= l.fetched_at-interval '7 days'
  ORDER BY h.recorded_at DESC LIMIT 1
) h7 ON true
LEFT JOIN LATERAL (
  SELECT h.price_toman FROM public.market_toman_price_history h
  WHERE h.exchange=l.exchange AND h.asset_symbol=l.asset_symbol AND h.recorded_at <= l.fetched_at-interval '30 days'
  ORDER BY h.recorded_at DESC LIMIT 1
) h30 ON true
LEFT JOIN LATERAL (
  SELECT h.price_toman FROM public.market_toman_price_history h
  WHERE h.exchange=l.exchange AND h.asset_symbol=l.asset_symbol AND h.recorded_at <= l.fetched_at-interval '90 days'
  ORDER BY h.recorded_at DESC LIMIT 1
) h90 ON true
LEFT JOIN LATERAL (
  SELECT h.price_toman FROM public.market_toman_price_history h
  WHERE h.exchange=l.exchange AND h.asset_symbol=l.asset_symbol AND h.recorded_at <= l.fetched_at-interval '365 days'
  ORDER BY h.recorded_at DESC LIMIT 1
) h365 ON true;

ALTER VIEW public.market_toman_performance OWNER TO postgres;
GRANT ALL ON public.market_toman_performance TO anon,authenticated,service_role;
COMMIT;
