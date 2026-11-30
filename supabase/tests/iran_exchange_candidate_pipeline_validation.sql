-- Runs only in the disposable candidate-schema database.
-- The harness inserts exactly two provider observations: Raastin and Sarrafex.
DO $$
DECLARE
  v_count bigint;
  v_definition text;
BEGIN
  SELECT count(*) INTO v_count FROM public.exchange_asset_observations;
  IF v_count <> 2 THEN
    RAISE EXCEPTION 'Expected exactly Raastin + Sarrafex observations, got %', v_count;
  END IF;

  SELECT pg_get_constraintdef(oid) INTO v_definition
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check';

  IF v_definition IS NULL
     OR position('raastin' in v_definition) = 0
     OR position('sarrafex' in v_definition) = 0 THEN
    RAISE EXCEPTION 'Candidate allowlist does not include both new providers: %', v_definition;
  END IF;
END;
$$;

INSERT INTO public.crypto_assets
  (coingecko_id, symbol, name, is_active, current_price_usd, last_updated)
VALUES ('cardano', 'ADA', 'Cardano', true, 1, now());

-- The captured processor performs the global matching pass over observations.
SELECT public.process_iran_exchange_asset_sync();

DO $$
DECLARE
  v_status text;
  v_id text;
BEGIN
  SELECT match_status, coingecko_id INTO v_status, v_id
  FROM public.exchange_asset_observations
  WHERE exchange = 'sarrafex' AND market_symbol = 'ADAUSDT';

  IF v_status <> 'matched' OR v_id <> 'cardano' THEN
    RAISE EXCEPTION 'Sarrafex ADA should match the unique Cardano identity; got status %, id %', v_status, v_id;
  END IF;

  SELECT match_status, coingecko_id INTO v_status, v_id
  FROM public.exchange_asset_observations
  WHERE exchange = 'raastin' AND market_symbol = 'BTCUSDT';

  IF v_status <> 'pending' OR v_id IS NOT NULL THEN
    RAISE EXCEPTION 'Raastin without a verified name must remain pending; got status %, id %', v_status, v_id;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id = 'cardano') THEN
    RAISE EXCEPTION 'Verified Sarrafex/Cardano observation did not enter curated listing';
  END IF;

  IF EXISTS (SELECT 1 FROM public.demo_trading_pairs WHERE is_enabled IS TRUE) THEN
    RAISE EXCEPTION 'Observation ingestion/matching must not enable demo trading pairs';
  END IF;
END;
$$;

SELECT 'candidate allowlist + adapter upsert + global matching + curated listing: PASS' AS result;
