-- Focused PostgreSQL 17 regression for canonical ticker drift.
-- Table constraints and the listing trigger mirror the recovered 2026-11-16
-- DigiArz-Recovery-Test snapshot and the checked-in admission migration.
-- All DDL and fixtures are rolled back at the end; no network/worker is called.

BEGIN;

CREATE SCHEMA auth;
CREATE TABLE auth.users (id uuid PRIMARY KEY);

CREATE SCHEMA private;

CREATE TABLE public.crypto_assets (
  coingecko_id text PRIMARY KEY,
  symbol text NOT NULL,
  name text NOT NULL,
  image_url text,
  market_cap_rank integer,
  current_price_usd numeric(30,12),
  price_toman numeric(30,2),
  price_change_percentage_24h numeric(20,8),
  market_cap_usd numeric(30,2),
  total_volume_usd numeric(30,2),
  last_updated timestamptz,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX crypto_assets_symbol_idx ON public.crypto_assets (lower(symbol));

CREATE TABLE public.demo_trading_pairs (
  pair_symbol text PRIMARY KEY,
  base_coingecko_id text NOT NULL UNIQUE
    REFERENCES public.crypto_assets(coingecko_id),
  quote_asset text NOT NULL DEFAULT 'USDT'
    CHECK (quote_asset='USDT'),
  is_enabled boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (pair_symbol ~ '^[A-Z0-9]{2,15}USDT$')
);

CREATE TABLE public.market_prices (
  symbol text PRIMARY KEY,
  price numeric(38,18) NOT NULL CHECK (price>0),
  source text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.admin_market_listings (
  coingecko_id text PRIMARY KEY
    REFERENCES public.crypto_assets(coingecko_id) ON DELETE RESTRICT,
  added_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION private.enforce_unique_admin_market_listing_symbol()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_symbol text;
BEGIN
  SELECT ca.symbol INTO v_symbol
  FROM public.crypto_assets ca
  WHERE ca.coingecko_id = NEW.coingecko_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Curated asset does not exist';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.admin_market_listings l
    JOIN public.crypto_assets other ON other.coingecko_id = l.coingecko_id
    WHERE l.coingecko_id <> NEW.coingecko_id
      AND pg_catalog.upper(other.symbol) = pg_catalog.upper(v_symbol)
  ) THEN
    RAISE EXCEPTION 'Another curated asset already uses this ticker';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.demo_trading_pairs dp
    WHERE dp.pair_symbol = pg_catalog.upper(v_symbol) || 'USDT'
      AND dp.base_coingecko_id <> NEW.coingecko_id
  ) THEN
    RAISE EXCEPTION 'Ticker conflicts with an existing demo trading pair';
  END IF;

  RETURN NEW;
END;
$function$;

CREATE TRIGGER admin_market_listing_unique_ticker
BEFORE INSERT OR UPDATE OF coingecko_id
ON public.admin_market_listings
FOR EACH ROW
EXECUTE FUNCTION private.enforce_unique_admin_market_listing_symbol();

DO $test$
DECLARE
  v_mapping_count integer;
  v_stale_pair_count integer;
  v_price numeric;
  v_map record;
BEGIN
  INSERT INTO public.crypto_assets (
    coingecko_id,symbol,name,current_price_usd,total_volume_usd,last_updated
  ) VALUES
    ('digiarz-test-canonical-a','AAA','DigiArz Test A',10,5000000,now()),
    ('digiarz-test-canonical-b','BBB','DigiArz Test B',20,5000000,now());

  -- Both listings are admitted while the symbols are distinct.
  INSERT INTO public.admin_market_listings(coingecko_id)
  VALUES ('digiarz-test-canonical-a'),('digiarz-test-canonical-b');

  INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id)
  VALUES
    ('AAAUSDT','digiarz-test-canonical-a'),
    ('BBBUSDT','digiarz-test-canonical-b');

  -- Mirrors refresh_crypto_assets() from the recovered snapshot:
  -- ON CONFLICT(coingecko_id) updates symbol from the incoming catalog row.
  UPDATE public.crypto_assets
  SET symbol='AAA',updated_at=now()
  WHERE coingecko_id='digiarz-test-canonical-b';

  -- The listing guard is not attached to crypto_assets, so the mutation passes.
  IF EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgrelid='public.crypto_assets'::regclass AND NOT tgisinternal
  ) THEN
    RAISE EXCEPTION 'Fixture unexpectedly has a crypto_assets trigger';
  END IF;

  SELECT count(*) INTO v_mapping_count
  FROM (
    SELECT dp.pair_symbol AS symbol,dp.base_coingecko_id AS coingecko_id
    FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE
    UNION
    SELECT pg_catalog.upper(ca.symbol)||'USDT',ca.coingecko_id
    FROM public.admin_market_listings l
    JOIN public.crypto_assets ca ON ca.coingecko_id=l.coingecko_id
    WHERE ca.is_active IS TRUE
  ) mappings
  WHERE symbol='AAAUSDT';

  SELECT count(*) INTO v_stale_pair_count
  FROM public.demo_trading_pairs dp
  JOIN public.crypto_assets ca ON ca.coingecko_id=dp.base_coingecko_id
  WHERE ca.coingecko_id='digiarz-test-canonical-b'
    AND dp.pair_symbol <> pg_catalog.upper(ca.symbol)||dp.quote_asset;

  IF v_mapping_count <> 2 OR v_stale_pair_count <> 1 THEN
    RAISE EXCEPTION 'Expected duplicate AAAUSDT target and one stale pair; mapping %, stale %',
      v_mapping_count,v_stale_pair_count;
  END IF;

  -- Mirror the refresh worker's symbol-keyed upsert for both canonical IDs.
  FOR v_map IN
    SELECT mappings.coingecko_id
    FROM (
      SELECT dp.pair_symbol AS symbol,dp.base_coingecko_id AS coingecko_id
      FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE
      UNION
      SELECT pg_catalog.upper(ca.symbol)||'USDT',ca.coingecko_id
      FROM public.admin_market_listings l
      JOIN public.crypto_assets ca ON ca.coingecko_id=l.coingecko_id
      WHERE ca.is_active IS TRUE
    ) mappings
    WHERE mappings.symbol='AAAUSDT'
    ORDER BY mappings.coingecko_id
  LOOP
    v_price := CASE WHEN v_map.coingecko_id='digiarz-test-canonical-a' THEN 10 ELSE 20 END;
    INSERT INTO public.market_prices(symbol,price,source,updated_at)
    VALUES ('AAAUSDT',v_price,'CoinGecko',now())
    ON CONFLICT(symbol) DO UPDATE
      SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=EXCLUDED.updated_at;
  END LOOP;

  IF (SELECT count(*) FROM public.market_prices WHERE symbol='AAAUSDT') <> 1 THEN
    RAISE EXCEPTION 'Symbol-keyed price table did not collapse both IDs to one row';
  END IF;

  RAISE NOTICE 'PASS: catalog symbol mutation bypasses listing guard; two canonical IDs share AAAUSDT; one symbol-keyed price row is overwritten';
END
$test$;

ROLLBACK;
