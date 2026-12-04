-- Draft-only canonical pair schema prototype.
-- Apply ONLY to a disposable PostgreSQL 17 database. Never run on Production.
-- No RPCs, workers, migrations, triggers, or order-engine hooks are defined here.

CREATE TABLE public.canonical_demo_pairs (
  pair_id uuid PRIMARY KEY,
  base_coingecko_id text NOT NULL CHECK (length(trim(base_coingecko_id)) > 0),
  quote_asset text NOT NULL DEFAULT 'USDT' CHECK (quote_asset = 'USDT'),
  display_symbol text NOT NULL CHECK (length(trim(display_symbol)) > 0),
  is_enabled boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (base_coingecko_id, quote_asset),
  UNIQUE (pair_id, base_coingecko_id)
);

CREATE TABLE public.canonical_market_quotes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pair_id uuid NOT NULL,
  price numeric(50,24) NOT NULL CHECK (price > 0),
  provider text NOT NULL CHECK (length(trim(provider)) > 0),
  provider_asset_id text NOT NULL CHECK (length(trim(provider_asset_id)) > 0),
  observed_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (pair_id, provider_asset_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_market_quotes_pair_latest_idx
  ON public.canonical_market_quotes(pair_id, observed_at DESC, id DESC);

-- One shared USDT wallet per user. Do not create per-pair USDT balances.
CREATE TABLE public.canonical_demo_wallets (
  user_id uuid PRIMARY KEY,
  quote_asset text NOT NULL DEFAULT 'USDT' CHECK (quote_asset = 'USDT'),
  balance numeric(50,24) NOT NULL DEFAULT 0 CHECK (balance >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.canonical_asset_balances (
  user_id uuid NOT NULL,
  coingecko_id text NOT NULL CHECK (length(trim(coingecko_id)) > 0),
  balance numeric(50,24) NOT NULL DEFAULT 0 CHECK (balance >= 0),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, coingecko_id)
);

CREATE TABLE public.canonical_demo_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  display_symbol text,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  order_type text NOT NULL CHECK (order_type IN ('market','limit','conditional','stop_limit')),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  price numeric(50,24) CHECK (price IS NULL OR price > 0),
  filled_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (filled_amount >= 0),
  remaining_amount numeric(50,24) NOT NULL,
  status text NOT NULL CHECK (status IN ('pending','partially_filled','triggered','filled','cancelled','rejected','expired')),
  idempotency_key text NOT NULL CHECK (idempotency_key ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (filled_amount <= amount),
  CHECK (remaining_amount >= 0 AND remaining_amount = amount - filled_amount),
  UNIQUE (id, user_id),
  UNIQUE (id, user_id, pair_id),
  UNIQUE (id, user_id, pair_id, base_coingecko_id),
  UNIQUE (user_id, idempotency_key),
  FOREIGN KEY (pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_orders_owner_status_idx
  ON public.canonical_demo_orders(user_id, status, created_at DESC);

CREATE TABLE public.canonical_order_reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  purpose text NOT NULL CHECK (purpose IN ('order_funds','conditional_exit','stop_limit')),
  reserved_asset text NOT NULL CHECK (reserved_asset IN ('USDT','BASE')),
  reserved_coingecko_id text,
  reserved_amount numeric(50,24) NOT NULL CHECK (reserved_amount > 0),
  consumed_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (consumed_amount >= 0),
  released_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (released_amount >= 0),
  status text NOT NULL CHECK (status IN ('reserved','partially_consumed','consumed','released')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id) ON DELETE RESTRICT,
  CHECK (consumed_amount + released_amount <= reserved_amount),
  -- Reservation lifecycle status must agree with the exact remaining amount.
  CHECK (
    (status = 'reserved' AND consumed_amount = 0 AND released_amount = 0)
    OR (status = 'partially_consumed'
        AND consumed_amount + released_amount > 0
        AND consumed_amount + released_amount < reserved_amount)
    OR (status = 'consumed'
        AND consumed_amount = reserved_amount AND released_amount = 0)
    OR (status = 'released'
        AND consumed_amount + released_amount = reserved_amount
        AND released_amount > 0)
  ),
  CHECK ((reserved_asset = 'BASE' AND reserved_coingecko_id IS NOT NULL AND length(trim(reserved_coingecko_id)) > 0)
      OR (reserved_asset = 'USDT' AND reserved_coingecko_id IS NULL)),
  FOREIGN KEY (pair_id, reserved_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT,
  UNIQUE (order_id, purpose)
);
CREATE INDEX canonical_order_reservations_owner_status_idx
  ON public.canonical_order_reservations(user_id, status);

CREATE TABLE public.canonical_conditional_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  order_kind text NOT NULL CHECK (order_kind IN ('take_profit','stop_loss')),
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  status text NOT NULL CHECK (status IN ('pending','triggered','executed','cancelled','failed')),
  execution_order_id uuid,
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  executed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_stop_limit_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  limit_price numeric(50,24) NOT NULL CHECK (limit_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  child_order_id uuid UNIQUE,
  status text NOT NULL CHECK (status IN ('pending','child_pending','executed','cancelled','failed')),
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (parent_order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_demo_trades (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  display_symbol text,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  price numeric(50,24) NOT NULL CHECK (price > 0),
  fee numeric(50,24) NOT NULL DEFAULT 0 CHECK (fee >= 0),
  quote_amount numeric(50,24) NOT NULL CHECK (quote_amount > 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  UNIQUE (id, user_id),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

-- Append-only accounting evidence. Amount is signed; asset_key is USDT or a canonical asset ID.
CREATE TABLE public.canonical_demo_ledger_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  order_id uuid,
  trade_id uuid,
  asset_key text NOT NULL CHECK (length(trim(asset_key)) > 0),
  entry_type text NOT NULL CHECK (entry_type IN ('funding','reserve','release','consume','trade','fee','adjustment')),
  amount numeric(50,24) NOT NULL CHECK (amount <> 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id) REFERENCES public.canonical_demo_orders(id, user_id) ON DELETE RESTRICT,
  FOREIGN KEY (trade_id, user_id) REFERENCES public.canonical_demo_trades(id, user_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_ledger_owner_asset_idx
  ON public.canonical_demo_ledger_entries(user_id, asset_key, created_at, id);

-- Ledger rows are immutable accounting evidence: reject UPDATE, DELETE and TRUNCATE.
CREATE OR REPLACE FUNCTION public.canonical_reject_ledger_mutation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = pg_catalog, public
AS $ledger_immutable$
BEGIN
  RAISE EXCEPTION 'Canonical demo ledger is append-only; % is forbidden', TG_OP
    USING ERRCODE = '55000';
END;
$ledger_immutable$;

REVOKE ALL ON FUNCTION public.canonical_reject_ledger_mutation() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER canonical_demo_ledger_no_row_mutation
  BEFORE UPDATE OR DELETE ON public.canonical_demo_ledger_entries
  FOR EACH ROW EXECUTE FUNCTION public.canonical_reject_ledger_mutation();
CREATE TRIGGER canonical_demo_ledger_no_truncate
  BEFORE TRUNCATE ON public.canonical_demo_ledger_entries
  FOR EACH STATEMENT EXECUTE FUNCTION public.canonical_reject_ledger_mutation();

-- Parent/child linkage is constrained to the same owner and market.
ALTER TABLE public.canonical_conditional_orders
  ADD CONSTRAINT canonical_conditional_execution_order_fk
  FOREIGN KEY (execution_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;
ALTER TABLE public.canonical_stop_limit_orders
  ADD CONSTRAINT canonical_stop_limit_child_order_fk
  FOREIGN KEY (child_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;

-- RLS is enabled on every exposed relation. Pair and quote reads are public to authenticated users;
-- all user-owned financial rows are owner-scoped. No client-side write grants are made.
ALTER TABLE public.canonical_demo_pairs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_market_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_asset_balances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_order_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_conditional_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_stop_limit_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_trades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_ledger_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY canonical_pairs_authenticated_read ON public.canonical_demo_pairs
  FOR SELECT TO authenticated USING (true);
CREATE POLICY canonical_quotes_authenticated_read ON public.canonical_market_quotes
  FOR SELECT TO authenticated USING (true);

CREATE POLICY canonical_wallet_owner_read ON public.canonical_demo_wallets
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_balances_owner_read ON public.canonical_asset_balances
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_orders_owner_read ON public.canonical_demo_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_reservations_owner_read ON public.canonical_order_reservations
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_conditionals_owner_read ON public.canonical_conditional_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_stop_limits_owner_read ON public.canonical_stop_limit_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_trades_owner_read ON public.canonical_demo_trades
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_ledger_owner_read ON public.canonical_demo_ledger_entries
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON TABLE
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
FROM PUBLIC, anon, authenticated;

GRANT SELECT ON
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
TO authenticated;
),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (filled_amount <= amount),
  CHECK (remaining_amount >= 0 AND remaining_amount = amount - filled_amount),
  UNIQUE (id, user_id),
  UNIQUE (id, user_id, pair_id),
  UNIQUE (id, user_id, pair_id, base_coingecko_id),
  UNIQUE (user_id, idempotency_key),
  FOREIGN KEY (pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_orders_owner_status_idx
  ON public.canonical_demo_orders(user_id, status, created_at DESC);

CREATE TABLE public.canonical_order_reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  purpose text NOT NULL CHECK (purpose IN ('order_funds','conditional_exit','stop_limit')),
  reserved_asset text NOT NULL CHECK (reserved_asset IN ('USDT','BASE')),
  reserved_coingecko_id text,
  reserved_amount numeric(50,24) NOT NULL CHECK (reserved_amount > 0),
  consumed_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (consumed_amount >= 0),
  released_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (released_amount >= 0),
  status text NOT NULL CHECK (status IN ('reserved','partially_consumed','consumed','released')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id) ON DELETE RESTRICT,
  CHECK (consumed_amount + released_amount <= reserved_amount),
  -- Reservation lifecycle status must agree with the exact remaining amount.
  CHECK (
    (status = 'reserved' AND consumed_amount = 0 AND released_amount = 0)
    OR (status = 'partially_consumed'
        AND consumed_amount + released_amount > 0
        AND consumed_amount + released_amount < reserved_amount)
    OR (status = 'consumed'
        AND consumed_amount = reserved_amount AND released_amount = 0)
    OR (status = 'released'
        AND consumed_amount + released_amount = reserved_amount
        AND released_amount > 0)
  ),
  CHECK ((reserved_asset = 'BASE' AND reserved_coingecko_id IS NOT NULL AND length(trim(reserved_coingecko_id)) > 0)
      OR (reserved_asset = 'USDT' AND reserved_coingecko_id IS NULL)),
  FOREIGN KEY (pair_id, reserved_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT,
  UNIQUE (order_id, purpose)
);
CREATE INDEX canonical_order_reservations_owner_status_idx
  ON public.canonical_order_reservations(user_id, status);

CREATE TABLE public.canonical_conditional_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  order_kind text NOT NULL CHECK (order_kind IN ('take_profit','stop_loss')),
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  status text NOT NULL CHECK (status IN ('pending','triggered','executed','cancelled','failed')),
  execution_order_id uuid,
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  executed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_stop_limit_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  limit_price numeric(50,24) NOT NULL CHECK (limit_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  child_order_id uuid UNIQUE,
  status text NOT NULL CHECK (status IN ('pending','child_pending','executed','cancelled','failed')),
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (parent_order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_demo_trades (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  display_symbol text,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  price numeric(50,24) NOT NULL CHECK (price > 0),
  fee numeric(50,24) NOT NULL DEFAULT 0 CHECK (fee >= 0),
  quote_amount numeric(50,24) NOT NULL CHECK (quote_amount > 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  UNIQUE (id, user_id),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

-- Append-only accounting evidence. Amount is signed; asset_key is USDT or a canonical asset ID.
CREATE TABLE public.canonical_demo_ledger_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  order_id uuid,
  trade_id uuid,
  asset_key text NOT NULL CHECK (length(trim(asset_key)) > 0),
  entry_type text NOT NULL CHECK (entry_type IN ('funding','reserve','release','consume','trade','fee','adjustment')),
  amount numeric(50,24) NOT NULL CHECK (amount <> 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id) REFERENCES public.canonical_demo_orders(id, user_id) ON DELETE RESTRICT,
  FOREIGN KEY (trade_id, user_id) REFERENCES public.canonical_demo_trades(id, user_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_ledger_owner_asset_idx
  ON public.canonical_demo_ledger_entries(user_id, asset_key, created_at, id);

-- Ledger rows are immutable accounting evidence: reject UPDATE, DELETE and TRUNCATE.
CREATE OR REPLACE FUNCTION public.canonical_reject_ledger_mutation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = pg_catalog, public
AS $ledger_immutable$
BEGIN
  RAISE EXCEPTION 'Canonical demo ledger is append-only; % is forbidden', TG_OP
    USING ERRCODE = '55000';
END;
$ledger_immutable$;

REVOKE ALL ON FUNCTION public.canonical_reject_ledger_mutation() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER canonical_demo_ledger_no_row_mutation
  BEFORE UPDATE OR DELETE ON public.canonical_demo_ledger_entries
  FOR EACH ROW EXECUTE FUNCTION public.canonical_reject_ledger_mutation();
CREATE TRIGGER canonical_demo_ledger_no_truncate
  BEFORE TRUNCATE ON public.canonical_demo_ledger_entries
  FOR EACH STATEMENT EXECUTE FUNCTION public.canonical_reject_ledger_mutation();

-- Parent/child linkage is constrained to the same owner and market.
ALTER TABLE public.canonical_conditional_orders
  ADD CONSTRAINT canonical_conditional_execution_order_fk
  FOREIGN KEY (execution_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;
ALTER TABLE public.canonical_stop_limit_orders
  ADD CONSTRAINT canonical_stop_limit_child_order_fk
  FOREIGN KEY (child_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;

-- RLS is enabled on every exposed relation. Pair and quote reads are public to authenticated users;
-- all user-owned financial rows are owner-scoped. No client-side write grants are made.
ALTER TABLE public.canonical_demo_pairs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_market_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_asset_balances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_order_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_conditional_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_stop_limit_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_trades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_ledger_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY canonical_pairs_authenticated_read ON public.canonical_demo_pairs
  FOR SELECT TO authenticated USING (true);
CREATE POLICY canonical_quotes_authenticated_read ON public.canonical_market_quotes
  FOR SELECT TO authenticated USING (true);

CREATE POLICY canonical_wallet_owner_read ON public.canonical_demo_wallets
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_balances_owner_read ON public.canonical_asset_balances
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_orders_owner_read ON public.canonical_demo_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_reservations_owner_read ON public.canonical_order_reservations
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_conditionals_owner_read ON public.canonical_conditional_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_stop_limits_owner_read ON public.canonical_stop_limit_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_trades_owner_read ON public.canonical_demo_trades
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_ledger_owner_read ON public.canonical_demo_ledger_entries
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON TABLE
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
FROM PUBLIC, anon, authenticated;

GRANT SELECT ON
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
TO authenticated;
),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (filled_amount <= amount),
  CHECK (remaining_amount >= 0 AND remaining_amount = amount - filled_amount),
  UNIQUE (id, user_id),
  UNIQUE (id, user_id, pair_id),
  UNIQUE (id, user_id, pair_id, base_coingecko_id),
  UNIQUE (user_id, idempotency_key),
  FOREIGN KEY (pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_orders_owner_status_idx
  ON public.canonical_demo_orders(user_id, status, created_at DESC);

CREATE TABLE public.canonical_order_reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  purpose text NOT NULL CHECK (purpose IN ('order_funds','conditional_exit','stop_limit')),
  reserved_asset text NOT NULL CHECK (reserved_asset IN ('USDT','BASE')),
  reserved_coingecko_id text,
  reserved_amount numeric(50,24) NOT NULL CHECK (reserved_amount > 0),
  consumed_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (consumed_amount >= 0),
  released_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (released_amount >= 0),
  status text NOT NULL CHECK (status IN ('reserved','partially_consumed','consumed','released')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id) ON DELETE RESTRICT,
  CHECK (consumed_amount + released_amount <= reserved_amount),
  -- Reservation lifecycle status must agree with the exact remaining amount.
  CHECK (
    (status = 'reserved' AND consumed_amount = 0 AND released_amount = 0)
    OR (status = 'partially_consumed'
        AND consumed_amount + released_amount > 0
        AND consumed_amount + released_amount < reserved_amount)
    OR (status = 'consumed'
        AND consumed_amount = reserved_amount AND released_amount = 0)
    OR (status = 'released'
        AND consumed_amount + released_amount = reserved_amount
        AND released_amount > 0)
  ),
  CHECK ((reserved_asset = 'BASE' AND reserved_coingecko_id IS NOT NULL AND length(trim(reserved_coingecko_id)) > 0)
      OR (reserved_asset = 'USDT' AND reserved_coingecko_id IS NULL)),
  FOREIGN KEY (pair_id, reserved_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT,
  UNIQUE (order_id, purpose)
);
CREATE INDEX canonical_order_reservations_owner_status_idx
  ON public.canonical_order_reservations(user_id, status);

CREATE TABLE public.canonical_conditional_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  order_kind text NOT NULL CHECK (order_kind IN ('take_profit','stop_loss')),
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  status text NOT NULL CHECK (status IN ('pending','triggered','executed','cancelled','failed')),
  execution_order_id uuid,
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  executed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_stop_limit_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  limit_price numeric(50,24) NOT NULL CHECK (limit_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  child_order_id uuid UNIQUE,
  status text NOT NULL CHECK (status IN ('pending','child_pending','executed','cancelled','failed')),
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (parent_order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_demo_trades (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  display_symbol text,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  price numeric(50,24) NOT NULL CHECK (price > 0),
  fee numeric(50,24) NOT NULL DEFAULT 0 CHECK (fee >= 0),
  quote_amount numeric(50,24) NOT NULL CHECK (quote_amount > 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  UNIQUE (id, user_id),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

-- Append-only accounting evidence. Amount is signed; asset_key is USDT or a canonical asset ID.
CREATE TABLE public.canonical_demo_ledger_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  order_id uuid,
  trade_id uuid,
  asset_key text NOT NULL CHECK (length(trim(asset_key)) > 0),
  entry_type text NOT NULL CHECK (entry_type IN ('funding','reserve','release','consume','trade','fee','adjustment')),
  amount numeric(50,24) NOT NULL CHECK (amount <> 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id) REFERENCES public.canonical_demo_orders(id, user_id) ON DELETE RESTRICT,
  FOREIGN KEY (trade_id, user_id) REFERENCES public.canonical_demo_trades(id, user_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_ledger_owner_asset_idx
  ON public.canonical_demo_ledger_entries(user_id, asset_key, created_at, id);

-- Ledger rows are immutable accounting evidence: reject UPDATE, DELETE and TRUNCATE.
CREATE OR REPLACE FUNCTION public.canonical_reject_ledger_mutation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = pg_catalog, public
AS $ledger_immutable$
BEGIN
  RAISE EXCEPTION 'Canonical demo ledger is append-only; % is forbidden', TG_OP
    USING ERRCODE = '55000';
END;
$ledger_immutable$;

REVOKE ALL ON FUNCTION public.canonical_reject_ledger_mutation() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER canonical_demo_ledger_no_row_mutation
  BEFORE UPDATE OR DELETE ON public.canonical_demo_ledger_entries
  FOR EACH ROW EXECUTE FUNCTION public.canonical_reject_ledger_mutation();
CREATE TRIGGER canonical_demo_ledger_no_truncate
  BEFORE TRUNCATE ON public.canonical_demo_ledger_entries
  FOR EACH STATEMENT EXECUTE FUNCTION public.canonical_reject_ledger_mutation();

-- Parent/child linkage is constrained to the same owner and market.
ALTER TABLE public.canonical_conditional_orders
  ADD CONSTRAINT canonical_conditional_execution_order_fk
  FOREIGN KEY (execution_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;
ALTER TABLE public.canonical_stop_limit_orders
  ADD CONSTRAINT canonical_stop_limit_child_order_fk
  FOREIGN KEY (child_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;

-- RLS is enabled on every exposed relation. Pair and quote reads are public to authenticated users;
-- all user-owned financial rows are owner-scoped. No client-side write grants are made.
ALTER TABLE public.canonical_demo_pairs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_market_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_asset_balances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_order_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_conditional_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_stop_limit_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_trades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_ledger_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY canonical_pairs_authenticated_read ON public.canonical_demo_pairs
  FOR SELECT TO authenticated USING (true);
CREATE POLICY canonical_quotes_authenticated_read ON public.canonical_market_quotes
  FOR SELECT TO authenticated USING (true);

CREATE POLICY canonical_wallet_owner_read ON public.canonical_demo_wallets
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_balances_owner_read ON public.canonical_asset_balances
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_orders_owner_read ON public.canonical_demo_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_reservations_owner_read ON public.canonical_order_reservations
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_conditionals_owner_read ON public.canonical_conditional_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_stop_limits_owner_read ON public.canonical_stop_limit_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_trades_owner_read ON public.canonical_demo_trades
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_ledger_owner_read ON public.canonical_demo_ledger_entries
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON TABLE
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
FROM PUBLIC, anon, authenticated;

GRANT SELECT ON
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
TO authenticated;
),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (filled_amount <= amount),
  CHECK (remaining_amount >= 0 AND remaining_amount = amount - filled_amount),
  UNIQUE (id, user_id),
  UNIQUE (id, user_id, pair_id),
  UNIQUE (id, user_id, pair_id, base_coingecko_id),
  UNIQUE (user_id, idempotency_key),
  FOREIGN KEY (pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_orders_owner_status_idx
  ON public.canonical_demo_orders(user_id, status, created_at DESC);

CREATE TABLE public.canonical_order_reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  purpose text NOT NULL CHECK (purpose IN ('order_funds','conditional_exit','stop_limit')),
  reserved_asset text NOT NULL CHECK (reserved_asset IN ('USDT','BASE')),
  reserved_coingecko_id text,
  reserved_amount numeric(50,24) NOT NULL CHECK (reserved_amount > 0),
  consumed_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (consumed_amount >= 0),
  released_amount numeric(50,24) NOT NULL DEFAULT 0 CHECK (released_amount >= 0),
  status text NOT NULL CHECK (status IN ('reserved','partially_consumed','consumed','released')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id) ON DELETE RESTRICT,
  CHECK (consumed_amount + released_amount <= reserved_amount),
  -- Reservation lifecycle status must agree with the exact remaining amount.
  CHECK (
    (status = 'reserved' AND consumed_amount = 0 AND released_amount = 0)
    OR (status = 'partially_consumed'
        AND consumed_amount + released_amount > 0
        AND consumed_amount + released_amount < reserved_amount)
    OR (status = 'consumed'
        AND consumed_amount = reserved_amount AND released_amount = 0)
    OR (status = 'released'
        AND consumed_amount + released_amount = reserved_amount
        AND released_amount > 0)
  ),
  CHECK ((reserved_asset = 'BASE' AND reserved_coingecko_id IS NOT NULL AND length(trim(reserved_coingecko_id)) > 0)
      OR (reserved_asset = 'USDT' AND reserved_coingecko_id IS NULL)),
  FOREIGN KEY (pair_id, reserved_coingecko_id)
    REFERENCES public.canonical_demo_pairs(pair_id, base_coingecko_id) ON DELETE RESTRICT,
  UNIQUE (order_id, purpose)
);
CREATE INDEX canonical_order_reservations_owner_status_idx
  ON public.canonical_order_reservations(user_id, status);

CREATE TABLE public.canonical_conditional_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  order_kind text NOT NULL CHECK (order_kind IN ('take_profit','stop_loss')),
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  status text NOT NULL CHECK (status IN ('pending','triggered','executed','cancelled','failed')),
  execution_order_id uuid,
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  executed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_stop_limit_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  trigger_price numeric(50,24) NOT NULL CHECK (trigger_price > 0),
  limit_price numeric(50,24) NOT NULL CHECK (limit_price > 0),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  child_order_id uuid UNIQUE,
  status text NOT NULL CHECK (status IN ('pending','child_pending','executed','cancelled','failed')),
  attempt_count integer NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
  last_error text,
  triggered_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (parent_order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

CREATE TABLE public.canonical_demo_trades (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  display_symbol text,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  amount numeric(50,24) NOT NULL CHECK (amount > 0),
  price numeric(50,24) NOT NULL CHECK (price > 0),
  fee numeric(50,24) NOT NULL DEFAULT 0 CHECK (fee >= 0),
  quote_amount numeric(50,24) NOT NULL CHECK (quote_amount > 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  UNIQUE (id, user_id),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id)
    REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT
);

-- Append-only accounting evidence. Amount is signed; asset_key is USDT or a canonical asset ID.
CREATE TABLE public.canonical_demo_ledger_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  order_id uuid,
  trade_id uuid,
  asset_key text NOT NULL CHECK (length(trim(asset_key)) > 0),
  entry_type text NOT NULL CHECK (entry_type IN ('funding','reserve','release','consume','trade','fee','adjustment')),
  amount numeric(50,24) NOT NULL CHECK (amount <> 0),
  idempotency_key text NOT NULL UNIQUE CHECK (length(trim(idempotency_key)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (order_id, user_id) REFERENCES public.canonical_demo_orders(id, user_id) ON DELETE RESTRICT,
  FOREIGN KEY (trade_id, user_id) REFERENCES public.canonical_demo_trades(id, user_id) ON DELETE RESTRICT
);
CREATE INDEX canonical_demo_ledger_owner_asset_idx
  ON public.canonical_demo_ledger_entries(user_id, asset_key, created_at, id);

-- Ledger rows are immutable accounting evidence: reject UPDATE, DELETE and TRUNCATE.
CREATE OR REPLACE FUNCTION public.canonical_reject_ledger_mutation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = pg_catalog, public
AS $ledger_immutable$
BEGIN
  RAISE EXCEPTION 'Canonical demo ledger is append-only; % is forbidden', TG_OP
    USING ERRCODE = '55000';
END;
$ledger_immutable$;

REVOKE ALL ON FUNCTION public.canonical_reject_ledger_mutation() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER canonical_demo_ledger_no_row_mutation
  BEFORE UPDATE OR DELETE ON public.canonical_demo_ledger_entries
  FOR EACH ROW EXECUTE FUNCTION public.canonical_reject_ledger_mutation();
CREATE TRIGGER canonical_demo_ledger_no_truncate
  BEFORE TRUNCATE ON public.canonical_demo_ledger_entries
  FOR EACH STATEMENT EXECUTE FUNCTION public.canonical_reject_ledger_mutation();

-- Parent/child linkage is constrained to the same owner and market.
ALTER TABLE public.canonical_conditional_orders
  ADD CONSTRAINT canonical_conditional_execution_order_fk
  FOREIGN KEY (execution_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;
ALTER TABLE public.canonical_stop_limit_orders
  ADD CONSTRAINT canonical_stop_limit_child_order_fk
  FOREIGN KEY (child_order_id, user_id, pair_id, base_coingecko_id)
  REFERENCES public.canonical_demo_orders(id, user_id, pair_id, base_coingecko_id) ON DELETE RESTRICT;

-- RLS is enabled on every exposed relation. Pair and quote reads are public to authenticated users;
-- all user-owned financial rows are owner-scoped. No client-side write grants are made.
ALTER TABLE public.canonical_demo_pairs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_market_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_asset_balances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_order_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_conditional_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_stop_limit_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_trades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.canonical_demo_ledger_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY canonical_pairs_authenticated_read ON public.canonical_demo_pairs
  FOR SELECT TO authenticated USING (true);
CREATE POLICY canonical_quotes_authenticated_read ON public.canonical_market_quotes
  FOR SELECT TO authenticated USING (true);

CREATE POLICY canonical_wallet_owner_read ON public.canonical_demo_wallets
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_balances_owner_read ON public.canonical_asset_balances
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_orders_owner_read ON public.canonical_demo_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_reservations_owner_read ON public.canonical_order_reservations
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_conditionals_owner_read ON public.canonical_conditional_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_stop_limits_owner_read ON public.canonical_stop_limit_orders
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_trades_owner_read ON public.canonical_demo_trades
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY canonical_ledger_owner_read ON public.canonical_demo_ledger_entries
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON TABLE
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
FROM PUBLIC, anon, authenticated;

GRANT SELECT ON
  public.canonical_demo_pairs,
  public.canonical_market_quotes,
  public.canonical_demo_wallets,
  public.canonical_asset_balances,
  public.canonical_demo_orders,
  public.canonical_order_reservations,
  public.canonical_conditional_orders,
  public.canonical_stop_limit_orders,
  public.canonical_demo_trades,
  public.canonical_demo_ledger_entries
TO authenticated;
