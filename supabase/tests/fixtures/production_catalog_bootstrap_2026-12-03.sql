-- Generated schema-only bootstrap from archived Production catalog metadata.
-- SOURCE: Production catalog snapshot 2026-12-03; helper functions 2026-12-02.
-- Synthetic/disposable PostgreSQL 17 only. NEVER apply to Supabase Production.
-- Excludes source ownership/default privileges and exact ACL replay; reconcile separately.
-- No business rows copied. auth.users and crypto_assets are minimal external FK stubs.
DO $roles$ BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role; END IF;
END $roles$;
CREATE SCHEMA IF NOT EXISTS auth;
CREATE SCHEMA IF NOT EXISTS private;
CREATE TABLE auth.users(id uuid PRIMARY KEY);
CREATE TABLE public.crypto_assets(coingecko_id text PRIMARY KEY);
CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT NULLIF(current_setting('request.jwt.claim.sub',true),'')::uuid $$;

-- public.profiles
CREATE TABLE public.profiles (
  "id" uuid NOT NULL,
  "email" text,
  "created_at" timestamp with time zone DEFAULT now(),
  "is_active" boolean NOT NULL DEFAULT true,
  "deactivated_at" timestamp with time zone,
  CONSTRAINT "profiles_id_fkey" FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT "profiles_pkey" PRIMARY KEY (id)
);

