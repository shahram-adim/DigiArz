-- RECOVERED APPLIED SOURCE — DO NOT REPLAY.
-- Copied read-only from supabase_migrations.schema_migrations 20261115125926 (expand_market_price_precision_for_micro_assets).
-- Exact applied statement text; retained separately from supabase/migrations for reconciliation.


BEGIN;
DROP VIEW public.market_prices_with_toman;
ALTER TABLE public.market_prices
  ALTER COLUMN price TYPE numeric(38,18);
CREATE VIEW public.market_prices_with_toman
WITH (security_invoker = true)
AS
SELECT
  p.symbol,
  p.price AS price_usd,
  round((p.price * fx.price_toman), 0) AS price_toman,
  fx.price_toman AS usd_rate_toman,
  p.source,
  p.updated_at,
  fx.updated_at AS fx_updated_at,
  fx.is_stale AS fx_is_stale
FROM public.market_prices p
CROSS JOIN public.market_fx_rates fx
WHERE fx.symbol = 'USD_IRT'::text;
GRANT ALL ON public.market_prices_with_toman TO service_role;
GRANT SELECT ON public.market_prices_with_toman TO anon, authenticated;
COMMIT;
