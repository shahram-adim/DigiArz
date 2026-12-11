-- Recovered verbatim from Production supabase_migrations.schema_migrations.statements.
-- Evidence: read-only Supabase query for version 20261206171426 on 2026-12-11.
-- This is the deployed ledger statement, not an independently verified original
-- workstation/CI source artifact. Do not replay or mark applied from this file.

alter table public.market_toman_prices
  add column if not exists trade_status text not null default 'unknown',
  add column if not exists last_trade_at timestamptz,
  add column if not exists quote_fetched_at timestamptz;

alter table public.market_toman_prices
  alter column trade_status set default 'unknown',
  drop constraint if exists market_toman_prices_trade_status_check;

alter table public.market_toman_prices
  add constraint market_toman_prices_trade_status_check
  check (trade_status in ('last_trade_available', 'no_recent_trade', 'unknown')) not valid;

update public.market_toman_prices
set last_trade_at = null
where last_trade_at is not null
  and last_trade_at = fetched_at;
