-- Disposable combined canonical + legacy schema for a two-session escrow race.
-- canonical_demo_trading_v1_schema.sql has already created wallets, profiles,
-- canonical pairs/quotes, legacy order/reservation fixture tables and RPCs.
CREATE TABLE public.demo_trading_pairs(
  pair_symbol text PRIMARY KEY, quote_asset text NOT NULL, is_enabled boolean NOT NULL
);
CREATE TABLE public.market_prices(
  symbol text PRIMARY KEY, price numeric(38,18) NOT NULL, updated_at timestamptz NOT NULL
);
CREATE TABLE public.asset_balances(
  user_id uuid NOT NULL, asset text NOT NULL, balance numeric(38,18) NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(user_id,asset)
);
CREATE TABLE public.trades(
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id uuid NOT NULL,
  user_id uuid NOT NULL, symbol text NOT NULL, side text NOT NULL,
  amount numeric(34,18) NOT NULL, price numeric(34,18) NOT NULL
);
CREATE TABLE public.conditional_orders(
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), order_id uuid NOT NULL,
  user_id uuid NOT NULL, symbol text NOT NULL, side text NOT NULL,
  order_kind text NOT NULL, trigger_price numeric(34,18) NOT NULL,
  limit_price numeric(34,18), amount numeric(34,18) NOT NULL,
  status text NOT NULL DEFAULT 'pending', execution_order_id uuid,
  attempt_count integer NOT NULL DEFAULT 0, last_error text,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled)
VALUES('AEROUSDT','USDT',true);
INSERT INTO public.market_prices(symbol,price,updated_at)
VALUES('AEROUSDT',60,now());
\ir ../drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql
