-- Runs after the candidate observation-matching pipeline and the demo-pair
-- admission draft, against disposable PostgreSQL only.
\set ON_ERROR_STOP on

-- Fresh price for NOVA; stale price for the Bit24 catalog asset.
INSERT INTO public.market_prices(symbol,price,source,updated_at)
VALUES
 ('NOVAUSDT',0.25,'CoinGecko',now()),
 ('B24USDT',1.0,'CoinGecko',now()-interval '3 minutes'),
 ('TSPOTUSDT',0.5,'CoinGecko',now()-interval '3 minutes')
ON CONFLICT(symbol) DO UPDATE SET
 price=excluded.price,source=excluded.source,updated_at=excluded.updated_at;

-- Two canonical identities sharing one ticker must be quarantined.
INSERT INTO public.crypto_assets(coingecko_id,symbol,name,is_active,current_price_usd,last_updated)
VALUES
 ('dupx-one','DUPX','Duplicate X One',true,1,now()),
 ('dupx-two','DUPX','Duplicate X Two',true,1,now());
INSERT INTO public.exchange_asset_observations(
 exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active,coingecko_id,match_status
) VALUES (
 'kifpool','DUPX','DUPX',NULL,'Duplicate X One','https://kifpool.me/api/graphql',
 '{"nameId":"dupx-one","symbol":"DUPX"}'::jsonb,false,'dupx-one','matched'
);

DO $test$
DECLARE v_result jsonb; v_second jsonb;
BEGIN
  v_result := private.auto_enable_verified_exchange_demo_pairs();
  v_second := private.auto_enable_verified_exchange_demo_pairs();

  IF NOT EXISTS (
    SELECT 1 FROM public.demo_trading_pairs
    WHERE pair_symbol='NOVAUSDT' AND base_coingecko_id='nova-token'
      AND quote_asset='USDT' AND is_enabled IS TRUE
  ) THEN
    RAISE EXCEPTION 'Fresh canonical asset observed from Kifpool/Bit24/Tabdeal did not become a USDT demo pair: %',v_result;
  END IF;

  IF (SELECT count(*) FROM public.demo_trading_pairs WHERE pair_symbol='NOVAUSDT') <> 1 THEN
    RAISE EXCEPTION 'Idempotent rerun created duplicate NOVAUSDT pairs';
  END IF;
  IF (SELECT count(*) FROM private.exchange_demo_pair_admission_audit WHERE pair_symbol='NOVAUSDT' AND coingecko_id='nova-token') <> 1 THEN
    RAISE EXCEPTION 'Idempotent rerun duplicated NOVAUSDT admission audit';
  END IF;

  IF EXISTS (SELECT 1 FROM public.demo_trading_pairs WHERE pair_symbol IN ('B24USDT','TSPOTUSDT','DUPXUSDT')) THEN
    RAISE EXCEPTION 'Stale price or duplicate ticker was incorrectly enabled';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='nova-token'
  ) THEN
    RAISE EXCEPTION 'Verified NOVA canonical identity was not retained in the curated market catalog';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.demo_trading_pairs
    WHERE pair_symbol='NOVAUSDT' AND base_coingecko_id<>'nova-token'
  ) THEN
    RAISE EXCEPTION 'NOVA ticker collision changed the canonical pair identity';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM private.exchange_demo_pair_admission_audit
    WHERE pair_symbol='NOVAUSDT'
      AND 'kifpool-canonical-catalog'=ANY(provider_evidence)
      AND 'bit24-canonical-market-catalog'=ANY(provider_evidence)
      AND 'tabdeal-active-spot'=ANY(provider_evidence)
      AND price_source='CoinGecko' AND price>0
      AND price_updated_at>=now()-interval '2 minutes'
  ) THEN
    RAISE EXCEPTION 'Admission audit did not preserve all source evidence and fresh price provenance';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM cron.job
    WHERE jobname='digiarz-auto-enable-verified-demo-pairs'
      AND schedule='* * * * *'
      AND command ILIKE '%auto_enable_verified_exchange_demo_pairs%'
      AND active IS TRUE
  ) THEN
    RAISE EXCEPTION 'Future-asset automatic admission scheduler was not installed';
  END IF;
END;
$test$;

SELECT 'verified demo-pair admission: fresh-price gate, canonical identity, idempotency, collision quarantine, audit provenance and scheduler PASS' AS result;
