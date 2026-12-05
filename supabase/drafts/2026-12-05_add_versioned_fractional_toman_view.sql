-- Additive compatibility path: exact, freshness-gated USD-to-Toman fallback.
-- Only explicitly CoinGecko-ID-mapped enabled demo pairs and active admin listings
-- are eligible. Conflicting ticker mappings are excluded rather than guessed.
-- Legacy public.market_prices_with_toman remains unchanged.
-- Draft-only candidate. Do not apply to Production without explicit owner approval.

BEGIN;

CREATE VIEW public.market_prices_with_toman_exact
WITH (security_invoker = true)
AS
WITH mapped AS (
  SELECT dp.base_coingecko_id AS coingecko_id,
         dp.pair_symbol AS market_symbol
  FROM public.demo_trading_pairs dp
  WHERE dp.is_enabled IS TRUE
    AND dp.base_coingecko_id IS NOT NULL

  UNION

  SELECT ca.coingecko_id,
         pg_catalog.upper(ca.symbol) || 'USDT' AS market_symbol
  FROM public.admin_market_listings l
  JOIN public.crypto_assets ca ON ca.coingecko_id = l.coingecko_id
  WHERE ca.is_active IS TRUE
),
unambiguous AS (
  SELECT market_symbol,
         pg_catalog.min(coingecko_id) AS coingecko_id
  FROM mapped
  WHERE market_symbol IS NOT NULL
    AND coingecko_id IS NOT NULL
  GROUP BY market_symbol
  HAVING pg_catalog.count(DISTINCT coingecko_id) = 1
)
SELECT
  u.coingecko_id,
  p.symbol,
  p.price AS price_usd,
  (p.price * fx.price_toman) AS price_toman_exact,
  fx.price_toman AS usd_rate_toman,
  p.source,
  p.updated_at,
  fx.updated_at AS fx_updated_at,
  fx.is_stale AS fx_is_stale
FROM unambiguous u
JOIN public.market_prices p ON p.symbol = u.market_symbol
CROSS JOIN public.market_fx_rates fx
WHERE fx.symbol = 'USD_IRT'::text
  AND fx.is_stale IS FALSE
  AND fx.updated_at >= pg_catalog.now() - INTERVAL '30 minutes'
  AND p.price > 0
  AND p.updated_at >= pg_catalog.now() - INTERVAL '15 minutes';

ALTER VIEW public.market_prices_with_toman_exact OWNER TO postgres;
GRANT SELECT ON public.market_prices_with_toman_exact TO anon, authenticated, service_role;

COMMIT;
