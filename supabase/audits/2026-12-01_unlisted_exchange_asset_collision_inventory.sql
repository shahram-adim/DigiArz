-- Read-only inventory of active, matched exchange assets that are not yet curated.
-- Purpose: identify canonical CoinGecko IDs whose ticker is shared by multiple
-- crypto_assets rows, before attempting any catalog admission.
-- Safe to run against Production: SELECT only; no function calls or writes.

WITH candidate_ids AS (
  SELECT DISTINCT o.coingecko_id
  FROM public.exchange_asset_observations o
  JOIN public.crypto_assets ca ON ca.coingecko_id = o.coingecko_id
  LEFT JOIN public.admin_market_listings l ON l.coingecko_id = o.coingecko_id
  WHERE o.exchange IN ('bit24', 'kifpool', 'tabdeal')
    AND o.is_active IS TRUE
    AND o.match_status = 'matched'
    AND l.coingecko_id IS NULL
),
candidate_assets AS (
  SELECT ca.coingecko_id, upper(ca.symbol) AS ticker, ca.symbol, ca.name
  FROM candidate_ids c
  JOIN public.crypto_assets ca ON ca.coingecko_id = c.coingecko_id
),
ticker_owners AS (
  SELECT
    upper(ca.symbol) AS ticker,
    count(DISTINCT ca.coingecko_id) AS canonical_asset_count,
    array_agg(DISTINCT ca.coingecko_id) AS canonical_asset_ids,
    array_agg(DISTINCT ca.name) AS canonical_asset_names
  FROM public.crypto_assets ca
  GROUP BY upper(ca.symbol)
),
observation_summary AS (
  SELECT
    o.coingecko_id,
    count(*) AS active_matched_observation_count,
    count(DISTINCT o.exchange) AS active_exchange_count,
    array_agg(DISTINCT o.exchange) AS exchanges,
    array_agg(DISTINCT o.market_symbol) AS market_symbols,
    max(o.last_seen_at) AS last_seen_at
  FROM public.exchange_asset_observations o
  WHERE o.exchange IN ('bit24', 'kifpool', 'tabdeal')
    AND o.is_active IS TRUE
    AND o.match_status = 'matched'
  GROUP BY o.coingecko_id
),
listed_ticker_owners AS (
  SELECT
    upper(ca.symbol) AS ticker,
    count(DISTINCT l.coingecko_id) AS curated_owner_count,
    array_agg(DISTINCT l.coingecko_id) AS curated_asset_ids
  FROM public.admin_market_listings l
  JOIN public.crypto_assets ca ON ca.coingecko_id = l.coingecko_id
  GROUP BY upper(ca.symbol)
),
pair_owners AS (
  SELECT
    dp.base_coingecko_id AS coingecko_id,
    array_agg(DISTINCT dp.pair_symbol) AS pair_symbols,
    bool_or(dp.is_enabled IS TRUE) AS has_enabled_pair
  FROM public.demo_trading_pairs dp
  GROUP BY dp.base_coingecko_id
)
SELECT
  c.coingecko_id,
  c.ticker,
  c.name,
  t.canonical_asset_count,
  t.canonical_asset_ids,
  t.canonical_asset_names,
  coalesce(lt.curated_owner_count, 0) AS curated_owner_count,
  lt.curated_asset_ids,
  coalesce(os.active_matched_observation_count, 0) AS observation_count,
  coalesce(os.active_exchange_count, 0) AS exchange_count,
  os.exchanges,
  os.market_symbols,
  os.last_seen_at,
  po.pair_symbols,
  coalesce(po.has_enabled_pair, false) AS has_enabled_pair
FROM candidate_assets c
JOIN ticker_owners t ON t.ticker = c.ticker
LEFT JOIN listed_ticker_owners lt ON lt.ticker = c.ticker
LEFT JOIN observation_summary os ON os.coingecko_id = c.coingecko_id
LEFT JOIN pair_owners po ON po.coingecko_id = c.coingecko_id
ORDER BY c.ticker, c.name, c.coingecko_id;
