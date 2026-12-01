-- Runs only in the disposable candidate-schema database.
-- The harness inserts eight observations: the original five plus one future NOVA asset from Kifpool, Bit24 and Tabdeal.
DO $$
DECLARE
  v_count bigint;
  v_definition text;
  v_actual text[];
  v_expected text[];
BEGIN
  SELECT count(*) INTO v_count FROM public.exchange_asset_observations;
  IF v_count <> 8 THEN
    RAISE EXCEPTION 'Expected the five baseline observations plus three future NOVA provider observations, got %', v_count;
  END IF;

  SELECT pg_get_constraintdef(oid) INTO v_definition
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check';

  IF v_definition IS NULL THEN
    RAISE EXCEPTION 'Candidate exchange allowlist CHECK is missing';
  END IF;

  SELECT array_agg(captures[1] ORDER BY captures[1])
    INTO v_actual
  FROM regexp_matches(v_definition, '''([^'']+)''', 'g') AS matches(captures);

  SELECT array_agg(provider ORDER BY provider)
    INTO v_expected
  FROM unnest(ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool',
    'raastin','sarrafex','phinix','arzinja'
  ]::text[]) AS provider;

  IF v_actual IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Candidate allowlist is not the exact expected 17-provider set. Actual: %, expected: %', v_actual, v_expected;
  END IF;
END;
$$;

INSERT INTO public.crypto_assets
  (coingecko_id, symbol, name, is_active, current_price_usd, last_updated)
VALUES
  ('cardano', 'ADA', 'Cardano', true, 1, now()),
  ('bitcoin', 'BTC', 'Bitcoin', true, 90000, now()),
  ('bitcoin-ai-2', 'BTC', 'Bitcoin AI', true, 0.01, now()),
  ('avalanche-2', 'AVAX', 'Avalanche', true, 20, now()),
  ('avalanche-fake', 'AVAX', 'Avalanche Fake', true, 0.001, now()),
  ('binancecoin', 'BNB', 'BNB', true, 550, now()),
  ('binancecoin-decoy', 'BNB', 'Binance Coin', true, 0.01, now()),
  ('near', 'NEAR', 'NEAR Protocol', true, 3, now()),
  ('near-protocol-decoy', 'NEAR', 'NEAR Protocol', true, 0.01, now()),
  ('pepe', 'PEPE', 'Pepe', true, 0.000003, now()),
  ('pepe-decoy', 'PEPE', 'Pepe', true, 0.000001, now()),
  ('polygon-ecosystem-token', 'POL', 'POL (ex-MATIC)', true, 0.08, now()),
  ('polygon-decoy', 'POL', 'Polygon', true, 0.001, now()),
  ('shiba-inu', 'SHIB', 'Shiba Inu', true, 0.000004, now()),
  ('shiba-decoy', 'SHIB', 'Shiba Inu', true, 0.000001, now());

-- Existing canonical assets from the Production snapshot: two distinct GAINS
-- CoinGecko identities share the ticker; source aliases must select by ID+name.
INSERT INTO public.crypto_assets
  (coingecko_id, symbol, name, is_active, current_price_usd, last_updated)
VALUES
  ('gains', 'GAINS', 'Gains', true, 0.3, now()),
  ('gains-network', 'GAINS', 'Gains', true, 0.3, now()),
  ('electroneum', 'ETN', 'Electroneum', true, 0.0012, now()),
  ('litecoin', 'LTC', 'Litecoin', true, 70, now()),
  ('kifpool-catalog-asset', 'KCAT', 'Kifpool Catalog Asset', true, 1, now()),
  ('bit24-catalog-asset', 'B24', 'Bit24 Catalog Asset', true, 1, now()),
  ('tabdeal-spot-asset', 'TSPOT', 'Tabdeal Spot Asset', true, 1, now()),
  ('nova-token', 'NOVA', 'Nova Token', true, 0.25, now());

INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_url, source_payload, is_active)
VALUES
  ('abantether', 'GNS', 'GNS', NULL, 'Gains Network',
   'https://api.abantether.ir/api/v2/manager/coins', '{"symbol":"GNS","name":"Gains Network"}'::jsonb, true),
  ('kifpool', 'GNS', 'GNS', 'IRT', 'Gains Network',
   'https://kifpool.me/api/graphql', '{"nameId":"gains-network-gns","symbol":"GNS"}'::jsonb, true),
  ('kifpool', 'ETNM', 'ETNM', 'IRT', 'Electroneum',
   'https://kifpool.me/api/graphql', '{"nameId":"electroneum","symbol":"ETNM"}'::jsonb, true),
  -- Synthetic market-shaped Kifpool pair: unlike headerCoins catalog rows,
  -- it has a distinct market symbol and must remain eligible for guarded curation.
  ('kifpool', 'LTCUSDT', 'LTC', 'USDT', 'Litecoin',
   'https://kifpool.me/api/markets', '{"symbol":"LTCUSDT","nameId":"litecoin","marketId":103}'::jsonb, true);

INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_url, source_payload, is_active)
VALUES
  ('arzinja', 'AVAXIRT', 'AVAX', 'IRT', 'Avalanche',
   'https://api-v2.arzinja.app/api/v1/market/all-market',
   '{"AVAXIRT":{"baseAsset":"AVAX","baseAssetSlug":"avalanche","enBaseAsset":"Avalanche","buyStatus":1,"sellStatus":1,"exchangeStatus":1}}'::jsonb, true),
  ('arzinja', 'BNBIRT', 'BNB', 'IRT', 'Binance Coin',
   'https://api-v2.arzinja.app/api/v1/market/all-market',
   '{"BNBIRT":{"baseAsset":"BNB","baseAssetSlug":"binance-coin","enBaseAsset":"Binance Coin","buyStatus":1,"sellStatus":1,"exchangeStatus":1}}'::jsonb, true),
  ('arzinja', 'NEARIRT', 'NEAR', 'IRT', 'NEAR Protocol',
   'https://api-v2.arzinja.app/api/v1/market/all-market',
   '{"NEARIRT":{"baseAsset":"NEAR","baseAssetSlug":"near-protocol","enBaseAsset":"NEAR Protocol","buyStatus":1,"sellStatus":1,"exchangeStatus":1}}'::jsonb, true),
  ('arzinja', 'PEPEIRT', 'PEPE', 'IRT', 'Pepe',
   'https://api-v2.arzinja.app/api/v1/market/all-market',
   '{"PEPEIRT":{"baseAsset":"PEPE","baseAssetSlug":"pe-pe","enBaseAsset":"Pepe","buyStatus":1,"sellStatus":1,"exchangeStatus":1}}'::jsonb, true),
  ('arzinja', 'POLIRT', 'POL', 'IRT', 'Polygon',
   'https://api-v2.arzinja.app/api/v1/market/all-market',
   '{"POLIRT":{"baseAsset":"POL","baseAssetSlug":"pol","enBaseAsset":"Polygon","buyStatus":1,"sellStatus":1,"exchangeStatus":1}}'::jsonb, true),
  ('arzinja', 'SHIBIRT', 'SHIB', 'IRT', 'Shiba Inu',
   'https://api-v2.arzinja.app/api/v1/market/all-market',
   '{"SHIBIRT":{"baseAsset":"SHIB","baseAssetSlug":"shiba","enBaseAsset":"Shiba Inu","buyStatus":1,"sellStatus":1,"exchangeStatus":1}}'::jsonb, true);

-- Seed one pre-existing curated asset and enabled demo pair. The quarantine
-- must not delete or disable previously curated/demo rows.
INSERT INTO public.admin_market_listings(coingecko_id, added_by)
VALUES ('cardano', NULL);
INSERT INTO public.demo_trading_pairs(pair_symbol, base_coingecko_id, is_enabled)
VALUES ('ADAUSDT', 'cardano', true);

-- Regression: mirror the exact Production curated-listing trigger and prove
-- that a second canonical ID with the same ticker is rejected at the DB layer.
INSERT INTO public.crypto_assets
  (coingecko_id, symbol, name, is_active, current_price_usd, last_updated)
