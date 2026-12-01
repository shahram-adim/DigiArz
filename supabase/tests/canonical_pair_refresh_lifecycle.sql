-- Source-faithful catalog refresh lifecycle regression.
-- Runs only in a disposable PostgreSQL database with a local HTTP stub.
-- No provider/network request is made; net.http_get returns a synthetic request id.

CREATE SCHEMA private;
CREATE SCHEMA net;

CREATE TABLE public.crypto_assets (
  coingecko_id text PRIMARY KEY,
  symbol text NOT NULL,
  name text NOT NULL,
  image_url text,
  market_cap_rank integer,
  current_price_usd numeric,
  price_toman numeric,
  price_change_percentage_24h numeric,
  market_cap_usd numeric,
  total_volume_usd numeric,
  last_updated timestamptz,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.market_fx_rates (
  symbol text PRIMARY KEY,
  price_toman numeric NOT NULL CHECK (price_toman > 0),
  source text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  source_updated_at timestamptz,
  is_stale boolean NOT NULL DEFAULT true
);

CREATE TABLE public.admin_market_listings (
  coingecko_id text PRIMARY KEY REFERENCES public.crypto_assets(coingecko_id) ON DELETE RESTRICT,
  added_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.demo_trading_pairs (
  pair_symbol text PRIMARY KEY CHECK (pair_symbol ~ '^[A-Z0-9]{2,15}USDT$'),
  base_coingecko_id text NOT NULL UNIQUE REFERENCES public.crypto_assets(coingecko_id),
  quote_asset text NOT NULL DEFAULT 'USDT' CHECK (quote_asset = 'USDT'),
  is_enabled boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.market_prices (
  symbol text PRIMARY KEY,
  price numeric NOT NULL CHECK (price > 0),
  source text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE private.crypto_assets_sync_requests (
  request_id bigint PRIMARY KEY,
  page_number integer NOT NULL CHECK (page_number > 0),
  queued_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE private.crypto_assets_sync_state (
  singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton),
  next_page integer NOT NULL DEFAULT 1,
  scan_complete boolean NOT NULL DEFAULT false,
  last_full_sync_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE private.market_price_sync_requests (
  request_id bigint PRIMARY KEY,
  queued_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE net._http_response (
  id bigint PRIMARY KEY,
  status_code integer,
  content text,
  timed_out boolean,
  error_msg text
);

-- The recovered admin-listing trigger is retained: normal admission is guarded,
-- but refresh_crypto_assets() updates crypto_assets.symbol outside this trigger.
CREATE OR REPLACE FUNCTION private.enforce_unique_admin_market_listing_symbol()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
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

-- Local replacement for pg_net: the real functions only enqueue a synthetic
-- id. This prevents any external HTTP request during the regression.
CREATE FUNCTION net.http_get(url text, timeout_milliseconds integer)
RETURNS bigint
LANGUAGE sql
AS $function$
  SELECT 990002::bigint;
$function$;

INSERT INTO private.crypto_assets_sync_state(singleton,next_page,scan_complete)
VALUES (true,1,false);

INSERT INTO public.crypto_assets(coingecko_id,symbol,name,current_price_usd,total_volume_usd)
VALUES
  ('digiarz-refresh-fixture-a','AAA','Fixture Asset A',10,1000000),
  ('digiarz-refresh-fixture-b','BBB','Fixture Asset B',20,1000000);

INSERT INTO public.admin_market_listings(coingecko_id)
VALUES
  ('digiarz-refresh-fixture-a'),
  ('digiarz-refresh-fixture-b');

INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id)
VALUES
  ('AAAUSDT','digiarz-refresh-fixture-a'),
  ('BBBUSDT','digiarz-refresh-fixture-b');

-- Queue a synthetic CoinGecko markets page that renames B from BBB to AAA.
INSERT INTO net._http_response(id,status_code,content,timed_out,error_msg)
VALUES (
  990001,
  200,
  jsonb_build_array(jsonb_build_object(
    'id','digiarz-refresh-fixture-b',
    'symbol','aaa',
    'name','Fixture Asset B',
    'current_price',20,
    'market_cap_rank',2,
    'market_cap',2000000,
    'total_volume',1000000,
    'price_change_percentage_24h',1.25,
    'last_updated','2026-12-01T00:00:00Z'
  ))::text,
  false,
  NULL
);

INSERT INTO private.crypto_assets_sync_requests(request_id,page_number)
VALUES (990001,1);

-- Execute the actual recovered catalog refresh function.
\i supabase/tests/fixtures/recovered_catalog_refresh_functions_2026-12-01.sql
SELECT public.refresh_crypto_assets();

DO $$
DECLARE
  v_symbol text;
  v_mapping_count integer;
BEGIN
  SELECT symbol INTO v_symbol
  FROM public.crypto_assets
  WHERE coingecko_id='digiarz-refresh-fixture-b';

  IF v_symbol <> 'AAA' THEN
    RAISE EXCEPTION 'Recovered refresh_crypto_assets did not apply the catalog ticker rename: %',v_symbol;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.demo_trading_pairs
    WHERE pair_symbol='BBBUSDT'
      AND base_coingecko_id='digiarz-refresh-fixture-b'
  ) THEN
    RAISE EXCEPTION 'Expected legacy BBBUSDT pair to remain attached to canonical B';
  END IF;

  SELECT count(*) INTO v_mapping_count
  FROM (
    SELECT dp.pair_symbol AS symbol,dp.base_coingecko_id AS coingecko_id
    FROM public.demo_trading_pairs dp
    WHERE dp.is_enabled IS TRUE
    UNION
    SELECT upper(ca.symbol)||'USDT',ca.coingecko_id
    FROM public.admin_market_listings l
    JOIN public.crypto_assets ca ON ca.coingecko_id=l.coingecko_id
    WHERE ca.is_active IS TRUE
  ) mappings
  WHERE symbol='AAAUSDT';

  IF v_mapping_count <> 2 THEN
    RAISE EXCEPTION 'Expected two canonical assets to target AAAUSDT after refresh; got %',v_mapping_count;
  END IF;
END;
$$;

-- Queue a synthetic simple/price response for both canonical ids.
INSERT INTO net._http_response(id,status_code,content,timed_out,error_msg)
VALUES (
  990003,
  200,
  jsonb_build_object(
    'digiarz-refresh-fixture-a',jsonb_build_object('usd',10),
    'digiarz-refresh-fixture-b',jsonb_build_object('usd',20)
  )::text,
  false,
  NULL
);

INSERT INTO private.market_price_sync_requests(request_id)
VALUES (990003);

-- Execute the actual recovered price refresh function. Its net.http_get call
-- is intercepted by the local stub above and cannot reach the network.
SELECT public.refresh_market_prices();

DO $$
DECLARE
  v_price_count integer;
  v_price numeric;
BEGIN
  SELECT count(*),max(price)
  INTO v_price_count,v_price
  FROM public.market_prices
  WHERE symbol='AAAUSDT';

  IF v_price_count <> 1 OR v_price NOT IN (10,20) THEN
    RAISE EXCEPTION
      'Expected one symbol-keyed AAAUSDT row after two canonical writes; count %, price %',
      v_price_count,v_price;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM private.market_price_sync_requests
    WHERE request_id=990002
  ) THEN
    RAISE EXCEPTION 'Expected local HTTP stub request id to be queued';
  END IF;
END;
$$;

DO $$
BEGIN
  RAISE NOTICE
    'PASS: actual recovered refresh functions reproduce catalog ticker drift and symbol-keyed price aliasing with local HTTP stub only';
END;
$$;
