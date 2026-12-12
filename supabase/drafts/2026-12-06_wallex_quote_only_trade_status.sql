-- DRAFT ONLY: do not apply to Supabase Production without explicit owner approval.
-- Separates last executed trade price observations from live order-book quote freshness.
-- fetched_at is the time DigiArz observed the price; it is NOT the exchange execution time.
-- last_trade_at remains NULL unless the provider supplies an authoritative trade timestamp.

alter table public.market_toman_prices
  add column if not exists trade_status text not null default 'unknown',
  add column if not exists last_trade_at timestamptz,
  add column if not exists quote_fetched_at timestamptz;

-- Existing installations may already have the older two-value constraint under
-- this exact name. Replace it explicitly so 'unknown' is accepted everywhere.
alter table public.market_toman_prices
  alter column trade_status set default 'unknown',
  drop constraint if exists market_toman_prices_trade_status_check;

alter table public.market_toman_prices
  add constraint market_toman_prices_trade_status_check
  check (trade_status in ('last_trade_available', 'no_recent_trade', 'unknown')) not valid;

-- The live read-only audit found every existing last_trade_at exactly equal to
-- fetched_at. Those values are observation timestamps, not verified execution times.
-- Clear only that exact synthetic pattern; preserve any distinct provider timestamp.
update public.market_toman_prices
set last_trade_at = null
where last_trade_at is not null
  and last_trade_at = fetched_at;

-- Quote-only updates must change bid_toman, ask_toman, quote_fetched_at and trade_status only.
-- They MUST NOT update price_toman, fetched_at, last_trade_at, or price history.
-- A successful last-trade refresh may update price_toman, fetched_at,
-- last_trade_at (only when authoritative), quote fields, quote_fetched_at and trade_status.