VALUES
  ('fixture-dup-ticker-a', 'FIXDUP', 'Fixture duplicate A', true, 1, now()),
  ('fixture-dup-ticker-b', 'FIXDUP', 'Fixture duplicate B', true, 1, now());

INSERT INTO public.admin_market_listings(coingecko_id, added_by)
VALUES ('fixture-dup-ticker-a', NULL);

DO $$
BEGIN
  BEGIN
    INSERT INTO public.admin_market_listings(coingecko_id, added_by)
    VALUES ('fixture-dup-ticker-b', NULL);
    RAISE EXCEPTION 'Expected Production ticker trigger to reject a second curated canonical ID';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'Another curated asset already uses this ticker' THEN
      RAISE;
    END IF;
  END;
END;
$$;

DELETE FROM public.admin_market_listings WHERE coingecko_id='fixture-dup-ticker-a';
DELETE FROM public.crypto_assets WHERE coingecko_id IN ('fixture-dup-ticker-a','fixture-dup-ticker-b');

-- Regression: the Kifpool exact-nameId exception in the AFTER observation
-- trigger may attempt a second same-ticker listing. The real BEFORE trigger
-- rejects the listing; the matcher must preserve the second observation identity.
INSERT INTO public.crypto_assets
  (coingecko_id, symbol, name, is_active, current_price_usd, last_updated)
VALUES
  ('dupk-canonical-a', 'DUPK', 'Duplicate Kifpool A', true, 1, now()),
  ('dupk-canonical-b', 'DUPK', 'Duplicate Kifpool B', true, 1, now());

INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_payload, is_active)
VALUES
  ('kifpool', 'DUPK', 'DUPK', NULL, 'Duplicate Kifpool A', '{"nameId":"dupk-canonical-a"}'::jsonb, false),
  ('bit24', 'DUPKIRT', 'DUPK', 'IRT', 'Duplicate Kifpool B', '{"base_coin":{"symbol":"DUPK","name":"Duplicate Kifpool B"},"quote_coin":{"symbol":"IRT","name":"Toman"}}'::jsonb, false);

UPDATE public.exchange_asset_observations
SET match_status='matched', coingecko_id='dupk-canonical-a'
WHERE exchange='kifpool' AND market_symbol='DUPK';

DO $$
BEGIN
  UPDATE public.exchange_asset_observations
  SET match_status='matched', coingecko_id='dupk-canonical-b'
  WHERE exchange='bit24' AND market_symbol='DUPKIRT';

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='bit24' AND market_symbol='DUPKIRT'
      AND match_status='matched' AND coingecko_id='dupk-canonical-b'
  ) THEN
    RAISE EXCEPTION 'Ticker collision must not roll back the matched Bit24 observation';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.admin_market_listings
    WHERE coingecko_id='dupk-canonical-b'
  ) THEN
    RAISE EXCEPTION 'Second same-ticker canonical identity must not enter curated listings';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.admin_market_listings
    WHERE coingecko_id='dupk-canonical-a'
  ) THEN
    RAISE EXCEPTION 'First canonical listing should remain admitted';
  END IF;

  -- A later provider refresh retries curation. Once the first listing is
  -- removed, the second verified identity should be admitted on last_seen_at.
  DELETE FROM public.admin_market_listings
  WHERE coingecko_id='dupk-canonical-a';

  UPDATE public.exchange_asset_observations
  SET last_seen_at=now()+interval '1 second'
  WHERE exchange='bit24' AND market_symbol='DUPKIRT';

  IF NOT EXISTS (
    SELECT 1 FROM public.admin_market_listings
    WHERE coingecko_id='dupk-canonical-b'
  ) THEN
    RAISE EXCEPTION 'A later observation refresh must retry curated admission after the ticker collision clears';
  END IF;
END;
$$;

DELETE FROM public.exchange_asset_observations
WHERE exchange='kifpool' AND market_symbol IN ('DUPK','DUPKIRT');
DELETE FROM public.admin_market_listings
WHERE coingecko_id IN ('dupk-canonical-a','dupk-canonical-b');
DELETE FROM public.crypto_assets
WHERE coingecko_id IN ('dupk-canonical-a','dupk-canonical-b');

