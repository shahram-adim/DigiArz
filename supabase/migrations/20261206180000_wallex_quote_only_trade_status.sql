-- Separates last executed trade price observations from live order-book quote freshness.
-- fetched_at is the time DigiArz observed the price; it is NOT the exchange execution time.
-- last_trade_at remains NULL unless the provider supplies an authoritative trade timestamp.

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
      check (trade_status in ('last_trade_available', 'no_recent_trade')) not valid;
  end if;
end
$$;
