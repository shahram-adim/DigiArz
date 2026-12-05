-- Additive compatibility path: preserve the legacy whole-Toman view unchanged.
-- Consumers opt in to this separately named view when fractional precision is required.
-- Draft-only candidate. Do not apply to Production without explicit owner approval.

BEGIN;

CREATE VIEW public.market_prices_with_toman_exact
WITH (security_invoker = true)
AS
SELECT
  p.symbol,
  p.price AS price_usd,
  (p.price * fx.price_toman) AS price_toman_exact,
  fx.price_toman AS usd_rate_toman,
  p.source,
  p.updated_at,
  fx.updated_at AS fx_updated_at,
  fx.is_stale AS fx_is_stale
FROM public.market_prices p
CROSS JOIN public.market_fx_rates fx
WHERE fx.symbol = 'USD_IRT'::text;

ALTER VIEW public.market_prices_with_toman_exact OWNER TO postgres;
GRANT SELECT ON public.market_prices_with_toman_exact TO anon, authenticated, service_role;

COMMIT;