-- Broad metadata-only catalog fixtures: arbitrary symbols, but the same
-- headerCoins shape (market_symbol=base_symbol, quote=IRT, nameId present).
INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_url, source_payload, is_active)
VALUES
  ('kifpool', 'BTC', 'BTC', 'IRT', 'Bitcoin', 'https://kifpool.me/api/graphql', '{"symbol":"BTC","nameId":"bitcoin"}'::jsonb, false),
  ('kifpool', 'ADA', 'ADA', 'IRT', 'Cardano', 'https://kifpool.me/api/graphql', '{"symbol":"ADA","nameId":"cardano"}'::jsonb, true),
  ('kifpool', 'AVAX', 'AVAX', 'IRT', 'Avalanche', 'https://kifpool.me/api/graphql', '{"symbol":"AVAX","nameId":"avalanche-2"}'::jsonb, true),
  ('kifpool', 'BNB', 'BNB', 'IRT', 'BNB', 'https://kifpool.me/api/graphql', '{"symbol":"BNB","nameId":"binancecoin"}'::jsonb, true),
  ('kifpool', 'NEAR', 'NEAR', 'IRT', 'NEAR Protocol', 'https://kifpool.me/api/graphql', '{"symbol":"NEAR","nameId":"near"}'::jsonb, true),
  ('kifpool', 'PEPE', 'PEPE', 'IRT', 'Pepe', 'https://kifpool.me/api/graphql', '{"symbol":"PEPE","nameId":"pepe"}'::jsonb, true),
  ('kifpool', 'POL', 'POL', 'IRT', 'POL', 'https://kifpool.me/api/graphql', '{"symbol":"POL","nameId":"polygon-ecosystem-token"}'::jsonb, true),
  ('kifpool', 'SHIB', 'SHIB', 'IRT', 'Shiba Inu', 'https://kifpool.me/api/graphql', '{"symbol":"SHIB","nameId":"shiba-inu"}'::jsonb, true);

-- Separately observed market-shaped rows must survive even when the quote
-- is IRT or the payload carries a coin nameId. The quarantine signature is
-- the synthetic catalog row where market_symbol equals base_symbol.
INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_url, source_payload, is_active)
VALUES
  ('kifpool', 'BTCUSDT', 'BTC', 'USDT', 'Bitcoin', 'https://kifpool.me/api/markets',
   '{"market":"BTCUSDT","base":"BTC","quote":"USDT","marketId":101}'::jsonb, true),
  ('kifpool', 'BTCIRT', 'BTC', 'IRT', 'Bitcoin', 'https://kifpool.me/api/markets',
   '{"market":"BTCIRT","base":"BTC","quote":"IRT","marketId":102,"nameId":"bitcoin"}'::jsonb, true);

-- New three-provider curation fixtures: catalog identity and Spot evidence
-- remain separate, and no observation in this path creates a demo pair.
INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, asset_name, source_url, source_payload, is_active)
VALUES
  ('kifpool', 'KCAT', 'KCAT', NULL, 'Kifpool Catalog Asset', 'https://kifpool.me/api/graphql',
   '{"symbol":"KCAT","nameId":"kifpool-catalog-asset","name":"Kifpool Catalog Asset","faName":"دارایی کاتالوگ"}'::jsonb, false),
  ('bit24', 'B24_IRT', 'B24', 'IRT', 'دارایی بیت۲۴', 'https://rest.bit24.cash/pro/capi/v2/markets',
   '{"base_coin":{"symbol":"B24","name":"Bit24 Catalog Asset","fa_name":"دارایی بیت۲۴"},"quote_coin":{"symbol":"IRT","name":"Toman"}}'::jsonb, false),
  ('tabdeal', 'TSPOTIRT', 'TSPOT', 'IRT', NULL, 'https://api1.tabdeal.org/r/api/v1/exchangeInfo',
   '{"symbol":"TSPOTIRT","status":"TRADING","baseAsset":"TSPOT","quoteAsset":"IRT","isSpotTradingAllowed":true}'::jsonb, true);

