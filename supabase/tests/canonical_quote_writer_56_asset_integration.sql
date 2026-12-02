-- Disposable integration test for canonical CoinGecko quote ingestion.
-- Requires canonical_demo_trading_v1_schema.sql. Never run against Production.

DO $all_56_quotes$
DECLARE
  v_payload jsonb;
  v_written integer;
  v_expected integer;
  v_missing integer;
  v_collapsed integer;
  v_old_price numeric;
  v_bad_written integer;
BEGIN
  WITH numbered AS (
    SELECT coingecko_id,
           row_number() OVER (ORDER BY coingecko_id)::numeric AS fixture_price
    FROM public.crypto_assets
    WHERE coingecko_id NOT IN ('future-canonical-fixture','late-activated-fixture')
  )
  SELECT jsonb_object_agg(coingecko_id,jsonb_build_object('usd',fixture_price))
    INTO v_payload
  FROM numbered;

  SELECT count(*) INTO v_expected
  FROM public.canonical_demo_pairs
  WHERE base_coingecko_id NOT IN ('future-canonical-fixture','late-activated-fixture');

  v_written := private.upsert_canonical_quotes_from_coingecko_response(
    v_payload, now() + interval '1 second'
  );
  IF v_written <> v_expected OR v_expected <> 56 THEN
    RAISE EXCEPTION 'Expected 56 distinct quote upserts, got %, expected fixture rows %',
      v_written, v_expected;
  END IF;

  SELECT count(*) INTO v_missing
  FROM public.canonical_demo_pairs p
  LEFT JOIN public.canonical_market_quotes q
    ON q.pair_id=p.pair_id AND q.provider='CoinGecko'
  WHERE p.base_coingecko_id NOT IN ('future-canonical-fixture','late-activated-fixture')
    AND q.pair_id IS NULL;
  IF v_missing <> 0 THEN
    RAISE EXCEPTION 'Canonical quote ingestion left % of 56 pairs without quotes',v_missing;
  END IF;

  SELECT count(*) INTO v_collapsed
  FROM (
    SELECT p.display_symbol
    FROM public.canonical_demo_pairs p
    JOIN public.canonical_market_quotes q USING(pair_id)
    WHERE p.display_symbol IN ('AEROUSDT','ALTUSDT','APEUSDT','BANKUSDT')
      AND q.provider='CoinGecko'
    GROUP BY p.display_symbol
    HAVING count(DISTINCT p.base_coingecko_id)>1
       AND count(DISTINCT q.price)=1
  ) collisions;
  IF v_collapsed <> 0 THEN
    RAISE EXCEPTION 'Duplicate ticker quote values were collapsed into one price';
  END IF;

  SELECT q.price INTO v_old_price
  FROM public.canonical_market_quotes q
  JOIN public.canonical_demo_pairs p USING(pair_id)
  WHERE p.base_coingecko_id='aero' AND q.provider='CoinGecko';

  v_bad_written := private.upsert_canonical_quotes_from_coingecko_response(
    jsonb_build_object(
      'aero', jsonb_build_object('usd', -1),
      'aerodrome-finance', jsonb_build_object('usd', 'not-a-number'),
      'unknown-asset-id', jsonb_build_object('usd', 42),
      'alt', jsonb_build_object('usd', 'NaN')
    ),
    now() + interval '2 seconds'
  );
  IF v_bad_written <> 0 THEN
    RAISE EXCEPTION 'Invalid or unknown quote values unexpectedly wrote % rows',v_bad_written;
  END IF;

  PERFORM private.upsert_canonical_quotes_from_coingecko_response(
    jsonb_build_object('aero', jsonb_build_object('usd', 999999)),
    now() - interval '1 day'
  );

  IF (SELECT q.price
      FROM public.canonical_market_quotes q
      JOIN public.canonical_demo_pairs p USING(pair_id)
      WHERE p.base_coingecko_id='aero' AND q.provider='CoinGecko') <> v_old_price THEN
    RAISE EXCEPTION 'Stale or invalid response overwrote the latest canonical quote';
  END IF;

  IF (SELECT count(*) FROM public.canonical_market_quotes
      WHERE provider='CoinGecko') <> 57 THEN
    RAISE EXCEPTION 'Expected 56 candidate quotes plus the pre-existing future fixture quote';
  END IF;
END
$all_56_quotes$;
