DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
END $$;

CREATE TABLE public.market_prices (
  symbol text PRIMARY KEY,
  price numeric(28,8) NOT NULL,
  source text NOT NULL DEFAULT 'fixture',
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.market_fx_rates (
  symbol text PRIMARY KEY,
  price_toman numeric(30,8) NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  is_stale boolean NOT NULL DEFAULT false
);
INSERT INTO public.market_prices(symbol,price) VALUES ('TESTUSDT', 1.25000000);
INSERT INTO public.market_fx_rates(symbol,price_toman) VALUES ('USD_IRT', 100000.00000000);
