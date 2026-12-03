DO $verify$
DECLARE
  v_count integer;
  v_bad integer;
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public'
      AND table_name IN ('market_toman_prices','market_toman_price_history')
      AND column_name IN ('price_toman','bid_toman','ask_toman','high_24h_toman','low_24h_toman')
      AND (numeric_precision <> 38 OR numeric_scale <> 20)
  ) THEN
    RAISE EXCEPTION 'Toman price columns were not widened to numeric(38,20)';
  END IF;

  SELECT count(*) INTO v_count FROM public.market_toman_prices;
  IF v_count <> 5 THEN RAISE EXCEPTION 'Unexpected current-price fixture row count: %',v_count; END IF;

  SELECT count(*) INTO v_bad
  FROM public.market_toman_prices
  WHERE (asset_symbol='A2Z' AND price_toman <> 3.4838400000000003::numeric)
     OR (asset_symbol='A8' AND price_toman <> 906.5279999999999::numeric)
     OR (asset_symbol='AAVE' AND price_toman <> 27837279.999999996::numeric)
     OR (asset_symbol='TINY' AND price_toman <> 0.0000014078::numeric)
     OR (asset_symbol='MAX' AND price_toman <> 17213860160::numeric);
  IF v_bad <> 0 THEN RAISE EXCEPTION 'Exact decimal fixture values were not preserved'; END IF;

  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.market_toman_prices'::regclass)
     OR NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.market_toman_price_history'::regclass) THEN
    RAISE EXCEPTION 'RLS was disabled by the widening migration';
  END IF;
  IF to_regclass('public.market_toman_prices_asset_idx') IS NULL
     OR to_regclass('public.market_toman_history_lookup_idx') IS NULL THEN
    RAISE EXCEPTION 'An expected lookup index is missing after widening';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid='public.market_toman_prices'::regclass AND polname='market_toman_prices_read')
     OR NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid='public.market_toman_price_history'::regclass AND polname='market_toman_history_read') THEN
    RAISE EXCEPTION 'An RLS policy is missing after widening';
  END IF;

  SELECT count(*) INTO v_count FROM public.market_toman_price_history;
  IF v_count <> 5 THEN RAISE EXCEPTION 'Unexpected history fixture row count: %',v_count; END IF;
END
$verify$;
