-- Minimal schema-faithful subset recovered read-only from DigiArz-Recovery-Test.
-- PostgreSQL 17; test fixture only, no Production DDL.
CREATE TABLE public.crypto_assets (coingecko_id text PRIMARY KEY);

CREATE TABLE public.profiles (
  id uuid NOT NULL,
  email text,
  created_at timestamp with time zone DEFAULT now(),
  is_active boolean DEFAULT true NOT NULL,
  deactivated_at timestamp with time zone,
  CONSTRAINT profiles_pkey PRIMARY KEY (id)
);

CREATE TABLE public.wallets (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  balance_usdt numeric(24,8) DEFAULT 200 NOT NULL,
  balance_irr numeric(24,0) DEFAULT 1000000000 NOT NULL,
  created_at timestamp with time zone DEFAULT now(),
  CONSTRAINT wallets_nonnegative_balance CHECK (((balance_usdt >= (0)::numeric) AND (balance_irr >= (0)::numeric))),
  CONSTRAINT wallets_pkey PRIMARY KEY (id),
  CONSTRAINT wallets_user_id_key UNIQUE (user_id)
);

CREATE TABLE public.asset_balances (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  asset text NOT NULL,
  balance numeric(28,8) DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT asset_balances_asset_upper CHECK ((asset = upper(asset))),
  CONSTRAINT asset_balances_nonnegative CHECK ((balance >= (0)::numeric)),
  CONSTRAINT asset_balances_pkey PRIMARY KEY (id),
  CONSTRAINT asset_balances_user_asset_unique UNIQUE (user_id, asset)
);

CREATE TABLE public.market_prices (
  symbol text NOT NULL,
  price numeric(38,18) NOT NULL,
  source text NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT market_prices_pkey PRIMARY KEY (symbol),
  CONSTRAINT market_prices_price_check CHECK ((price > (0)::numeric))
);

CREATE TABLE public.demo_trading_fees (
  quote_asset text NOT NULL,
  maker_fee_rate numeric(10,8) NOT NULL,
  taker_fee_rate numeric(10,8) NOT NULL,
  is_enabled boolean DEFAULT true NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT demo_trading_fees_maker_fee_rate_check CHECK (((maker_fee_rate >= (0)::numeric) AND (maker_fee_rate <= 0.05))),
  CONSTRAINT demo_trading_fees_pkey PRIMARY KEY (quote_asset),
  CONSTRAINT demo_trading_fees_quote_asset_check CHECK ((quote_asset ~ '^[A-Z0-9]{2,12}$'::text)),
  CONSTRAINT demo_trading_fees_taker_fee_rate_check CHECK (((taker_fee_rate >= (0)::numeric) AND (taker_fee_rate <= 0.05)))
);

CREATE TABLE public.demo_trading_pairs (
  pair_symbol text NOT NULL,
  base_coingecko_id text NOT NULL,
  quote_asset text DEFAULT 'USDT'::text NOT NULL,
  is_enabled boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT demo_trading_pairs_base_coingecko_id_fkey FOREIGN KEY (base_coingecko_id) REFERENCES crypto_assets(coingecko_id),
  CONSTRAINT demo_trading_pairs_pkey PRIMARY KEY (pair_symbol),
  CONSTRAINT demo_trading_pairs_quote_check CHECK ((quote_asset = 'USDT'::text)),
  CONSTRAINT demo_trading_pairs_symbol_format CHECK ((pair_symbol ~ '^[A-Z0-9]{2,15}USDT$'::text)),
  CONSTRAINT demo_trading_pairs_unique_base UNIQUE (base_coingecko_id)
);

CREATE TABLE public.orders (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  symbol text NOT NULL,
  side text NOT NULL,
  order_type text DEFAULT 'market'::text NOT NULL,
  amount numeric(24,8) NOT NULL,
  price numeric(24,8),
  status text DEFAULT 'pending'::text NOT NULL,
  created_at timestamp with time zone DEFAULT now(),
  filled_amount numeric DEFAULT 0 NOT NULL,
  remaining_amount numeric NOT NULL,
  CONSTRAINT orders_amount_accounting_chk CHECK (((filled_amount + remaining_amount) = amount)),
  CONSTRAINT orders_amount_positive CHECK ((amount > (0)::numeric)),
  CONSTRAINT orders_filled_amount_range_chk CHECK (((filled_amount >= (0)::numeric) AND (filled_amount <= amount))),
  CONSTRAINT orders_id_user_id_unique UNIQUE (id, user_id),
  CONSTRAINT orders_limit_price_required_chk CHECK (((order_type <> 'limit'::text) OR (price IS NOT NULL))),
  CONSTRAINT orders_pkey PRIMARY KEY (id),
  CONSTRAINT orders_price_positive CHECK (((price IS NULL) OR (price > (0)::numeric))),
  CONSTRAINT orders_remaining_amount_range_chk CHECK (((remaining_amount >= (0)::numeric) AND (remaining_amount <= amount))),
  CONSTRAINT orders_side_check CHECK ((side = ANY (ARRAY['buy'::text, 'sell'::text]))),
  CONSTRAINT orders_status_valid CHECK ((status = ANY (ARRAY['pending'::text, 'partially_filled'::text, 'triggered'::text, 'filled'::text, 'cancelled'::text, 'rejected'::text]))),
  CONSTRAINT orders_type_valid CHECK ((order_type = ANY (ARRAY['market'::text, 'limit'::text, 'conditional'::text])))
);

