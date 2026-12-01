-- Disposable PostgreSQL 17 contract test for the canonical catalog draft.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    CREATE ROLE anon NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    CREATE ROLE authenticated NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    CREATE ROLE service_role NOLOGIN BYPASSRLS;
  END IF;
END
$roles$;
-- Run only in a fresh CI database. Never point this at Supabase Production.
CREATE TABLE public.crypto_assets (coingecko_id text PRIMARY KEY, symbol text NOT NULL, name text NOT NULL, image_url text, market_cap_rank integer, is_active boolean NOT NULL DEFAULT true);
CREATE TABLE public.exchange_asset_observations (exchange text NOT NULL, market_symbol text NOT NULL DEFAULT '', asset_name text, source_payload jsonb NOT NULL DEFAULT '{}'::jsonb, last_seen_at timestamptz, coingecko_id text, is_active boolean NOT NULL, match_status text NOT NULL);
CREATE TABLE public.demo_trading_pairs (pair_symbol text PRIMARY KEY, base_coingecko_id text NOT NULL);
INSERT INTO public.crypto_assets(coingecko_id,symbol,name,market_cap_rank) VALUES ('asset-a','AAA','Asset A',2),('asset-b','AAA','Asset B',1),('asset-c','CCC','Asset C',3),('asset-d','DDD','Asset D',4),('asset-e','EEE','Asset E',5);
INSERT INTO public.exchange_asset_observations(exchange,coingecko_id,is_active,match_status) VALUES
 ('bit24','asset-a',true,'matched'),('kifpool','asset-b',true,'matched'),('tabdeal','asset-c',true,'matched'),
 ('tabdeal','asset-c',false,'matched'),('bit24','asset-c',true,'ambiguous'),('other','asset-c',true,'matched'),('bit24','asset-d',true,'ambiguous'),('kifpool','asset-e',false,'matched');
INSERT INTO public.exchange_asset_observations(exchange,market_symbol,coingecko_id,asset_name,source_payload,last_seen_at,is_active,match_status) VALUES
 ('bit24','AAA_IRT','asset-a','Asset A','{"base_coin":{"fa_name":"دارایی الف"}}'::jsonb,now(),true,'matched'),
 ('kifpool','AAA','asset-b','Asset B','{"faName":"دارایی ب"}'::jsonb,now(),true,'matched'),
 ('tabdeal','CCC_USDT','asset-c','Asset C','{}'::jsonb,now(),true,'matched');
\ir ../drafts/2026-12-01_canonical_asset_catalog_identity_v1.sql
DO $test$
DECLARE n integer;
BEGIN
 SELECT count(*) INTO n FROM public.canonical_asset_catalog;
 IF n <> 3 THEN RAISE EXCEPTION 'Expected 3 distinct active+matched canonical assets, got %',n; END IF;
 IF (SELECT count(*) FROM public.canonical_asset_catalog WHERE coingecko_id IN ('asset-a','asset-b')) <> 2 THEN RAISE EXCEPTION 'Duplicate ticker assets were not independently admitted'; END IF;
 IF EXISTS (SELECT 1 FROM public.canonical_asset_catalog WHERE coingecko_id IN ('asset-d','asset-e')) THEN RAISE EXCEPTION 'Ambiguous or inactive observations must not be admitted'; END IF;
 IF (SELECT count(*) FROM public.exchange_asset_aliases) <> 0 THEN RAISE EXCEPTION 'Unverified aliases must not be seeded'; END IF;
 IF (SELECT count(*) FROM public.canonical_market_quotes) <> 0 THEN RAISE EXCEPTION 'Catalog admission must not synthesize quotes'; END IF;
 IF (SELECT count(*) FROM public.demo_trading_pairs) <> 0 THEN RAISE EXCEPTION 'Catalog admission must not create demo pairs'; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.canonical_asset_catalog'::regclass AND contype='p' AND pg_get_constraintdef(oid)='PRIMARY KEY (coingecko_id)') THEN RAISE EXCEPTION 'Canonical catalog must use coingecko_id as primary key'; END IF;
 IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.canonical_asset_catalog'::regclass) THEN RAISE EXCEPTION 'RLS missing on canonical_asset_catalog'; END IF;
 IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.exchange_asset_aliases'::regclass) THEN RAISE EXCEPTION 'RLS missing on exchange_asset_aliases'; END IF;
 IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.canonical_market_quotes'::regclass) THEN RAISE EXCEPTION 'RLS missing on canonical_market_quotes'; END IF;
 IF NOT has_table_privilege('anon','public.canonical_asset_catalog','SELECT') OR has_table_privilege('anon','public.canonical_asset_catalog','INSERT') THEN RAISE EXCEPTION 'anon must have SELECT only on canonical_asset_catalog'; END IF;
 IF NOT has_table_privilege('authenticated','public.exchange_asset_aliases','SELECT') OR has_table_privilege('authenticated','public.exchange_asset_aliases','UPDATE') THEN RAISE EXCEPTION 'authenticated must have SELECT only on exchange_asset_aliases'; END IF;
 IF NOT has_table_privilege('anon','public.canonical_market_quotes','SELECT') OR has_table_privilege('anon','public.canonical_market_quotes','DELETE') THEN RAISE EXCEPTION 'anon must have SELECT only on canonical_market_quotes'; END IF;
 IF NOT has_table_privilege('service_role','public.canonical_market_quotes','INSERT') OR has_table_privilege('authenticated','public.canonical_market_quotes','INSERT') THEN RAISE EXCEPTION 'Only service_role may write canonical quotes'; END IF;
 IF NOT has_sequence_privilege('service_role','public.exchange_asset_aliases_id_seq','USAGE') THEN RAISE EXCEPTION 'service_role must be able to allocate alias identity keys'; END IF;
 RAISE NOTICE 'PASS: duplicate tickers admitted by canonical ID; inactive, ambiguous and unrelated observations excluded; no aliases, quotes or demo pairs created';
