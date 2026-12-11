-- Recovered verbatim from Production supabase_migrations.schema_migrations.statements.
-- Evidence: read-only Supabase query for version 20261206134632 on 2026-12-11.
-- This is the deployed ledger statement, not an independently verified original
-- workstation/CI source artifact. Do not replay or mark applied from this file.

-- Separates last executed trade freshness from live order-book quote freshness.
-- Existing price_toman and fetched_at retain their current meaning: last traded price/time.

alter table public.market_toman_prices
  add column if not exists trade_status text not null default 'last_trade_available',
  add column if not exists last_trade_at timestamptz,
  add column if not exists quote_fetched_at timestamptz;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'market_toman_prices_trade_status_check'
      and conrelid = 'public.market_toman_prices'::regclass
  ) then
    alter table public.market_toman_prices
      add constraint market_toman_prices_trade_status_check
      check (trade_status in ('last_trade_available', 'no_recent_trade'));
  end if;
end
$$;

update public.market_toman_prices
set last_trade_at = fetched_at
where last_trade_at is null
  and trade_status = 'last_trade_available';