-- public.orders
CREATE TABLE public.orders (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_id" uuid NOT NULL,
  "symbol" text NOT NULL,
  "side" text NOT NULL,
  "order_type" text NOT NULL DEFAULT 'market'::text,
  "amount" numeric(24,8) NOT NULL,
  "price" numeric(24,8),
  "status" text NOT NULL DEFAULT 'pending'::text,
  "created_at" timestamp with time zone DEFAULT now(),
  "filled_amount" numeric NOT NULL DEFAULT 0,
  "remaining_amount" numeric NOT NULL,
  CONSTRAINT "orders_amount_accounting_chk" CHECK ((filled_amount + remaining_amount) = amount),
  CONSTRAINT "orders_amount_positive" CHECK (amount > 0::numeric),
  CONSTRAINT "orders_filled_amount_range_chk" CHECK (filled_amount >= 0::numeric AND filled_amount <= amount),
  CONSTRAINT "orders_id_user_id_unique" UNIQUE (id, user_id),
  CONSTRAINT "orders_limit_price_required_chk" CHECK (order_type <> 'limit'::text OR price IS NOT NULL),
  CONSTRAINT "orders_pkey" PRIMARY KEY (id),
  CONSTRAINT "orders_price_positive" CHECK (price IS NULL OR price > 0::numeric),
  CONSTRAINT "orders_remaining_amount_range_chk" CHECK (remaining_amount >= 0::numeric AND remaining_amount <= amount),
  CONSTRAINT "orders_side_check" CHECK (side = ANY (ARRAY['buy'::text, 'sell'::text])),
  CONSTRAINT "orders_status_valid" CHECK (status = ANY (ARRAY['pending'::text, 'partially_filled'::text, 'triggered'::text, 'filled'::text, 'cancelled'::text, 'rejected'::text])),
  CONSTRAINT "orders_type_valid" CHECK (order_type = ANY (ARRAY['market'::text, 'limit'::text, 'conditional'::text])),
  CONSTRAINT "orders_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- public.wallets
CREATE TABLE public.wallets (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_id" uuid NOT NULL,
  "balance_usdt" numeric(24,8) NOT NULL DEFAULT 200,
  "balance_irr" numeric(24,0) NOT NULL DEFAULT 1000000000,
  "created_at" timestamp with time zone DEFAULT now(),
  CONSTRAINT "wallets_nonnegative_balance" CHECK (balance_usdt >= 0::numeric AND balance_irr >= 0::numeric),
  CONSTRAINT "wallets_pkey" PRIMARY KEY (id),
  CONSTRAINT "wallets_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT "wallets_user_id_key" UNIQUE (user_id)
);

-- public.asset_balances
CREATE TABLE public.asset_balances (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_id" uuid NOT NULL,
  "asset" text NOT NULL,
  "balance" numeric(28,8) NOT NULL DEFAULT 0,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "asset_balances_asset_upper" CHECK (asset = upper(asset)),
  CONSTRAINT "asset_balances_nonnegative" CHECK (balance >= 0::numeric),
  CONSTRAINT "asset_balances_pkey" PRIMARY KEY (id),
  CONSTRAINT "asset_balances_user_asset_unique" UNIQUE (user_id, asset),
  CONSTRAINT "asset_balances_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- public.trades
CREATE TABLE public.trades (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_id" uuid NOT NULL,
  "symbol" text NOT NULL,
  "side" text NOT NULL,
  "amount" numeric(24,8) NOT NULL,
  "price" numeric(24,8) NOT NULL,
  "created_at" timestamp with time zone DEFAULT now(),
  "order_id" uuid,
  CONSTRAINT "trades_amount_positive" CHECK (amount > 0::numeric),
  CONSTRAINT "trades_order_id_fk" FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL,
  CONSTRAINT "trades_pkey" PRIMARY KEY (id),
  CONSTRAINT "trades_price_positive" CHECK (price > 0::numeric),
  CONSTRAINT "trades_side_valid" CHECK (side = ANY (ARRAY['buy'::text, 'sell'::text])),
  CONSTRAINT "trades_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- public.transactions
CREATE TABLE public.transactions (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_id" uuid NOT NULL,
  "currency" text NOT NULL,
  "amount" numeric(24,8) NOT NULL,
  "transaction_type" text NOT NULL,
  "description" text,
  "created_at" timestamp with time zone DEFAULT now(),
  CONSTRAINT "transactions_amount_nonzero" CHECK (amount <> 0::numeric),
  CONSTRAINT "transactions_pkey" PRIMARY KEY (id),
  CONSTRAINT "transactions_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- public.order_reservations
CREATE TABLE public.order_reservations (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "order_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "asset" text NOT NULL,
  "reserved_amount" numeric NOT NULL,
  "released_amount" numeric NOT NULL DEFAULT 0,
  "status" text NOT NULL DEFAULT 'reserved'::text,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  "consumed_amount" numeric NOT NULL DEFAULT 0,
  CONSTRAINT "order_reservations_accounting_check" CHECK (consumed_amount >= 0::numeric AND (consumed_amount + released_amount) <= reserved_amount),
  CONSTRAINT "order_reservations_amount_check" CHECK (released_amount <= reserved_amount),
  CONSTRAINT "order_reservations_order_user_fk" FOREIGN KEY (order_id, user_id) REFERENCES orders(id, user_id) ON DELETE CASCADE,
  CONSTRAINT "order_reservations_pkey" PRIMARY KEY (id),
  CONSTRAINT "order_reservations_released_amount_check" CHECK (released_amount >= 0::numeric),
  CONSTRAINT "order_reservations_reserved_amount_check" CHECK (reserved_amount > 0::numeric),
  CONSTRAINT "order_reservations_status_check" CHECK (status = ANY (ARRAY['reserved'::text, 'released'::text, 'consumed'::text]))
);

-- public.conditional_orders
CREATE TABLE public.conditional_orders (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "order_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "symbol" text NOT NULL,
  "side" text NOT NULL DEFAULT 'sell'::text,
  "order_kind" text NOT NULL,
  "trigger_price" numeric NOT NULL,
  "amount" numeric NOT NULL,
  "status" text NOT NULL DEFAULT 'pending'::text,
  "execution_order_id" uuid,
  "executed_price" numeric,
  "attempt_count" integer NOT NULL DEFAULT 0,
  "last_error" text,
  "triggered_at" timestamp with time zone,
  "executed_at" timestamp with time zone,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  "limit_price" numeric,
  CONSTRAINT "conditional_orders_amount_check" CHECK (amount > 0::numeric),
  CONSTRAINT "conditional_orders_attempt_count_check" CHECK (attempt_count >= 0),
  CONSTRAINT "conditional_orders_executed_price_check" CHECK (executed_price IS NULL OR executed_price > 0::numeric),
  CONSTRAINT "conditional_orders_execution_order_id_fkey" FOREIGN KEY (execution_order_id) REFERENCES orders(id) ON DELETE SET NULL,
  CONSTRAINT "conditional_orders_order_id_fkey" FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
  CONSTRAINT "conditional_orders_order_id_key" UNIQUE (order_id),
  CONSTRAINT "conditional_orders_order_kind_check" CHECK (order_kind = ANY (ARRAY['take_profit'::text, 'stop_loss'::text, 'stop_limit'::text])),
  CONSTRAINT "conditional_orders_pkey" PRIMARY KEY (id),
  CONSTRAINT "conditional_orders_side_check" CHECK (side = ANY (ARRAY['buy'::text, 'sell'::text])),
  CONSTRAINT "conditional_orders_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'triggered'::text, 'filled'::text, 'cancelled'::text, 'rejected'::text])),
  CONSTRAINT "conditional_orders_stop_limit_fields_chk" CHECK (order_kind = 'stop_limit'::text AND limit_price IS NOT NULL AND limit_price > 0::numeric OR (order_kind = ANY (ARRAY['take_profit'::text, 'stop_loss'::text])) AND limit_price IS NULL),
  CONSTRAINT "conditional_orders_symbol_check" CHECK (symbol ~ '^[A-Z0-9]{2,15}USDT$'::text),
  CONSTRAINT "conditional_orders_trigger_price_check" CHECK (trigger_price > 0::numeric),
  CONSTRAINT "conditional_orders_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- public.demo_trading_pairs
CREATE TABLE public.demo_trading_pairs (
  "pair_symbol" text NOT NULL,
  "base_coingecko_id" text NOT NULL,
  "quote_asset" text NOT NULL DEFAULT 'USDT'::text,
  "is_enabled" boolean NOT NULL DEFAULT true,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "demo_trading_pairs_base_coingecko_id_fkey" FOREIGN KEY (base_coingecko_id) REFERENCES crypto_assets(coingecko_id),
  CONSTRAINT "demo_trading_pairs_pkey" PRIMARY KEY (pair_symbol),
  CONSTRAINT "demo_trading_pairs_quote_check" CHECK (quote_asset = 'USDT'::text),
  CONSTRAINT "demo_trading_pairs_symbol_format" CHECK (pair_symbol ~ '^[A-Z0-9]{2,15}USDT$'::text),
  CONSTRAINT "demo_trading_pairs_unique_base" UNIQUE (base_coingecko_id)
);

-- public.market_prices
CREATE TABLE public.market_prices (
  "symbol" text NOT NULL,
  "price" numeric(38,18) NOT NULL,
  "source" text NOT NULL,
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "market_prices_pkey" PRIMARY KEY (symbol),
  CONSTRAINT "market_prices_price_check" CHECK (price > 0::numeric)
);

-- public.demo_trading_fees
CREATE TABLE public.demo_trading_fees (
  "quote_asset" text NOT NULL,
  "maker_fee_rate" numeric(10,8) NOT NULL,
  "taker_fee_rate" numeric(10,8) NOT NULL,
  "is_enabled" boolean NOT NULL DEFAULT true,
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "demo_trading_fees_maker_fee_rate_check" CHECK (maker_fee_rate >= 0::numeric AND maker_fee_rate <= 0.05),
  CONSTRAINT "demo_trading_fees_pkey" PRIMARY KEY (quote_asset),
  CONSTRAINT "demo_trading_fees_quote_asset_check" CHECK (quote_asset ~ '^[A-Z0-9]{2,12}$'::text),
  CONSTRAINT "demo_trading_fees_taker_fee_rate_check" CHECK (taker_fee_rate >= 0::numeric AND taker_fee_rate <= 0.05)
);
CREATE INDEX orders_limit_active_created_at_idx ON public.orders USING btree (created_at) WHERE ((order_type = 'limit'::text) AND (status = ANY (ARRAY['pending'::text, 'partially_filled'::text])));
CREATE INDEX trades_order_id_created_at_idx ON public.trades USING btree (order_id, created_at);
CREATE UNIQUE INDEX order_reservations_order_unique ON public.order_reservations USING btree (order_id);
CREATE INDEX order_reservations_user_status_idx ON public.order_reservations USING btree (user_id, status);
CREATE INDEX conditional_orders_execution_order_id_idx ON public.conditional_orders USING btree (execution_order_id);
CREATE INDEX conditional_orders_pending_created_idx ON public.conditional_orders USING btree (created_at) WHERE (status = 'pending'::text);
CREATE INDEX conditional_orders_stop_limit_pending_idx ON public.conditional_orders USING btree (created_at) WHERE ((order_kind = 'stop_limit'::text) AND (status = 'pending'::text));
CREATE INDEX conditional_orders_user_status_created_idx ON public.conditional_orders USING btree (user_id, status, created_at DESC);

-- Captured helper function definitions (historical catalog snapshots).
-- Exact live helper-function snapshot captured from Supabase catalog SELECT on 2026-12-02.
-- Archival/test fixture only. NEVER apply this file to Production.
-- All three functions are SECURITY DEFINER with an empty search_path.

CREATE OR REPLACE FUNCTION public.current_account_is_active()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  select coalesce((
    select p.is_active
    from public.profiles p
    where p.id = auth.uid()
  ), false);
$function$;

CREATE OR REPLACE FUNCTION public.get_demo_trading_fee_rate(p_quote_asset text, p_liquidity_type text)
RETURNS numeric
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_rate numeric;
BEGIN
    IF p_liquidity_type NOT IN ('maker', 'taker') THEN
        RAISE EXCEPTION 'Invalid liquidity type';
    END IF;

    SELECT CASE WHEN p_liquidity_type = 'maker'
                THEN f.maker_fee_rate ELSE f.taker_fee_rate END
      INTO v_rate
      FROM public.demo_trading_fees AS f
     WHERE f.quote_asset = upper(btrim(p_quote_asset))
       AND f.is_enabled IS TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Trading fee is not configured for quote asset %', p_quote_asset;
    END IF;

    RETURN v_rate;
END;
$function$;

CREATE OR REPLACE FUNCTION private.guard_active_account_writes()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
  v_active boolean;
begin
  select p.is_active into v_active
  from public.profiles p
  where p.id = new.user_id
  for share;

  if coalesce(v_active, false) is not true then
    raise exception 'Account is inactive; reactivate the account before trading';
  end if;

  return new;
end;
$function$;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "View own profile" ON public.profiles FOR SELECT TO PUBLIC USING ((auth.uid() = id));
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY "View own orders" ON public.orders FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));
CREATE TRIGGER guard_active_account_orders BEFORE INSERT ON orders FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
ALTER TABLE public.wallets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "View own wallet" ON public.wallets FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));
ALTER TABLE public.asset_balances ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view own asset balances" ON public.asset_balances FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));
ALTER TABLE public.trades ENABLE ROW LEVEL SECURITY;
CREATE POLICY "View own trades" ON public.trades FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));
CREATE TRIGGER guard_active_account_trades BEFORE INSERT ON trades FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "View own transactions" ON public.transactions FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));
CREATE TRIGGER guard_active_account_transactions BEFORE INSERT ON transactions FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
ALTER TABLE public.order_reservations ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view own order reservations" ON public.order_reservations FOR SELECT TO "authenticated" USING ((auth.uid() = user_id));
ALTER TABLE public.conditional_orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY "conditional_orders_select_own" ON public.conditional_orders FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id));
ALTER TABLE public.demo_trading_pairs ENABLE ROW LEVEL SECURITY;
CREATE POLICY "demo_trading_pairs_public_read" ON public.demo_trading_pairs FOR SELECT TO "anon", "authenticated" USING (true);
ALTER TABLE public.market_prices ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Authenticated users can view market prices" ON public.market_prices FOR SELECT TO "authenticated" USING (true);
CREATE POLICY "market_prices_anon_public_read" ON public.market_prices FOR SELECT TO "anon" USING (true);
ALTER TABLE public.demo_trading_fees ENABLE ROW LEVEL SECURITY;

-- ACL strings are retained in the source JSON manifest; they are intentionally
-- not replayed here because owners/default privileges and Supabase role context
-- require separate reconciliation before a source-faithful permissions test.
