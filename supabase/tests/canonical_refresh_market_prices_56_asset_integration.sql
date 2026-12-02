-- Disposable source-pinned refresh_market_prices() integration harness.
-- Never run against Production. Executes the 2026-12-02 captured function with
-- only one additive canonical quote-writer call in the CoinGecko response branch.
\ir canonical_demo_trading_v1_schema.sql

CREATE SCHEMA net;
CREATE TABLE net._http_response(id bigint PRIMARY KEY,status_code integer,content text,timed_out boolean,error_msg text);
CREATE TABLE net.http_request_queue(id bigint PRIMARY KEY,url text);
CREATE TABLE private.market_price_sync_requests(request_id bigint PRIMARY KEY,provider text NOT NULL,queued_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.demo_trading_pairs(pair_symbol text PRIMARY KEY,base_coingecko_id text NOT NULL,quote_asset text NOT NULL DEFAULT 'USDT',is_enabled boolean NOT NULL DEFAULT true);
CREATE TABLE public.market_prices(symbol text PRIMARY KEY,price numeric NOT NULL,source text NOT NULL,updated_at timestamptz NOT NULL);
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id)
SELECT DISTINCT ON (display_symbol) display_symbol,base_coingecko_id
FROM public.canonical_demo_pairs
ORDER BY display_symbol,base_coingecko_id;
CREATE OR REPLACE FUNCTION net.http_get(url text,timeout_milliseconds integer DEFAULT 20000)
RETURNS bigint LANGUAGE sql AS $$ SELECT 9002::bigint $$;

CREATE OR REPLACE FUNCTION public.refresh_market_prices()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  r record;
  v_map record;
  v_ticker jsonb;
  v_symbol text;
  v_price numeric;
  v_ids text;
  v_request_id bigint;
BEGIN
  IF pg_catalog.pg_try_advisory_xact_lock(742019, 13) IS NOT TRUE THEN
    RETURN;
  END IF;

  FOR r IN
    SELECT q.request_id,q.provider,h.status_code,h.content,h.timed_out,h.error_msg
    FROM private.market_price_sync_requests q
    JOIN net._http_response h ON h.id=q.request_id
  LOOP
    IF r.status_code=200 AND COALESCE(r.timed_out,false)=false AND r.content IS NOT NULL THEN
      BEGIN
        IF r.provider='CoinGecko' THEN
          FOR v_map IN
            SELECT dp.pair_symbol AS symbol,dp.base_coingecko_id AS coingecko_id
            FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE
            UNION
            SELECT pg_catalog.upper(ca.symbol)||'USDT',ca.coingecko_id
            FROM public.admin_market_listings l
            JOIN public.crypto_assets ca ON ca.coingecko_id=l.coingecko_id
            WHERE ca.is_active IS TRUE
          LOOP
            v_price:=NULLIF((r.content::jsonb->v_map.coingecko_id->>'usd'),'')::numeric;
            IF v_price>0 THEN
              INSERT INTO public.market_prices(symbol,price,source,updated_at)
              VALUES(v_map.symbol,v_price,'CoinGecko',now())
              ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=EXCLUDED.updated_at;
            END IF;
          END LOOP;

          -- New additive canonical write; legacy ticker write above remains unchanged.
          PERFORM private.upsert_canonical_quotes_from_coingecko_response(r.content::jsonb, now());

        ELSIF r.provider='KuCoin' AND r.content::jsonb->>'code'='200000' THEN
          FOR v_ticker IN SELECT value FROM jsonb_array_elements(r.content::jsonb->'data'->'ticker')
          LOOP
            v_symbol:=replace(v_ticker->>'symbol','-','');
            v_price:=NULLIF(v_ticker->>'last','')::numeric;
            IF v_symbol ~ '^[A-Z0-9]{2,24}USDT$' AND v_price>0
              AND EXISTS(SELECT 1 FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE AND dp.pair_symbol=v_symbol) THEN
              INSERT INTO public.market_prices(symbol,price,source,updated_at)
              VALUES(v_symbol,v_price,'KuCoin',now())
              ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=EXCLUDED.updated_at;
            END IF;
          END LOOP;

        ELSIF r.provider='Gate.io' AND jsonb_typeof(r.content::jsonb)='array' THEN
          FOR v_ticker IN SELECT value FROM jsonb_array_elements(r.content::jsonb)
          LOOP
            v_symbol:=replace(v_ticker->>'currency_pair','_','');
            v_price:=NULLIF(v_ticker->>'last','')::numeric;
            IF v_symbol ~ '^[A-Z0-9]{2,24}USDT$' AND v_price>0
              AND EXISTS(SELECT 1 FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE AND dp.pair_symbol=v_symbol) THEN
              INSERT INTO public.market_prices(symbol,price,source,updated_at)
              VALUES(v_symbol,v_price,'Gate.io',now())
              ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=EXCLUDED.updated_at;
            END IF;
          END LOOP;
        END IF;
      EXCEPTION WHEN OTHERS THEN
        RAISE WARNING 'Market-price response processing failed for provider %: %',r.provider,SQLERRM;
      END;
    ELSE
      RAISE WARNING 'Market-price request failed for provider %. Status: %, Error: %',r.provider,r.status_code,r.error_msg;
    END IF;
    DELETE FROM private.market_price_sync_requests WHERE request_id=r.request_id;
  END LOOP;

  DELETE FROM private.market_price_sync_requests q
  WHERE q.queued_at < now() - interval '30 minutes'
    AND NOT EXISTS (SELECT 1 FROM net.http_request_queue nq WHERE nq.id = q.request_id)
    AND NOT EXISTS (SELECT 1 FROM net._http_response h WHERE h.id = q.request_id);

  -- Back-pressure: do not enqueue another provider batch while earlier
  -- market-price requests remain queued or tracked. This also catches
  -- orphaned queue entries created by the previous stale-row cleanup.
  IF EXISTS (
      SELECT 1 FROM net.http_request_queue nq
      WHERE nq.url LIKE 'https://api.coingecko.com/api/v3/simple/price%'
         OR nq.url = 'https://api.kucoin.com/api/v1/market/allTickers'
         OR nq.url = 'https://api.gateio.ws/api/v4/spot/tickers'
  ) OR EXISTS (
      SELECT 1 FROM private.market_price_sync_requests
  ) THEN
      RETURN;
  END IF;

  -- The overflow cron fetches all remaining IDs after this first stable batch.
  SELECT pg_catalog.string_agg(x.coingecko_id,',' ORDER BY x.coingecko_id) INTO v_ids
  FROM (
    SELECT ids.coingecko_id
    FROM (
      SELECT dp.base_coingecko_id AS coingecko_id FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE
      UNION
      SELECT ca.coingecko_id FROM public.admin_market_listings l
      JOIN public.crypto_assets ca ON ca.coingecko_id=l.coingecko_id WHERE ca.is_active IS TRUE
    ) ids
    WHERE ids.coingecko_id ~ '^[a-z0-9-]+$'
    ORDER BY ids.coingecko_id
    LIMIT 515
  ) x;

  IF v_ids IS NOT NULL AND v_ids<>'' THEN
    v_request_id:=net.http_get(url:='https://api.coingecko.com/api/v3/simple/price?ids='||v_ids||'&vs_currencies=usd',timeout_milliseconds:=20000);
    INSERT INTO private.market_price_sync_requests(request_id,provider) VALUES(v_request_id,'CoinGecko') ON CONFLICT(request_id) DO NOTHING;
  END IF;

  v_request_id:=net.http_get(url:='https://api.kucoin.com/api/v1/market/allTickers',timeout_milliseconds:=15000);
  INSERT INTO private.market_price_sync_requests(request_id,provider) VALUES(v_request_id,'KuCoin') ON CONFLICT(request_id) DO NOTHING;

  v_request_id:=net.http_get(url:='https://api.gateio.ws/api/v4/spot/tickers',timeout_milliseconds:=15000);
  INSERT INTO private.market_price_sync_requests(request_id,provider) VALUES(v_request_id,'Gate.io') ON CONFLICT(request_id) DO NOTHING;
