-- Synthetic-only, source-catalog-shaped dependency closure for PostgreSQL 17.
-- Captured from DigiArz Production catalog on 2026-12-05; no business rows.
-- pg_net is represented by inert local stubs: no extension install, no sockets, no HTTP.
-- This fixture is NOT a deployable schema or a substitute for a Supabase schema-only dump.

DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='supabase_admin') THEN CREATE ROLE supabase_admin; END IF;
END
$roles$;

CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE SCHEMA net;
CREATE TABLE auth.users(id uuid PRIMARY KEY);
CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE
AS $$ SELECT NULLIF(current_setting('request.jwt.claim.sub',true),'')::uuid $$;

-- Mirror the observed Production schema-level default ACLs for postgres/public.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  GRANT ALL ON TABLES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  GRANT ALL ON SEQUENCES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  GRANT EXECUTE ON FUNCTIONS TO anon, authenticated, service_role;

-- public.crypto_assets: exact current Production columns, key, indexes, RLS and ACL.
CREATE TABLE public.crypto_assets (
  coingecko_id text NOT NULL,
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
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT crypto_assets_pkey PRIMARY KEY (coingecko_id)
);
CREATE INDEX crypto_assets_market_cap_idx ON public.crypto_assets (market_cap_usd DESC);
CREATE INDEX crypto_assets_name_idx ON public.crypto_assets (lower(name));
CREATE INDEX crypto_assets_rank_idx ON public.crypto_assets (market_cap_rank);
CREATE INDEX crypto_assets_symbol_idx ON public.crypto_assets (lower(symbol));
CREATE INDEX crypto_assets_upper_symbol_active_idx ON public.crypto_assets (upper(symbol)) WHERE is_active IS TRUE;
ALTER TABLE public.crypto_assets ENABLE ROW LEVEL SECURITY;
CREATE POLICY crypto_assets_public_read ON public.crypto_assets
  FOR SELECT TO anon, authenticated USING (true);
REVOKE ALL ON public.crypto_assets FROM anon, authenticated;
GRANT SELECT ON public.crypto_assets TO anon, authenticated;
GRANT ALL ON public.crypto_assets TO service_role;

-- Minimum related pair table needed by the captured curated-listing trigger.
CREATE TABLE public.demo_trading_pairs (
  pair_symbol text PRIMARY KEY,
  base_coingecko_id text NOT NULL
);

-- public.admin_market_listings: current catalog grants differ from early migration.
CREATE TABLE public.admin_market_listings (
  coingecko_id text NOT NULL,
  added_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT admin_market_listings_pkey PRIMARY KEY (coingecko_id),
  CONSTRAINT admin_market_listings_added_by_fkey
    FOREIGN KEY (added_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT admin_market_listings_coingecko_id_fkey
    FOREIGN KEY (coingecko_id) REFERENCES public.crypto_assets(coingecko_id) ON DELETE RESTRICT
);
CREATE INDEX admin_market_listings_added_by_idx
  ON public.admin_market_listings (added_by) WHERE added_by IS NOT NULL;
ALTER TABLE public.admin_market_listings ENABLE ROW LEVEL SECURITY;
CREATE POLICY admin_market_listings_public_read ON public.admin_market_listings
  FOR SELECT TO anon, authenticated USING (true);
REVOKE ALL ON public.admin_market_listings FROM anon, authenticated;
GRANT ALL ON public.admin_market_listings TO service_role;

CREATE OR REPLACE FUNCTION private.enforce_unique_admin_market_listing_symbol()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
DECLARE v_symbol text;
BEGIN
  SELECT ca.symbol INTO v_symbol FROM public.crypto_assets ca
  WHERE ca.coingecko_id = NEW.coingecko_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Curated asset does not exist'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.admin_market_listings l
    JOIN public.crypto_assets other ON other.coingecko_id=l.coingecko_id
    WHERE l.coingecko_id<>NEW.coingecko_id
      AND pg_catalog.upper(other.symbol)=pg_catalog.upper(v_symbol)
  ) THEN RAISE EXCEPTION 'Another curated asset already uses this ticker'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.demo_trading_pairs dp
    WHERE dp.pair_symbol=pg_catalog.upper(v_symbol)||'USDT'
      AND dp.base_coingecko_id<>NEW.coingecko_id
  ) THEN RAISE EXCEPTION 'Ticker conflicts with an existing demo trading pair'; END IF;
  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION private.enforce_unique_admin_market_listing_symbol()
  FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER admin_market_listing_unique_ticker
BEFORE INSERT OR UPDATE OF coingecko_id ON public.admin_market_listings
FOR EACH ROW EXECUTE FUNCTION private.enforce_unique_admin_market_listing_symbol();