END
$test$;
-- Prove the read adapter preserves same-ticker assets and never surfaces stale quotes.
INSERT INTO public.canonical_market_quotes
  (coingecko_id,quote_asset,source,source_market_symbol,price,observed_at)
VALUES
  ('asset-a','USDT','test-provider-a','AAAUSDT',1.25,now()),
  ('asset-b','USDT','test-provider-b','AAAUSDT',2.50,now()-interval '5 minutes');

DO $read_path$
DECLARE
  v_count integer;
  v_price numeric;
  v_stale_price numeric;
  v_name_fa text;
BEGIN
  IF NOT has_function_privilege('anon','public.get_canonical_market_catalog()','EXECUTE') THEN
    RAISE EXCEPTION 'Public market read RPC must be executable by anon';
  END IF;
  IF has_table_privilege('authenticated','public.canonical_asset_catalog','INSERT')
     OR has_table_privilege('authenticated','public.canonical_market_quotes','UPDATE') THEN
    RAISE EXCEPTION 'Browser roles must not receive catalog/quote write access';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_canonical_market_catalog()
  WHERE symbol='AAA';
  IF v_count <> 2 THEN
    RAISE EXCEPTION 'Expected two separate AAA canonical assets from read RPC, got %',v_count;
  END IF;

  SELECT price_usd INTO v_price
  FROM public.get_canonical_market_catalog()
  WHERE coingecko_id='asset-a';
  IF v_price <> 1.25 THEN
    RAISE EXCEPTION 'Fresh quote not returned for asset-a: %',v_price;
  END IF;

  SELECT name_fa INTO v_name_fa FROM public.get_canonical_market_catalog() WHERE coingecko_id='asset-a';
  IF v_name_fa <> 'دارایی الف' THEN RAISE EXCEPTION 'Bit24 Persian name not returned: %',v_name_fa; END IF;
  SELECT name_fa INTO v_name_fa FROM public.get_canonical_market_catalog() WHERE coingecko_id='asset-b';
  IF v_name_fa <> 'دارایی ب' THEN RAISE EXCEPTION 'Kifpool Persian name not returned: %',v_name_fa; END IF;

  SELECT price_usd INTO v_stale_price
  FROM public.get_canonical_market_catalog()
  WHERE coingecko_id='asset-b';
  IF v_stale_price IS NOT NULL THEN
    RAISE EXCEPTION 'Stale quote must be NULL, got %',v_stale_price;
  END IF;
  RAISE NOTICE 'PASS: canonical read RPC returns both colliding assets and suppresses stale quotes';
END
$read_path$;