END;
$function$;


-- Prepare a successful synthetic CoinGecko response for all canonical IDs.
INSERT INTO net._http_response(id,status_code,content,timed_out,error_msg)
SELECT 9001,200,
  (SELECT jsonb_object_agg(coingecko_id,jsonb_build_object('usd',row_num::numeric))::text
   FROM (SELECT coingecko_id,row_number() OVER(ORDER BY coingecko_id) row_num
         FROM public.crypto_assets) a),false,NULL;
INSERT INTO private.market_price_sync_requests(request_id,provider) VALUES(9001,'CoinGecko');

SELECT public.refresh_market_prices();

DO $assert_refresh$
DECLARE v_canonical integer; v_legacy integer; v_requests integer;
BEGIN
  SELECT count(*) INTO v_canonical FROM public.canonical_market_quotes WHERE provider='CoinGecko';
  IF v_canonical<>58 THEN
    RAISE EXCEPTION 'Expected 58 canonical ID-scoped quotes (56 exchange assets + future-discovery fixture + late-activation fixture), got %',v_canonical;
  END IF;
  SELECT count(*) INTO v_legacy FROM public.market_prices;
  IF v_legacy<>30 THEN
    RAISE EXCEPTION 'Legacy ticker writer should remain operational with 30 ticker rows (28 duplicate groups + two discovery fixtures), got %',v_legacy;
  END IF;
  SELECT count(*) INTO v_requests FROM private.market_price_sync_requests WHERE request_id=9001;
  IF v_requests<>0 THEN RAISE EXCEPTION 'Processed response request was not acknowledged'; END IF;
  IF EXISTS (SELECT 1 FROM public.canonical_demo_pairs p JOIN public.canonical_market_quotes q USING(pair_id)
             WHERE p.display_symbol='AEROUSDT' AND q.provider='CoinGecko'
             GROUP BY p.display_symbol HAVING count(DISTINCT p.base_coingecko_id)<>2 OR count(DISTINCT q.price)<>2) THEN
    RAISE EXCEPTION 'Duplicate ticker canonical quotes were collapsed';
  END IF;
END $assert_refresh$;
