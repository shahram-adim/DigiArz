-- DRAFT ONLY: do not apply to Supabase Production without explicit owner approval.
-- Separates last executed trade freshness from live order-book quote freshness.
-- Existing price_toman and fetched_at retain their current meaning: last traded price/time.

alter table public.market_toman_prices
  add column if not exists trade_status text not null default 'last_trade_available',
  add column if not exists last_trade_at timestamptz,
  add column if not exists quote_fetched_at timestamptz;

-- Keep this draft safe to re-run: add the named check only when absent
-- on this exact table. Do not silently replace an existing constraint.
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

-- Backfill only the semantic timestamp from the existing trade-price fetch time.
-- This does not alter any price, quote, balance, order, or history row.
update public.market_toman_prices
set last_trade_at = fetched_at
where last_trade_at is null
  and trade_status = 'last_trade_available';

-- Future quote-only refreshes must update bid_toman, ask_toman,
-- quote_fetched_at and trade_status='no_recent_trade' only.
-- They MUST NOT update price_toman, fetched_at, last_trade_at, or price history.
-- A successful last-trade refresh may update price_toman, fetched_at,
-- last_trade_at, quote fields, quote_fetched_at and trade_status='last_trade_available'.