CREATE TABLE public.order_reservations (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  asset text NOT NULL,
  reserved_amount numeric NOT NULL,
  released_amount numeric DEFAULT 0 NOT NULL,
  status text DEFAULT 'reserved'::text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  consumed_amount numeric DEFAULT 0 NOT NULL,
  CONSTRAINT order_reservations_accounting_check CHECK (((consumed_amount >= (0)::numeric) AND ((consumed_amount + released_amount) <= reserved_amount))),
  CONSTRAINT order_reservations_amount_check CHECK ((released_amount <= reserved_amount)),
  CONSTRAINT order_reservations_order_user_fk FOREIGN KEY (order_id, user_id) REFERENCES orders(id, user_id) ON DELETE CASCADE,
  CONSTRAINT order_reservations_pkey PRIMARY KEY (id),
  CONSTRAINT order_reservations_released_amount_check CHECK ((released_amount >= (0)::numeric)),
  CONSTRAINT order_reservations_reserved_amount_check CHECK ((reserved_amount > (0)::numeric)),
  CONSTRAINT order_reservations_status_check CHECK ((status = ANY (ARRAY['reserved'::text, 'released'::text, 'consumed'::text])))
);

CREATE TABLE public.trades (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  symbol text NOT NULL,
  side text NOT NULL,
  amount numeric(24,8) NOT NULL,
  price numeric(24,8) NOT NULL,
  created_at timestamp with time zone DEFAULT now(),
  order_id uuid,
  CONSTRAINT trades_amount_positive CHECK ((amount > (0)::numeric)),
  CONSTRAINT trades_order_id_fk FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL,
  CONSTRAINT trades_pkey PRIMARY KEY (id),
  CONSTRAINT trades_price_positive CHECK ((price > (0)::numeric)),
  CONSTRAINT trades_side_valid CHECK ((side = ANY (ARRAY['buy'::text, 'sell'::text])))
);

CREATE TABLE public.transactions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  currency text NOT NULL,
  amount numeric(24,8) NOT NULL,
  transaction_type text NOT NULL,
  description text,
  created_at timestamp with time zone DEFAULT now(),
  CONSTRAINT transactions_amount_nonzero CHECK ((amount <> (0)::numeric)),
  CONSTRAINT transactions_pkey PRIMARY KEY (id)
);

CREATE TABLE public.conditional_orders (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  symbol text NOT NULL,
  side text DEFAULT 'sell'::text NOT NULL,
  order_kind text NOT NULL,
  trigger_price numeric NOT NULL,
  amount numeric NOT NULL,
  status text DEFAULT 'pending'::text NOT NULL,
  execution_order_id uuid,
  executed_price numeric,
  attempt_count integer DEFAULT 0 NOT NULL,
  last_error text,
  triggered_at timestamp with time zone,
  executed_at timestamp with time zone,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  limit_price numeric,
  CONSTRAINT conditional_orders_amount_check CHECK ((amount > (0)::numeric)),
  CONSTRAINT conditional_orders_attempt_count_check CHECK ((attempt_count >= 0)),
  CONSTRAINT conditional_orders_executed_price_check CHECK (((executed_price IS NULL) OR (executed_price > (0)::numeric))),
  CONSTRAINT conditional_orders_execution_order_id_fkey FOREIGN KEY (execution_order_id) REFERENCES orders(id) ON DELETE SET NULL,
  CONSTRAINT conditional_orders_order_id_fkey FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
  CONSTRAINT conditional_orders_order_id_key UNIQUE (order_id),
  CONSTRAINT conditional_orders_order_kind_check CHECK ((order_kind = ANY (ARRAY['take_profit'::text, 'stop_loss'::text, 'stop_limit'::text]))),
  CONSTRAINT conditional_orders_pkey PRIMARY KEY (id),
  CONSTRAINT conditional_orders_side_check CHECK ((side = ANY (ARRAY['buy'::text, 'sell'::text]))),
  CONSTRAINT conditional_orders_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'triggered'::text, 'filled'::text, 'cancelled'::text, 'rejected'::text]))),
  CONSTRAINT conditional_orders_stop_limit_fields_chk CHECK ((((order_kind = 'stop_limit'::text) AND (limit_price IS NOT NULL) AND (limit_price > (0)::numeric)) OR ((order_kind = ANY (ARRAY['take_profit'::text, 'stop_loss'::text])) AND (limit_price IS NULL)))),
  CONSTRAINT conditional_orders_symbol_check CHECK ((symbol ~ '^[A-Z0-9]{2,15}USDT$'::text)),
  CONSTRAINT conditional_orders_trigger_price_check CHECK ((trigger_price > (0)::numeric))
);

CREATE UNIQUE INDEX order_reservations_order_unique ON public.order_reservations USING btree (order_id);

CREATE INDEX conditional_orders_user_status_created_idx ON public.conditional_orders USING btree (user_id, status, created_at DESC);

CREATE INDEX conditional_orders_stop_limit_pending_idx ON public.conditional_orders USING btree (created_at) WHERE ((order_kind = 'stop_limit'::text) AND (status = 'pending'::text));

CREATE INDEX trades_order_id_created_at_idx ON public.trades USING btree (order_id, created_at);

CREATE INDEX orders_limit_active_created_at_idx ON public.orders USING btree (created_at) WHERE ((order_type = 'limit'::text) AND (status = ANY (ARRAY['pending'::text, 'partially_filled'::text])));

CREATE INDEX conditional_orders_execution_order_id_idx ON public.conditional_orders USING btree (execution_order_id);

CREATE INDEX conditional_orders_pending_created_idx ON public.conditional_orders USING btree (created_at) WHERE (status = 'pending'::text);

CREATE INDEX order_reservations_user_status_idx ON public.order_reservations USING btree (user_id, status);