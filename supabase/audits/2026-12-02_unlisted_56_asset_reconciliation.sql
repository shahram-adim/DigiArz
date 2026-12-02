-- READ-ONLY Production reconciliation for the 56 currently unlisted assets.
-- Run only as SELECT in the Supabase SQL editor. This file contains no DDL/DML.
-- Identity key is CoinGecko ID; ticker is deliberately treated as display metadata.
WITH candidate_ids AS (
  SELECT DISTINCT o.coingecko_id
  FROM public.exchange_asset_observations o
  JOIN public.crypto_assets ca
    ON ca.coingecko_id = o.coingecko_id
   AND ca.is_active IS TRUE
  LEFT JOIN public.admin_market_listings l
    ON l.coingecko_id = o.coingecko_id
  WHERE o.exchange IN ('bit24', 'kifpool', 'tabdeal')
    AND o.is_active IS TRUE
    AND o.match_status = 'matched'
    AND l.coingecko_id IS NULL
),
candidate_assets AS (
  SELECT
    ca.coingecko_id,
    ca.symbol,
    ca.name,
    array_agg(DISTINCT o.exchange ORDER BY o.exchange) AS exchanges
  FROM candidate_ids c
  JOIN public.crypto_assets ca ON ca.coingecko_id = c.coingecko_id
  JOIN public.exchange_asset_observations o
    ON o.coingecko_id = c.coingecko_id
   AND o.exchange IN ('bit24', 'kifpool', 'tabdeal')
   AND o.is_active IS TRUE
   AND o.match_status = 'matched'
  GROUP BY ca.coingecko_id, ca.symbol, ca.name
),
active_ticker_owners AS (
  SELECT upper(symbol) AS ticker, count(DISTINCT coingecko_id) AS owner_count
  FROM public.crypto_assets
  WHERE is_active IS TRUE
  GROUP BY upper(symbol)
),
pair_state AS (
  SELECT base_coingecko_id,
         count(*) AS pair_count,
         bool_or(is_enabled) AS has_enabled_pair
  FROM public.demo_trading_pairs
  GROUP BY base_coingecko_id
)
SELECT
  a.coingecko_id,
  a.symbol,
  a.name,
  a.exchanges,
  coalesce(t.owner_count, 0) AS active_canonical_ids_with_same_ticker,
  coalesce(p.pair_count, 0) AS existing_pair_rows,
  coalesce(p.has_enabled_pair, false) AS has_enabled_pair
FROM candidate_assets a
LEFT JOIN active_ticker_owners t ON t.ticker = upper(a.symbol)
LEFT JOIN pair_state p ON p.base_coingecko_id = a.coingecko_id
ORDER BY a.symbol, a.name, a.coingecko_id;

-- Summary query: expected snapshot when this audit was captured:
-- 56 candidate canonical IDs; 0 ticker-unique candidates; 0 pair rows;
-- source-only counts: Kifpool 24, Tabdeal 24, Bit24 0;
-- 8 shared by Bit24+Kifpool; 28 duplicate ticker groups within candidate set.
WITH candidate_ids AS (
  SELECT DISTINCT o.coingecko_id
  FROM public.exchange_asset_observations o
  JOIN public.crypto_assets ca
    ON ca.coingecko_id = o.coingecko_id
   AND ca.is_active IS TRUE
  LEFT JOIN public.admin_market_listings l
    ON l.coingecko_id = o.coingecko_id
  WHERE o.exchange IN ('bit24', 'kifpool', 'tabdeal')
    AND o.is_active IS TRUE
    AND o.match_status = 'matched'
    AND l.coingecko_id IS NULL
),
candidate_assets AS (
  SELECT ca.coingecko_id, upper(ca.symbol) AS ticker,
         array_agg(DISTINCT o.exchange ORDER BY o.exchange) AS exchanges
  FROM candidate_ids c
  JOIN public.crypto_assets ca ON ca.coingecko_id = c.coingecko_id
  JOIN public.exchange_asset_observations o
    ON o.coingecko_id = c.coingecko_id
   AND o.exchange IN ('bit24', 'kifpool', 'tabdeal')
   AND o.is_active IS TRUE
   AND o.match_status = 'matched'
  GROUP BY ca.coingecko_id, upper(ca.symbol)
),
ticker_groups AS (
  SELECT ticker, count(*) AS ids
  FROM candidate_assets
  GROUP BY ticker
)
SELECT
  (SELECT count(*) FROM candidate_assets) AS candidate_canonical_ids,
  (SELECT count(*) FROM ticker_groups WHERE ids > 1) AS duplicate_ticker_groups,
  (SELECT count(*) FROM candidate_assets a
    WHERE (SELECT count(DISTINCT ca.coingecko_id)
           FROM public.crypto_assets ca
           WHERE ca.is_active IS TRUE
             AND upper(ca.symbol) = a.ticker) = 1) AS ticker_unique_candidates,
  (SELECT count(*) FROM candidate_assets a
    JOIN public.demo_trading_pairs p
      ON p.base_coingecko_id = a.coingecko_id) AS candidates_with_any_pair,
  (SELECT count(*) FROM candidate_assets a
    WHERE 'kifpool' = ANY(a.exchanges)
      AND NOT ('tabdeal' = ANY(a.exchanges))
      AND NOT ('bit24' = ANY(a.exchanges))) AS kifpool_only,
  (SELECT count(*) FROM candidate_assets a
    WHERE 'tabdeal' = ANY(a.exchanges)
      AND NOT ('kifpool' = ANY(a.exchanges))
      AND NOT ('bit24' = ANY(a.exchanges))) AS tabdeal_only,
  (SELECT count(*) FROM candidate_assets a
    WHERE 'bit24' = ANY(a.exchanges)
      AND 'kifpool' = ANY(a.exchanges)
      AND NOT ('tabdeal' = ANY(a.exchanges))) AS bit24_kifpool_shared,
  (SELECT count(*) FROM candidate_assets a
    WHERE 'bit24' = ANY(a.exchanges)
      AND NOT ('kifpool' = ANY(a.exchanges))
      AND NOT ('tabdeal' = ANY(a.exchanges))) AS bit24_only;
