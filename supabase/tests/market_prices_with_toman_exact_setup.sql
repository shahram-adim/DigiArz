-- Disposable PostgreSQL fixtures for the exact, freshness-gated demo-pair fallback view.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role; END IF;
END
$roles$;

CREATE TABLE public.demo_trading_pairs (
  id bigint GENERATED ALWAYS AS IDENTITY,
  pair_symbol text NOT NULL,
  base_coingecko_id text NOT NULL,
  is_enabled boolean NOT NULL
);
CREATE TABLE public.market_prices (
  symbol text PRIMARY KEY,
  price numeric(38,18) NOT NULL,
  source text NOT NULL,
  updated_at timestamptz NOT NULL
);
CREATE TABLE public.market_fx_rates (
  symbol text PRIMARY KEY,
  price_toman numeric(30,10) NOT NULL,
  updated_at timestamptz NOT NULL,
  is_stale boolean NOT NULL
);

INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,is_enabled) VALUES
  ('MICROUSDT','micro-coin',true),
  ('STALEUSDUSDT','stale-usd-coin',true),
  ('AMBIGUSDT','ambiguous-a',true),
  ('AMBIGUSDT','ambiguous-b',true),
  ('DISABLEDUSDT','disabled-coin',false),
  ('ZEROUSDT','zero-coin',true);

INSERT INTO public.market_prices(symbol,price,source,updated_at) VALUES
  ('MICROUSDT',0.000000000000000001,'CoinGecko',now()),
  ('STALEUSDUSDT',1,'CoinGecko',now()-interval '16 minutes'),
  ('AMBIGUSDT',1,'CoinGecko',now()),
  ('DISABLEDUSDT',1,'CoinGecko',now()),
  ('ZEROUSDT',0,'CoinGecko',now());

INSERT INTO public.market_fx_rates(symbol,price_toman,updated_at,is_stale)
VALUES ('USD_IRT',1000000000,now(),false);

ALTER TABLE public.demo_trading_pairs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.market_prices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.market_fx_rates ENABLE ROW LEVEL SECURITY;
CREATE POLICY demo_pairs_read ON public.demo_trading_pairs FOR SELECT TO anon,authenticated USING (true);
CREATE POLICY market_prices_read ON public.market_prices FOR SELECT TO anon,authenticated USING (true);
CREATE POLICY market_fx_read ON public.market_fx_rates FOR SELECT TO anon,authenticated USING (true);
GRANT SELECT ON public.demo_trading_pairs,public.market_prices,public.market_fx_rates TO anon,authenticated,service_role;
