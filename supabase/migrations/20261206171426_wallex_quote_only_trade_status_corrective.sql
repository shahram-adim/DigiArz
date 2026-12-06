-- Corrective follow-up to the already-recorded wallex_quote_only_trade_status migration.
-- fetched_at is the time DigiArz observed the price; it is NOT the exchange execution time.
-- last_trade_at remains NULL unless the provider supplies an authoritative trade timestamp.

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

-- Clear only timestamps that exactly duplicate the observation timestamp.
update public.market_toman_prices
set last_trade_at = null
where last_trade_at is not null
  and last_trade_at = fetched_at;
