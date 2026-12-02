-- Disposable PostgreSQL 17 scale test for the full canonical candidate seed.
-- The 56-asset fixture and canonical draft schema are loaded first by CI.
-- This adds synthetic active+matched observations until exactly 1,182
-- canonical assets exist, then verifies one disabled pair per immutable ID.
-- Never run against Production.

WITH remaining AS (
  SELECT greatest(0,1182-count(*))::integer AS n
  FROM public.canonical_demo_pairs
)
INSERT INTO public.crypto_assets(coingecko_id,symbol,name,is_active)
SELECT 'full-inventory-fixture-'||lpad(g.i::text,4,'0'),
       'X'||lpad((((g.i-1)%28)+1)::text,2,'0'),
       'Full Inventory Fixture '||g.i,
       true
FROM remaining r
CROSS JOIN LATERAL generate_series(1,r.n) AS g(i)
ON CONFLICT (coingecko_id) DO NOTHING;

INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
)
SELECT CASE (substring(ca.coingecko_id from '([0-9]+)$')::integer % 3)
         WHEN 0 THEN 'bit24' WHEN 1 THEN 'kifpool' ELSE 'tabdeal' END,
       'FULL'||lpad(substring(ca.coingecko_id from '([0-9]+)$'),4,'0'),
       ca.symbol,'IRT',ca.name,ca.coingecko_id,'matched',
       'https://fixture.invalid/full-inventory/'||ca.coingecko_id,true
FROM public.crypto_assets ca
WHERE ca.coingecko_id LIKE 'full-inventory-fixture-%'
  AND NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations o
    WHERE o.coingecko_id=ca.coingecko_id
      AND o.market_symbol='FULL'||lpad(substring(ca.coingecko_id from '([0-9]+)$'),4,'0')
  );

-- Invalid or unsupported display symbols must remain excluded even when
-- their source observations are active and matched.
INSERT INTO public.crypto_assets(coingecko_id,symbol,name,is_active) VALUES
  ('invalid-display-symbol-fixture','BAD!','Invalid Display Symbol Fixture',true),
  ('oversized-display-symbol-fixture','1234567890123456','Oversized Display Symbol Fixture',true),
  ('quote-currency-display-symbol-fixture','USDT','Quote Currency Display Symbol Fixture',true)
ON CONFLICT (coingecko_id) DO NOTHING;

INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
) VALUES
  ('bit24','BAD_INVALID','BAD!','IRT','Invalid Display Symbol Fixture','invalid-display-symbol-fixture',
   'matched','https://fixture.invalid/invalid-symbol/bad',true),
  ('kifpool','BAD_OVERSIZED','1234567890123456','IRT','Oversized Display Symbol Fixture','oversized-display-symbol-fixture',
   'matched','https://fixture.invalid/invalid-symbol/oversized',true),
  ('tabdeal','BAD_USDT','USDT','IRT','Quote Currency Display Symbol Fixture','quote-currency-display-symbol-fixture',
   'matched','https://fixture.invalid/invalid-symbol/usdt',true);

DO $full_inventory_assert$
DECLARE
  v_pairs integer;
  v_fixture_assets integer;
  v_fixture_pairs integer;
  v_fixture_sources integer;
  v_fixture_tickers integer;
BEGIN
  SELECT count(*) INTO v_pairs FROM public.canonical_demo_pairs;
  SELECT count(*) INTO v_fixture_assets
  FROM public.crypto_assets
  WHERE coingecko_id LIKE 'full-inventory-fixture-%';
  SELECT count(*) INTO v_fixture_pairs
  FROM public.canonical_demo_pairs
  WHERE base_coingecko_id LIKE 'full-inventory-fixture-%';
  SELECT count(*) INTO v_fixture_sources
  FROM public.canonical_pair_sources
  WHERE base_coingecko_id LIKE 'full-inventory-fixture-%';
  SELECT count(DISTINCT display_symbol) INTO v_fixture_tickers
  FROM public.canonical_demo_pairs
  WHERE base_coingecko_id LIKE 'full-inventory-fixture-%';

  IF v_pairs<>1182 THEN
    RAISE EXCEPTION 'Expected exactly 1,182 canonical pair candidates, got %',v_pairs;
  END IF;
  IF v_fixture_assets<>v_fixture_pairs OR v_fixture_pairs<>v_fixture_sources THEN
    RAISE EXCEPTION 'Full-inventory mapping mismatch: assets %, pairs %, source aliases %',
      v_fixture_assets,v_fixture_pairs,v_fixture_sources;
  END IF;
  IF v_fixture_tickers<>28 THEN
    RAISE EXCEPTION 'Expected 28 repeated ticker groups in synthetic scale fixture, got %',
      v_fixture_tickers;
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.canonical_demo_pairs
    WHERE base_coingecko_id IN (
      'invalid-display-symbol-fixture',
      'oversized-display-symbol-fixture',
      'quote-currency-display-symbol-fixture'
    )
  ) THEN
    RAISE EXCEPTION 'Invalid display ticker candidate was admitted';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.canonical_demo_pairs
    WHERE base_coingecko_id LIKE 'full-inventory-fixture-%'
      AND is_enabled IS TRUE
  ) THEN
    RAISE EXCEPTION 'A newly admitted full-inventory candidate was unexpectedly enabled';
  END IF;
  IF EXISTS (
    SELECT base_coingecko_id FROM public.canonical_demo_pairs
    GROUP BY base_coingecko_id HAVING count(*)<>1
  ) THEN
    RAISE EXCEPTION 'A canonical asset was admitted more than once';
  END IF;
  IF EXISTS (
    SELECT exchange,market_symbol FROM public.canonical_pair_sources
    GROUP BY exchange,market_symbol HAVING count(*)>1
  ) THEN
    RAISE EXCEPTION 'An exchange market symbol maps to multiple canonical assets';
  END IF;
END
$full_inventory_assert$;
