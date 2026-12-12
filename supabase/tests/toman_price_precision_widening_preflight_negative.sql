-- Disposable PostgreSQL negative fixture only.
UPDATE public.market_toman_prices SET price_toman = 1000000000000000000::numeric
WHERE asset_symbol='MAX';
