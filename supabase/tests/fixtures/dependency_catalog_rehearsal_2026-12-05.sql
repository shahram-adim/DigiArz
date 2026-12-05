-- Synthetic-only rehearsal of the 2026-12-05 live dependency catalog observations.
-- No Production data, secrets, network calls, or extension installation.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role; END IF;
END
$roles$;

CREATE SCHEMA private;
CREATE SCHEMA net;
GRANT USAGE ON SCHEMA private TO authenticated;

CREATE TABLE public.crypto_assets (
  coingecko_id text PRIMARY KEY,
  symbol text,
  name text,
  is_active boolean
);
ALTER TABLE public.crypto_assets ENABLE ROW LEVEL SECURITY;
CREATE POLICY crypto_assets_public_read ON public.crypto_assets
  FOR SELECT TO anon, authenticated USING (true);
GRANT SELECT ON public.crypto_assets TO anon, authenticated;
GRANT ALL ON public.crypto_assets TO service_role;

CREATE TABLE public.admin_market_listings (
  coingecko_id text PRIMARY KEY,
  added_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.admin_market_listings ENABLE ROW LEVEL SECURITY;
CREATE POLICY admin_market_listings_public_read ON public.admin_market_listings
  FOR SELECT TO anon, authenticated USING (true);
GRANT SELECT ON public.admin_market_listings TO anon, authenticated;
GRANT ALL ON public.admin_market_listings TO service_role;

CREATE TABLE private.market_price_sync_requests (
  request_id bigint NOT NULL,
  queued_at timestamptz NOT NULL DEFAULT now(),
  provider text NOT NULL DEFAULT 'CoinGecko'
);

CREATE TABLE private.digiarz_pg_net_queue_backup_20261121 (LIKE private.market_price_sync_requests);
CREATE TABLE private.digiarz_pg_net_response_backup_20261121 (response_id bigint);
-- Intentionally mirror the observed Production RLS-disabled state in this disposable fixture.
-- The verifier must assert effective API-role isolation, not bless disabled RLS as ideal.
