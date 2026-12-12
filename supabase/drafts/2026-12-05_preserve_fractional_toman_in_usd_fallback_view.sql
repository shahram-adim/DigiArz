-- Preserve fractional Toman values in the USD-derived fallback view.
-- The previous round(..., 0) silently converted every sub-Toman result to zero.
-- CREATE OR REPLACE keeps the view identity, owner, grants, and dependent-object links.
-- This migration is staged on a Draft PR branch only; do not apply to Production
-- without explicit owner approval after external/dynamic consumer review.

BEGIN;

CREATE OR REPLACE VIEW public.market_prices_with_toman
WITH (security_invoker = true)
AS
SELECT
  p.symbol,
  p.price AS price_usd,
  (p.price * fx.price_toman) AS price_toman,
  fx.price_toman AS usd_rate_toman,
  p.source,
  p.updated_at,
  fx.updated_at AS fx_updated_at,
  fx.is_stale AS fx_is_stale
FROM public.market_prices p
CROSS JOIN public.market_fx_rates fx
WHERE fx.symbol = 'USD_IRT'::text;

COMMIT;
