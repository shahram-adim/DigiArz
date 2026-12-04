-- Disposable PostgreSQL CI fixture only. Never run against Production.
CREATE SCHEMA IF NOT EXISTS auth;
CREATE SCHEMA IF NOT EXISTS private;
GRANT USAGE ON SCHEMA private TO authenticated;
DO $roles$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN; END IF;
END
$roles$;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE SET search_path TO '' AS $f$ SELECT nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $f$;
CREATE TABLE public.profiles(id uuid PRIMARY KEY,is_active boolean NOT NULL);
CREATE FUNCTION public.current_account_is_active() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $f$
  SELECT coalesce((SELECT p.is_active FROM public.profiles p WHERE p.id=auth.uid()),false);
$f$;
CREATE TABLE public.orders(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL,symbol text NOT NULL,side text NOT NULL,order_type text NOT NULL,amount numeric(34,18) NOT NULL,price numeric(34,18) NOT NULL,filled_amount numeric(34,18) NOT NULL,remaining_amount numeric(34,18) NOT NULL,status text NOT NULL,created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.demo_trading_pairs(pair_symbol text PRIMARY KEY,quote_asset text NOT NULL,is_enabled boolean NOT NULL);
CREATE TABLE public.market_prices(symbol text PRIMARY KEY,price numeric(38,18) NOT NULL,updated_at timestamptz NOT NULL);
CREATE TABLE public.order_reservations(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),order_id uuid NOT NULL UNIQUE,user_id uuid NOT NULL,asset text NOT NULL,reserved_amount numeric(38,18) NOT NULL,consumed_amount numeric(38,18) NOT NULL,released_amount numeric(38,18) NOT NULL,status text NOT NULL,updated_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.wallets(user_id uuid PRIMARY KEY,balance_usdt numeric(24,8) NOT NULL DEFAULT 200);
CREATE TABLE public.asset_balances(user_id uuid NOT NULL,asset text NOT NULL,balance numeric(38,18) NOT NULL,updated_at timestamptz NOT NULL DEFAULT now(),PRIMARY KEY(user_id,asset));
CREATE TABLE public.trades(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,order_id uuid NOT NULL,user_id uuid NOT NULL,symbol text NOT NULL,side text NOT NULL,amount numeric(34,18) NOT NULL,price numeric(34,18) NOT NULL);
-- Exact Production active-account guard for order/trade inserts.
CREATE FUNCTION private.guard_active_account_writes()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_active boolean;
BEGIN
  SELECT p.is_active INTO v_active
  FROM public.profiles p
  WHERE p.id = new.user_id
  FOR SHARE;
  IF coalesce(v_active,false) IS NOT TRUE THEN
    RAISE EXCEPTION 'Account is inactive; reactivate the account before trading';
  END IF;
  RETURN new;
END;
$function$;
REVOKE ALL ON FUNCTION private.guard_active_account_writes() FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER guard_active_account_orders BEFORE INSERT ON public.orders
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
CREATE TRIGGER guard_active_account_trades BEFORE INSERT ON public.trades
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
-- Exact private refresh-request queue security shape: RLS enabled, no policies,
-- no client-role table grants, and only the Production primary key.
CREATE TABLE private.market_price_sync_requests(
  request_id bigint PRIMARY KEY,
  queued_at timestamptz NOT NULL DEFAULT now(),
  provider text NOT NULL DEFAULT 'CoinGecko'
);
ALTER TABLE private.market_price_sync_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE private.market_price_sync_requests FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public.transactions(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,user_id uuid NOT NULL,currency text NOT NULL,amount numeric(24,8) NOT NULL,transaction_type text NOT NULL,description text NOT NULL);
CREATE TABLE public.conditional_orders(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),order_id uuid NOT NULL,user_id uuid NOT NULL,symbol text NOT NULL,side text NOT NULL,order_kind text NOT NULL,trigger_price numeric(34,18) NOT NULL,limit_price numeric(34,18),amount numeric(34,18) NOT NULL,status text NOT NULL DEFAULT 'pending',execution_order_id uuid,attempt_count integer NOT NULL DEFAULT 0,last_error text,created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),triggered_at timestamptz,executed_at timestamptz,executed_price numeric(34,18));
CREATE FUNCTION public.get_demo_trading_fee_rate(p_quote text,p_kind text) RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path TO '' AS $f$ SELECT 0.001::numeric $f$;
