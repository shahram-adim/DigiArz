-- Minimal dependency fixture for replaying the TP/SL migration in disposable CI PostgreSQL only.
CREATE SCHEMA auth;
CREATE SCHEMA cron;
DO $$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN; END IF;
END $$;
CREATE TABLE auth.users(id uuid PRIMARY KEY);
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE SET search_path TO '' AS $f$ SELECT nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $f$;
CREATE TABLE public.profiles(id uuid PRIMARY KEY,is_active boolean NOT NULL,deactivated_at timestamptz);
CREATE TABLE public.orders(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL, symbol text NOT NULL,
 side text NOT NULL, order_type text NOT NULL, amount numeric NOT NULL, price numeric NOT NULL,
 status text NOT NULL, filled_amount numeric NOT NULL DEFAULT 0, remaining_amount numeric NOT NULL DEFAULT 0,
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.order_reservations(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),order_id uuid NOT NULL,user_id uuid NOT NULL,
 asset text NOT NULL,reserved_amount numeric NOT NULL,consumed_amount numeric NOT NULL DEFAULT 0,
 released_amount numeric NOT NULL DEFAULT 0,status text NOT NULL,updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.demo_trading_pairs(pair_symbol text PRIMARY KEY,quote_asset text NOT NULL,is_enabled boolean NOT NULL);
CREATE TABLE public.market_prices(symbol text PRIMARY KEY,price numeric NOT NULL,updated_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.wallets(user_id uuid PRIMARY KEY,balance_usdt numeric NOT NULL DEFAULT 200);
CREATE TABLE public.asset_balances(user_id uuid NOT NULL,asset text NOT NULL,balance numeric NOT NULL,PRIMARY KEY(user_id,asset));
CREATE TABLE public.trades(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,order_id uuid NOT NULL,user_id uuid NOT NULL,symbol text NOT NULL,side text NOT NULL,amount numeric NOT NULL,price numeric NOT NULL);
CREATE FUNCTION public.current_account_is_active() RETURNS boolean LANGUAGE sql STABLE SET search_path TO '' AS $f$ SELECT EXISTS(SELECT 1 FROM public.profiles WHERE id=auth.uid() AND is_active) $f$;
CREATE FUNCTION cron.schedule(text,text,text) RETURNS bigint LANGUAGE sql AS $f$ SELECT 1::bigint $f$;
