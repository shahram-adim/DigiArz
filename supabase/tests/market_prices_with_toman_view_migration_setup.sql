-- Disposable fixture for the USD-derived Toman fallback view migration.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role; END IF;
END
$roles$;

CREATE TABLE public.market_prices (
  symbol text PRIMARY KEY,
  price numeric(38,18) NOT NULL,
  source text,
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.market_fx_rates (
  symbol text PRIMARY KEY,
  price_toman numeric(30,10) NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  is_stale boolean NOT NULL DEFAULT false
);
INSERT INTO public.market_prices(symbol,price,source)
VALUES ('MICROUSDT',0.000000000000000001,'fixture');
INSERT INTO public.market_fx_rates(symbol,price_toman,is_stale)
VALUES ('USD_IRT',1000000000,false);

-- Model the exposed-table access contract used by security-invoker views.
ALTER TABLE public.market_prices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.market_fx_rates ENABLE ROW LEVEL SECURITY;
CREATE POLICY market_prices_public_read ON public.market_prices
  FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY market_fx_rates_public_read ON public.market_fx_rates
  FOR SELECT TO anon, authenticated USING (true);
GRANT SELECT ON public.market_prices, public.market_fx_rates TO anon, authenticated, service_role;

CREATE VIEW public.market_prices_with_toman
WITH (security_invoker=true) AS
SELECT p.symbol,p.price AS price_usd,
       round(p.price * fx.price_toman,0) AS price_toman,
       fx.price_toman AS usd_rate_toman,p.source,p.updated_at,
       fx.updated_at AS fx_updated_at,fx.is_stale AS fx_is_stale
FROM public.market_prices p CROSS JOIN public.market_fx_rates fx
WHERE fx.symbol='USD_IRT'::text;
ALTER VIEW public.market_prices_with_toman OWNER TO postgres;
GRANT SELECT ON public.market_prices_with_toman TO anon,authenticated,service_role;

-- Model an existing dependent consumer: CREATE OR REPLACE must keep it valid.
CREATE VIEW public.market_prices_with_toman_consumer AS
SELECT symbol, price_toman FROM public.market_prices_with_toman;
ALTER VIEW public.market_prices_with_toman_consumer OWNER TO postgres;
