-- Disposable integration setup for shared legacy/canonical USDT escrow.
\ir exact_decimal_stop_limit_setup.sql
CREATE SCHEMA IF NOT EXISTS private;
CREATE TABLE public.canonical_order_reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  reserved_asset text NOT NULL,
  reserved_amount numeric NOT NULL,
  consumed_amount numeric NOT NULL DEFAULT 0,
  released_amount numeric NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'reserved'
);
\ir ../drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql
