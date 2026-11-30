-- DRAFT ONLY — automatic admission of verified Kifpool / Bit24 / Tabdeal assets
-- into DigiArz virtual USDT markets. Never apply to Production without owner approval.
--
-- Provider listing evidence and DigiArz demo tradability are deliberately separate:
-- * Kifpool catalog: exact CoinGecko nameId is sufficient; it is not represented as Spot.
-- * Bit24 market catalog: exact base/quote coin identity is sufficient; margin/bot flags
--   are never interpreted as Spot permission.
-- * Tabdeal: requires explicit TRADING + isSpotTradingAllowed=true.
-- All three require one active canonical asset identity, a collision-free ticker,
-- and a fresh positive CoinGecko USD price before a virtual pair is enabled.
-- No user balance, order, trade, or reservation is touched.

CREATE TABLE IF NOT EXISTS private.exchange_demo_pair_admission_audit (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pair_symbol text NOT NULL,
  coingecko_id text NOT NULL,
  action text NOT NULL CHECK (action IN ('enabled')),
  provider_evidence text[] NOT NULL,
  price numeric NOT NULL,
  price_source text NOT NULL,
  price_updated_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE private.exchange_demo_pair_admission_audit ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.exchange_demo_pair_admission_audit FROM PUBLIC, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION private.auto_enable_verified_exchange_demo_pairs()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  r record;
  v_pair_symbol text;
  v_price numeric;
  v_price_source text;
  v_price_updated_at timestamptz;
  v_evidence text[];
  v_rows integer;
  v_listed integer := 0;
  v_enabled integer := 0;
  v_skipped integer := 0;
BEGIN
  IF NOT pg_catalog.pg_try_advisory_xact_lock(742019, 71) THEN
    RETURN pg_catalog.jsonb_build_object('status','busy','listed',0,'enabled',0,'skipped',0);
  END IF;

  FOR r IN
    SELECT ca.coingecko_id, ca.symbol, ca.name
    FROM public.crypto_assets ca
    WHERE ca.is_active IS TRUE
      AND ca.coingecko_id IS NOT NULL
      AND ca.symbol ~ '^[A-Za-z0-9]{2,15}$'
      AND pg_catalog.upper(ca.symbol) <> 'USDT'
      AND ca.current_price_usd > 0
      AND ca.last_updated >= pg_catalog.now() - interval '24 hours'
      AND (
        SELECT pg_catalog.count(*)
        FROM public.crypto_assets c2
        WHERE c2.is_active IS TRUE
          AND pg_catalog.upper(c2.symbol) = pg_catalog.upper(ca.symbol)
      ) = 1
      AND (
        EXISTS (
          SELECT 1
          FROM public.exchange_asset_observations o
          WHERE o.exchange = 'kifpool'
            AND o.match_status = 'matched'
            AND o.coingecko_id = ca.coingecko_id
            AND o.market_symbol = o.base_symbol
            AND (o.quote_symbol IS NULL OR o.quote_symbol = 'IRT')
            AND o.source_payload->>'nameId' = ca.coingecko_id
            AND pg_catalog.upper(o.base_symbol) = pg_catalog.upper(ca.symbol)
        )
        OR EXISTS (
          SELECT 1
          FROM public.exchange_asset_observations o
          WHERE o.exchange = 'bit24'
            AND o.match_status = 'matched'
            AND o.coingecko_id = ca.coingecko_id
            AND o.source_payload ? 'base_coin'
            AND o.source_payload ? 'quote_coin'
            AND pg_catalog.upper(o.source_payload->'base_coin'->>'symbol') = pg_catalog.upper(ca.symbol)
            AND pg_catalog.upper(o.source_payload->'quote_coin'->>'symbol') = pg_catalog.upper(o.quote_symbol)
            AND pg_catalog.regexp_replace(pg_catalog.lower(coalesce(o.source_payload->'base_coin'->>'name',o.asset_name,'')),'[^a-z0-9]','','g')
                = pg_catalog.regexp_replace(pg_catalog.lower(ca.name),'[^a-z0-9]','','g')
        )
        OR EXISTS (
          SELECT 1
          FROM public.exchange_asset_observations o
          WHERE o.exchange = 'tabdeal'
            AND o.match_status = 'matched'
            AND o.is_active IS TRUE
            AND o.coingecko_id = ca.coingecko_id
            AND o.source_payload->>'status' = 'TRADING'
            AND o.source_payload->>'isSpotTradingAllowed' = 'true'
            AND pg_catalog.upper(o.source_payload->>'baseAsset') = pg_catalog.upper(ca.symbol)
        )
      )
    ORDER BY ca.coingecko_id
  LOOP
    v_pair_symbol := pg_catalog.upper(r.symbol) || 'USDT';
    v_evidence := ARRAY[]::text[];

    IF EXISTS (
      SELECT 1 FROM public.exchange_asset_observations o
      WHERE o.exchange='kifpool' AND o.match_status='matched'
        AND o.coingecko_id=r.coingecko_id AND o.market_symbol=o.base_symbol
        AND (o.quote_symbol IS NULL OR o.quote_symbol='IRT')
        AND o.source_payload->>'nameId'=r.coingecko_id
        AND pg_catalog.upper(o.base_symbol)=pg_catalog.upper(r.symbol)
    ) THEN v_evidence := pg_catalog.array_append(v_evidence,'kifpool-canonical-catalog'); END IF;

    IF EXISTS (
      SELECT 1 FROM public.exchange_asset_observations o
      WHERE o.exchange='bit24' AND o.match_status='matched'
        AND o.coingecko_id=r.coingecko_id
        AND o.source_payload ? 'base_coin' AND o.source_payload ? 'quote_coin'
        AND pg_catalog.upper(o.source_payload->'base_coin'->>'symbol')=pg_catalog.upper(r.symbol)
        AND pg_catalog.upper(o.source_payload->'quote_coin'->>'symbol')=pg_catalog.upper(o.quote_symbol)
        AND pg_catalog.regexp_replace(pg_catalog.lower(coalesce(o.source_payload->'base_coin'->>'name',o.asset_name,'')),'[^a-z0-9]','','g')
            = pg_catalog.regexp_replace(pg_catalog.lower(r.name),'[^a-z0-9]','','g')
    ) THEN v_evidence := pg_catalog.array_append(v_evidence,'bit24-canonical-market-catalog'); END IF;

    IF EXISTS (
      SELECT 1 FROM public.exchange_asset_observations o
      WHERE o.exchange='tabdeal' AND o.match_status='matched'
        AND o.is_active IS TRUE AND o.coingecko_id=r.coingecko_id
        AND o.source_payload->>'status'='TRADING'
        AND o.source_payload->>'isSpotTradingAllowed'='true'
        AND pg_catalog.upper(o.source_payload->>'baseAsset')=pg_catalog.upper(r.symbol)
    ) THEN v_evidence := pg_catalog.array_append(v_evidence,'tabdeal-active-spot'); END IF;

    -- Safe public market curation is independent of current price availability.
    -- The existing refresh_market_prices() function will fetch all curated IDs.
    IF NOT EXISTS (
      SELECT 1 FROM public.admin_market_listings l
      JOIN public.crypto_assets other ON other.coingecko_id=l.coingecko_id
      WHERE l.coingecko_id<>r.coingecko_id
        AND pg_catalog.upper(other.symbol)=pg_catalog.upper(r.symbol)
    ) AND NOT EXISTS (
      SELECT 1 FROM public.demo_trading_pairs dp
      WHERE dp.pair_symbol=v_pair_symbol
        AND dp.base_coingecko_id<>r.coingecko_id
    ) THEN
      INSERT INTO public.admin_market_listings(coingecko_id,added_by)
      VALUES(r.coingecko_id,NULL::uuid)
      ON CONFLICT(coingecko_id) DO NOTHING;
      GET DIAGNOSTICS v_rows = ROW_COUNT;
      v_listed := v_listed + v_rows;
    ELSE
      v_skipped := v_skipped + 1;
      CONTINUE;
    END IF;

    SELECT mp.price,mp.source,mp.updated_at
      INTO v_price,v_price_source,v_price_updated_at
    FROM public.market_prices mp
    WHERE mp.symbol=v_pair_symbol
    FOR SHARE;

    IF NOT FOUND OR v_price IS NULL OR v_price<=0
       OR v_price_source<>'CoinGecko'
       OR v_price_updated_at IS NULL
       OR v_price_updated_at < pg_catalog.now()-interval '2 minutes'
       OR v_price_updated_at > pg_catalog.now()+interval '30 seconds' THEN
      v_skipped := v_skipped + 1;
      CONTINUE;
    END IF;

    IF EXISTS (
      SELECT 1 FROM public.demo_trading_pairs dp
      WHERE dp.pair_symbol=v_pair_symbol
        AND dp.base_coingecko_id<>r.coingecko_id
    ) THEN
      v_skipped := v_skipped + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.demo_trading_pairs(
      pair_symbol,base_coingecko_id,quote_asset,is_enabled,created_at,updated_at
    )
    VALUES(v_pair_symbol,r.coingecko_id,'USDT',true,pg_catalog.now(),pg_catalog.now())
    ON CONFLICT(pair_symbol) DO UPDATE
      SET is_enabled=true,updated_at=pg_catalog.now()
      WHERE public.demo_trading_pairs.base_coingecko_id=EXCLUDED.base_coingecko_id
        AND public.demo_trading_pairs.is_enabled IS DISTINCT FROM true;

    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows=1 THEN
      INSERT INTO private.exchange_demo_pair_admission_audit(
        pair_symbol,coingecko_id,action,provider_evidence,price,price_source,price_updated_at
      ) VALUES(v_pair_symbol,r.coingecko_id,'enabled',v_evidence,v_price,v_price_source,v_price_updated_at);
      v_enabled := v_enabled + 1;
    END IF;
  END LOOP;

  RETURN pg_catalog.jsonb_build_object(
    'status','ok','listed',v_listed,'enabled',v_enabled,'skipped',v_skipped
  );
END;
$function$;

REVOKE ALL ON FUNCTION private.auto_enable_verified_exchange_demo_pairs()
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION private.auto_enable_verified_exchange_demo_pairs() TO postgres;

-- A dedicated lightweight job checks after market-price refreshes. It does not
-- alter the existing trading engine, price-refresh, or exchange-discovery jobs.
DO $schedule$
BEGIN
  IF EXISTS (
    SELECT 1 FROM cron.job
    WHERE jobname='digiarz-auto-enable-verified-demo-pairs'
      AND command NOT ILIKE '%auto_enable_verified_exchange_demo_pairs%'
  ) THEN
    RAISE EXCEPTION 'A cron job with the admission job name exists but has a different command; inspect manually';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM cron.job
    WHERE jobname='digiarz-auto-enable-verified-demo-pairs'
  ) THEN
    PERFORM cron.schedule(
      'digiarz-auto-enable-verified-demo-pairs',
      '* * * * *',
      'SELECT private.auto_enable_verified_exchange_demo_pairs();'
    );
  END IF;
END;
$schedule$;
