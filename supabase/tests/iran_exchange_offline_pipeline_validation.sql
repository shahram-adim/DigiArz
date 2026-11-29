INSERT INTO public.crypto_assets(coingecko_id,symbol,name,is_active,current_price_usd,last_updated) VALUES ('cardano','ADA','Cardano',true,1,now()),('bitcoin','BTC','Bitcoin',true,60000,now());
SELECT public.process_iran_exchange_asset_sync();
DO $$ DECLARE s text; cid text; q text; BEGIN
SELECT match_status,coingecko_id,quote_symbol INTO s,cid,q FROM public.exchange_asset_observations WHERE exchange='sarrafex' AND market_symbol='ADAUSDT';
IF s<>'matched' OR cid<>'cardano' OR q<>'USDT' THEN RAISE EXCEPTION 'Sarrafex pipeline mismatch: %, %, %',s,cid,q; END IF;
IF NOT EXISTS(SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='cardano') THEN RAISE EXCEPTION 'Cardano not curated'; END IF;
SELECT match_status,coingecko_id,quote_symbol INTO s,cid,q FROM public.exchange_asset_observations WHERE exchange='raastin' AND market_symbol='BTCUSDT';
IF s<>'pending' OR cid IS NOT NULL OR q<>'USDT' THEN RAISE EXCEPTION 'Raastin ticker-only row must stay pending: %, %, %',s,cid,q; END IF;
IF EXISTS(SELECT 1 FROM public.admin_market_listings WHERE coingecko_id='bitcoin') THEN RAISE EXCEPTION 'Ticker-only Bitcoin incorrectly curated'; END IF;
IF EXISTS(SELECT 1 FROM public.demo_trading_pairs WHERE is_enabled) THEN RAISE EXCEPTION 'No demo pair may be enabled'; END IF;
IF (SELECT count(*) FROM public.exchange_asset_observations)<>2 THEN RAISE EXCEPTION 'Expected two observations'; END IF;
END $$;
SELECT 'offline adapter -> mocked PostgREST -> processor -> curated listing: PASS' AS result;