-- The captured processor performs the global matching pass over observations.
SELECT public.process_iran_exchange_asset_sync();

DO $$
DECLARE
  v_status text;
  v_id text;
BEGIN
  SELECT match_status, coingecko_id INTO v_status, v_id
  FROM public.exchange_asset_observations
  WHERE exchange = 'bit24' AND market_symbol = 'BTCIRT';

  IF v_status <> 'matched' OR v_id <> 'bitcoin' THEN
    RAISE EXCEPTION 'Bit24 exact base_coin identity should match canonical Bitcoin for display without enabling Spot; got status %, id %', v_status, v_id;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='bit24' AND market_symbol='BTCIRT'
      AND base_symbol='BTC' AND quote_symbol='IRT'
      AND asset_name='بیت کوین' AND is_active IS FALSE
      AND source_payload->>'market_name'='BTC/IRT'
      AND source_payload->>'id'='77'
  ) THEN
    RAISE EXCEPTION 'Bit24 source identity, Persian name, raw payload or fail-closed Spot status was not preserved';
  END IF;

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

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='abantether' AND market_symbol='GNS'
      AND match_status='matched' AND coingecko_id='gains-network'
  ) THEN
    RAISE EXCEPTION 'Legacy GNS from AbanTether must map to canonical CoinGecko gains-network, not same-ticker Gains';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol='GNS'
      AND is_active IS FALSE AND match_status='matched' AND coingecko_id='gains-network'
  ) THEN
    RAISE EXCEPTION 'Kifpool catalog GNS must resolve only to the exact canonical Gains Network identity';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol='ETNM'
      AND is_active IS FALSE AND match_status='matched' AND coingecko_id='electroneum'
  ) THEN
    RAISE EXCEPTION 'Kifpool catalog ETNM must resolve to canonical Electroneum without becoming a market';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='gains-network')
     OR NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='electroneum') THEN
    RAISE EXCEPTION 'Verified source identity may curate canonical display assets, including Kifpool catalog ETNM';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='kifpool-catalog-asset') THEN
    RAISE EXCEPTION 'Quote-free Kifpool catalog identity should enter display curation';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='bit24-catalog-asset') THEN
    RAISE EXCEPTION 'Bit24 exact base_coin identity should enter display curation without Spot status';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='tabdeal-spot-asset') THEN
    RAISE EXCEPTION 'Tabdeal explicit TRADING Spot identity should enter display curation';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.exchange_asset_observations WHERE exchange='kifpool' AND market_symbol='KCAT' AND quote_symbol IS NULL AND is_active IS FALSE AND match_status='matched' AND coingecko_id='kifpool-catalog-asset') THEN
    RAISE EXCEPTION 'Kifpool catalog row must remain quote-free and inactive after matching';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.exchange_asset_observations WHERE exchange='bit24' AND market_symbol='B24_IRT' AND is_active IS FALSE AND match_status='matched' AND coingecko_id='bit24-catalog-asset') THEN
    RAISE EXCEPTION 'Bit24 row must remain inactive after identity-only matching';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.exchange_asset_observations WHERE exchange='tabdeal' AND market_symbol='TSPOTIRT' AND is_active IS TRUE AND match_status='matched' AND coingecko_id='tabdeal-spot-asset') THEN
    RAISE EXCEPTION 'Tabdeal row must match only with explicit Spot trading flags';
  END IF;

  -- Simulate an asset first appearing in the next scheduled provider snapshots.
  -- The same canonical identity is reported by all three providers; it must
  -- create three source observations but exactly one curated DigiArz asset.
  IF (
    SELECT count(*) FROM public.exchange_asset_observations
    WHERE (exchange='kifpool' AND market_symbol='NOVA')
       OR (exchange='bit24' AND market_symbol='NOVAIRT')
       OR (exchange='tabdeal' AND market_symbol='NOVAIRT')
  ) <> 3 THEN
    RAISE EXCEPTION 'Future NOVA asset was not ingested from all three provider snapshots';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE ((exchange='kifpool' AND market_symbol='NOVA')
       OR (exchange='bit24' AND market_symbol='NOVAIRT')
       OR (exchange='tabdeal' AND market_symbol='NOVAIRT'))
      AND (match_status <> 'matched' OR coingecko_id <> 'nova-token')
  ) THEN
    RAISE EXCEPTION 'Future NOVA source observations did not resolve to the one canonical CoinGecko identity';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol='NOVA'
      AND quote_symbol IS NULL AND is_active IS FALSE
      AND source_payload->>'nameId'='nova-token'
  ) THEN
    RAISE EXCEPTION 'Future Kifpool catalog asset must remain quote-free and inactive';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='bit24' AND market_symbol='NOVAIRT'
      AND is_active IS FALSE
      AND source_payload->'base_coin'->>'name'='Nova Token'
  ) THEN
    RAISE EXCEPTION 'Future Bit24 asset identity must be curated without claiming Spot permission';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='tabdeal' AND market_symbol='NOVAIRT'
      AND is_active IS TRUE
      AND source_payload->>'status'='TRADING'
      AND source_payload->>'isSpotTradingAllowed'='true'
  ) THEN
    RAISE EXCEPTION 'Future Tabdeal asset requires both explicit Spot activation flags';
  END IF;

  IF (SELECT count(*) FROM public.admin_market_listings WHERE coingecko_id='nova-token') <> 1 THEN
    RAISE EXCEPTION 'Three provider observations must produce one canonical NOVA curated listing';
  END IF;

  IF EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='gains') THEN
    RAISE EXCEPTION 'Same-ticker unrelated Gains asset must not be auto-curated from legacy GNS evidence';
  END IF;

  IF (
    SELECT count(*)
    FROM public.admin_market_listings l
    JOIN public.crypto_assets ca USING (coingecko_id)
    WHERE upper(ca.symbol)='GAINS'
  ) <> 1 THEN
    RAISE EXCEPTION 'Exactly one verified GAINS canonical identity should be curated';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange = 'phinix' AND market_symbol = 'BTCTMN'
      AND base_symbol = 'BTC' AND quote_symbol = 'TMN'
      AND asset_name = 'بیت کوین' AND is_active IS FALSE
  ) THEN
    RAISE EXCEPTION 'Phinix Toman quote/name must be preserved and unknown active status must remain inactive';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange = 'arzinja' AND market_symbol = 'BTCIRT'
      AND base_symbol = 'BTC' AND quote_symbol = 'IRT'
      AND asset_name = 'Bitcoin' AND source_payload->'BTCIRT'->>'faBaseAsset' = 'بیت کوین' AND is_active IS TRUE
  ) THEN
    RAISE EXCEPTION 'Arzinja P2P market must preserve IRT, English matcher name, Persian source name and affirmative status fields';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='arzinja' AND market_symbol='BTCIRT'
      AND match_status='matched' AND coingecko_id='bitcoin'
  ) OR NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='arzinja' AND market_symbol='AVAXIRT'
      AND match_status='matched' AND coingecko_id='avalanche-2'
  ) THEN
    RAISE EXCEPTION 'Arzinja canonical slugs must resolve Bitcoin and the avalanche alias without ticker-only matching';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='bitcoin')
     OR NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='avalanche-2') THEN
    RAISE EXCEPTION 'Verified Arzinja slug identities must pass the guarded curated-listing exception';
  END IF;

  IF EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id IN ('bitcoin-ai-2','avalanche-fake')) THEN
    RAISE EXCEPTION 'Arzinja slug matching must not curate duplicate-ticker decoy assets';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM (VALUES
      ('BNBIRT','binancecoin'),('NEARIRT','near'),('PEPEIRT','pepe'),
      ('POLIRT','polygon-ecosystem-token'),('SHIBIRT','shiba-inu')
    ) expected(market_symbol,coingecko_id)
    WHERE NOT EXISTS (
      SELECT 1 FROM public.exchange_asset_observations o
      WHERE o.exchange='arzinja' AND o.market_symbol=expected.market_symbol
        AND o.match_status='matched' AND o.coingecko_id=expected.coingecko_id
    )
  ) THEN
    RAISE EXCEPTION 'Arzinja slug aliases must resolve all six non-direct canonical IDs safely';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.admin_market_listings
    WHERE coingecko_id IN ('binancecoin-decoy','near-protocol-decoy','pepe-decoy','polygon-decoy','shiba-decoy')
  ) THEN
    RAISE EXCEPTION 'Arzinja source slug must never curate same-ticker decoy assets';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM (VALUES
      ('binancecoin'),('near'),('pepe'),('polygon-ecosystem-token'),('shiba-inu')
    ) expected(coingecko_id)
    WHERE NOT EXISTS (SELECT 1 FROM public.admin_market_listings l WHERE l.coingecko_id=expected.coingecko_id)
  ) THEN
    RAISE EXCEPTION 'Verified Arzinja slug aliases must pass the guarded curated-listing exception';
  END IF;

  IF (
    SELECT count(*)
    FROM public.admin_market_listings l
    JOIN public.crypto_assets ca USING(coingecko_id)
    WHERE upper(ca.symbol) IN ('BTC','AVAX')
  ) <> 2 THEN
    RAISE EXCEPTION 'Exactly one canonical Bitcoin and Avalanche listing should be curated';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol='LTCUSDT'
      AND is_active IS TRUE AND match_status='matched' AND coingecko_id='litecoin'
  ) OR NOT EXISTS (
    SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='litecoin'
  ) THEN
    RAISE EXCEPTION 'Genuine market-shaped Kifpool pair must remain matchable and eligible for guarded curation';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol='BTCUSDT'
      AND is_active IS TRUE AND match_status='matched' AND coingecko_id='bitcoin'
  ) OR NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol='BTCIRT'
      AND quote_symbol='IRT' AND is_active IS TRUE
      AND match_status='matched' AND coingecko_id='bitcoin'
      AND source_payload->>'nameId'='bitcoin'
  ) THEN
    RAISE EXCEPTION 'Market-shaped Kifpool pairs (including IRT and nameId-bearing payloads) must survive metadata quarantine';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol IN ('BTC','ADA','AVAX','BNB','NEAR','PEPE','POL','SHIB')
      AND (is_active IS DISTINCT FROM false OR match_status NOT IN ('matched','pending') OR (match_status='matched' AND coingecko_id IS DISTINCT FROM source_payload->>'nameId'))
  ) OR (
    SELECT count(*) FROM public.exchange_asset_observations
    WHERE exchange='kifpool' AND market_symbol IN ('BTC','ADA','AVAX','BNB','NEAR','PEPE','POL','SHIB')
  ) <> 8 THEN
    RAISE EXCEPTION 'All eight headerCoins rows must remain inactive and quote-free from trading; only exact nameId matches may be curated for display';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='cardano') THEN
    RAISE EXCEPTION 'Pre-existing curated Cardano listing was deleted';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.demo_trading_pairs
    WHERE pair_symbol='ADAUSDT' AND base_coingecko_id='cardano' AND is_enabled IS TRUE
  ) THEN
    RAISE EXCEPTION 'Pre-existing enabled ADAUSDT demo pair was deleted or disabled';
  END IF;
  IF (SELECT count(*) FROM public.demo_trading_pairs WHERE is_enabled IS TRUE) <> 1 THEN
    RAISE EXCEPTION 'Observation matching must not create or enable additional demo trading pairs';
  END IF;
END;
$$;

DO $kifpool_quote_free$
BEGIN
  IF EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange='kifpool'
      AND market_symbol IN ('BTC','ADA','AVAX','BNB','NEAR','PEPE','POL','SHIB')
      AND quote_symbol IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Kifpool headerCoins catalog observations must remain quote-free; synthetic quote was retained';
  END IF;
END;
$kifpool_quote_free$;

SELECT 'candidate allowlist + adapter upsert + global matching + curated listing: PASS' AS result;