-- private.market_price_sync_requests: complete current catalog definition.
CREATE TABLE private.market_price_sync_requests (
  request_id bigint NOT NULL,
  queued_at timestamptz NOT NULL DEFAULT now(),
  provider text NOT NULL DEFAULT 'CoinGecko',
  CONSTRAINT market_price_sync_requests_pkey PRIMARY KEY (request_id)
);
ALTER TABLE private.market_price_sync_requests ENABLE ROW LEVEL SECURITY;
GRANT USAGE ON SCHEMA private TO authenticated;

-- Two retained pg_net backup relations: exact observed columns; intentionally RLS-off.
CREATE DOMAIN net.http_method AS text;
CREATE TABLE private.digiarz_pg_net_queue_backup_20261121 (
  captured_at timestamptz,
  id bigint,
  method net.http_method,
  url text,
  headers jsonb,
  body bytea,
  timeout_milliseconds integer
);
CREATE TABLE private.digiarz_pg_net_response_backup_20261121 (
  captured_at timestamptz,
  id bigint,
  status_code integer,
  content_type text,
  headers jsonb,
  content text,
  timed_out boolean,
  error_msg text,
  created timestamptz
);
-- Keep the backup relations RLS-disabled to reproduce the catalog finding.
-- Their API-role isolation is enforced by current schema/table ACLs, not RLS.

-- Inert pg_net API shape. No HTTP implementation and no external network access.
GRANT USAGE ON SCHEMA net TO PUBLIC;
CREATE SEQUENCE net.http_request_queue_id_seq;
CREATE TABLE net.http_request_queue (
  id bigint NOT NULL DEFAULT nextval('net.http_request_queue_id_seq'::regclass),
  method net.http_method NOT NULL,
  url text NOT NULL,
  headers jsonb,
  body bytea,
  timeout_milliseconds integer NOT NULL
);
ALTER SEQUENCE net.http_request_queue_id_seq OWNER TO supabase_admin;
ALTER TABLE net.http_request_queue OWNER TO supabase_admin;
CREATE TABLE net._http_response (
  id bigint,
  status_code integer,
  content_type text,
  headers jsonb,
  content text,
  timed_out boolean,
  error_msg text,
  created timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE net._http_response OWNER TO supabase_admin;
CREATE INDEX _http_response_created_idx ON net._http_response(created);
GRANT ALL ON TABLE net.http_request_queue, net._http_response TO PUBLIC;
GRANT ALL ON SEQUENCE net.http_request_queue_id_seq TO PUBLIC;

CREATE TYPE net.http_response_result AS (
  status_code integer, headers jsonb, content text, timed_out boolean, error_msg text
);
CREATE FUNCTION net.http_get(url text, params jsonb DEFAULT '{}'::jsonb,
  headers jsonb DEFAULT '{}'::jsonb, timeout_milliseconds integer DEFAULT 5000)
RETURNS bigint LANGUAGE sql AS $$ SELECT NULL::bigint $$;
CREATE FUNCTION net.http_post(url text, body jsonb DEFAULT '{}'::jsonb,
  params jsonb DEFAULT '{}'::jsonb,
  headers jsonb DEFAULT '{"Content-Type":"application/json"}'::jsonb,
  timeout_milliseconds integer DEFAULT 5000)
RETURNS bigint LANGUAGE sql AS $$ SELECT NULL::bigint $$;
CREATE FUNCTION net.http_delete(url text, params jsonb DEFAULT '{}'::jsonb,
  headers jsonb DEFAULT '{}'::jsonb, timeout_milliseconds integer DEFAULT 5000,
  body jsonb DEFAULT NULL::jsonb)
RETURNS bigint LANGUAGE sql AS $$ SELECT NULL::bigint $$;
CREATE FUNCTION net.http_collect_response(request_id bigint, async boolean DEFAULT true)
RETURNS net.http_response_result LANGUAGE sql AS $$ SELECT NULL::net.http_response_result $$;
ALTER FUNCTION net.http_get(text,jsonb,jsonb,integer) OWNER TO supabase_admin;
ALTER FUNCTION net.http_post(text,jsonb,jsonb,jsonb,integer) OWNER TO supabase_admin;
ALTER FUNCTION net.http_delete(text,jsonb,jsonb,integer,jsonb) OWNER TO supabase_admin;
ALTER FUNCTION net.http_collect_response(bigint,boolean) OWNER TO supabase_admin;
GRANT EXECUTE ON FUNCTION net.http_get(text,jsonb,jsonb,integer),
  net.http_post(text,jsonb,jsonb,jsonb,integer),
  net.http_delete(text,jsonb,jsonb,integer,jsonb),
  net.http_collect_response(bigint,boolean) TO PUBLIC;
