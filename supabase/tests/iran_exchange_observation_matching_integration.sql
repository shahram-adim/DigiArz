-- Synthetic observations exercise the captured Main processor in disposable PostgreSQL.
-- No provider API, Edge Function, Supabase project, or Production data is accessed.

INSERT INTO public.crypto_assets (coingecko_id, symbol, name, is_active, current_price_usd, last_updated) VALUES
  ('cardano', 'ADA', 'Cardano', true, 1.0, now()),
  ('bitcoin', 'BTC', 'Bitcoin', true, 60000, now()),
  ('solana', 'SOL', 'Solana', true, 150, now()),
  ('solana-classic', 'SOL', 'Solana Classic', true, 0.01, now()),
  ('inactive-asset', 'XYZ', 'Inactive Asset', false, 1, now());

INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_url, source_payload, is_active)
VALUES
  ('sarrafex', 'ADAUSDT', 'ADA', 'USDT', 'Cardano',
   'https://api.sarrafex.com/Exchanger/query/market',
   '{"symbol":"ADAUSDT","counterAssetId":"ADA","baseAssetId":"USDT","faName":"Cardano","canBuy":true,"canSell":true}'::jsonb,
   true),
  ('raastin', 'BTCUSDT', 'BTC', 'USDT', NULL,
   'https://api.raastin.com/api/v1/market/symbols/',
   '{"name":"BTCUSDT","asset":"BTC","base_asset":"USDT","enable":true}'::jsonb,
   true),
  ('sarrafex', 'SOLIRT', 'SOL', 'IRT', 'Solana',
   'https://api.sarrafex.com/Exchanger/query/market',
   '{"symbol":"SOLIRT","counterAssetId":"SOL","baseAssetId":"IRT","faName":"Solana","canBuy":true,"canSell":true}'::jsonb,
   true),
  ('sarrafex', 'DOGEIRT', 'DOGE', 'IRT', 'Dogecoin',
   'https://api.sarrafex.com/Exchanger/query/market',
   '{"symbol":"DOGEIRT","counterAssetId":"DOGE","baseAssetId":"IRT","faName":"Dogecoin","canBuy":true,"canSell":true}'::jsonb,
   true),
  ('sarrafex', 'XYZIRT', 'XYZ', 'IRT', 'Inactive Asset',
   'https://api.sarrafex.com/Exchanger/query/market',
   '{"symbol":"XYZIRT","counterAssetId":"XYZ","baseAssetId":"IRT","faName":"Inactive Asset","canBuy":true,"canSell":true}'::jsonb,
   true);

-- Apply the exact captured processor. With no queued HTTP responses, this call
-- exercises its global observation-matching pass only.
SELECT public.process_iran_exchange_asset_sync();

DO $$
DECLARE
  v_status text;
  v_coingecko text;
  v_quote text;
  v_count bigint;
BEGIN
  SELECT match_status, coingecko_id, quote_symbol
    INTO v_status, v_coingecko, v_quote
  FROM public.exchange_asset_observations
  WHERE exchange = 'sarrafex' AND market_symbol = 'ADAUSDT';

  IF v_status <> 'matched' OR v_coingecko <> 'cardano' OR v_quote <> 'USDT' THEN
    RAISE EXCEPTION 'Expected Sarrafex ADA/USDT to match Cardano and preserve USDT; got status %, id %, quote %',
      v_status, v_coingecko, v_quote;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id = 'cardano') THEN
    RAISE EXCEPTION 'A uniquely matched, active, fresh Cardano observation should enter the curated listing queue';
  END IF;

  IF (SELECT count(*) FROM public.admin_market_listings) <> 1 THEN
    RAISE EXCEPTION 'Only the uniquely verified Cardano asset should be curated; got % listings',
      (SELECT count(*) FROM public.admin_market_listings);
  END IF;

  IF EXISTS (SELECT 1 FROM public.demo_trading_pairs WHERE pair_symbol = 'ADAUSDT' AND is_enabled IS TRUE) THEN
    RAISE EXCEPTION 'Observation matching must not automatically enable a demo trading pair';
  END IF;

  SELECT match_status, coingecko_id INTO v_status, v_coingecko
  FROM public.exchange_asset_observations
  WHERE exchange = 'raastin' AND market_symbol = 'BTCUSDT';

  IF v_status <> 'pending' OR v_coingecko IS NOT NULL THEN
    RAISE EXCEPTION 'Raastin without a verified asset name must remain pending; got status %, id %',
      v_status, v_coingecko;
  END IF;
  IF EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id = 'bitcoin') THEN
    RAISE EXCEPTION 'Ticker-only Raastin observation must not enter curated listings';
  END IF;

  SELECT match_status, coingecko_id, quote_symbol
    INTO v_status, v_coingecko, v_quote
  FROM public.exchange_asset_observations
  WHERE exchange = 'sarrafex' AND market_symbol = 'SOLIRT';

  IF v_status <> 'ambiguous' OR v_coingecko IS NOT NULL OR v_quote <> 'IRT' THEN
    RAISE EXCEPTION 'Duplicate SOL identity must remain ambiguous and preserve IRT; got status %, id %, quote %',
      v_status, v_coingecko, v_quote;
  END IF;
  IF EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id IN ('solana', 'solana-classic')) THEN
    RAISE EXCEPTION 'Ambiguous SOL observations must not enter curated listings';
  END IF;

  SELECT match_status INTO v_status
  FROM public.exchange_asset_observations
  WHERE exchange = 'sarrafex' AND market_symbol = 'DOGEIRT';

  IF v_status <> 'unmatched' THEN
    RAISE EXCEPTION 'Unknown DOGE identity must be unmatched; got %', v_status;
  END IF;

  SELECT match_status INTO v_status
  FROM public.exchange_asset_observations
  WHERE exchange = 'sarrafex' AND market_symbol = 'XYZIRT';

  IF v_status <> 'unmatched' THEN
    RAISE EXCEPTION 'Inactive canonical asset must not be matched; got %', v_status;
  END IF;

  SELECT count(*) INTO v_count FROM public.exchange_asset_observations;
  IF v_count <> 5 THEN
    RAISE EXCEPTION 'Expected five staged observations, got %', v_count;
  END IF;
END;
$$;

-- Re-running the processor must not duplicate or promote any ambiguous/pending row.
SELECT public.process_iran_exchange_asset_sync();

DO $$
DECLARE
  v_count bigint;
  v_status text;
  v_coingecko text;
BEGIN
  SELECT count(*) INTO v_count FROM public.exchange_asset_observations;
  IF v_count <> 5 THEN
    RAISE EXCEPTION 'Processor retry duplicated observations: % rows', v_count;
  END IF;

  SELECT match_status, coingecko_id INTO v_status, v_coingecko
  FROM public.exchange_asset_observations
  WHERE exchange = 'raastin' AND market_symbol = 'BTCUSDT';

  IF v_status <> 'pending' OR v_coingecko IS NOT NULL THEN
    RAISE EXCEPTION 'Retry must not auto-match Raastin by ticker alone; got status %, id %',
      v_status, v_coingecko;
  END IF;
END;
$$;

SELECT 'iran exchange observation matching integration: PASS' AS result;
