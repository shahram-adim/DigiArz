-- Disposable PostgreSQL regression for the exact 56 unlisted assets
-- reconciled from Bit24, Kifpool and Tabdeal on 2026-12-02.
-- This is a focused collision-contract test, NOT the full order lifecycle.
-- It demonstrates why ticker-keyed market_prices cannot safely represent
-- these 56 canonical IDs. No Production objects or data are touched.

BEGIN;

CREATE TEMP TABLE candidate_assets (
  coingecko_id text PRIMARY KEY,
  ticker text NOT NULL,
  source text NOT NULL
) ON COMMIT DROP;

INSERT INTO candidate_assets(coingecko_id,ticker,source) VALUES
('aero','AERO','tabdeal'),
('aerodrome-finance','AERO','kifpool'),
('alt','ALT','tabdeal'),
('altlayer','ALT','kifpool'),
('ape-3','APE','tabdeal'),
('apecoin','APE','bit24,kifpool'),
('bankercoin','BANK','tabdeal'),
('lorenzo-protocol','BANK','kifpool'),
('bitboard','BB','kifpool'),
('bouncebit','BB','kifpool'),
('bert','BERT','tabdeal'),
('bertram-the-pomeranian','BERT','kifpool'),
('c','C','tabdeal'),
('chainbase','C','kifpool'),
('cow','COW','tabdeal'),
('cow-protocol','COW','kifpool'),
('dot','DOT','tabdeal'),
('polkadot','DOT','bit24,kifpool'),
('eden','EDEN','tabdeal'),
('openeden','EDEN','kifpool'),
('definitive','EDGE','kifpool'),
('edgex','EDGE','kifpool'),
('f','F','tabdeal'),
('synfutures','F','kifpool'),
('giga-2','GIGA','tabdeal'),
('gigachad-2','GIGA','kifpool'),
('goat-2','GOAT','tabdeal'),
('goatseus-maximus','GOAT','kifpool'),
('latoken','LA','tabdeal'),
('lagrange','LA','kifpool'),
('mog','MOG','tabdeal'),
('mog-coin','MOG','kifpool'),
('harmony','ONE','bit24,kifpool'),
('one','ONE','tabdeal'),
('open','OPEN','tabdeal'),
('openledger-2','OPEN','kifpool'),
('peanut-the-squirrel','PNUT','kifpool'),
('pnut','PNUT','tabdeal'),
('pump','PUMP','tabdeal'),
('pump-fun','PUMP','bit24,kifpool'),
('robo-token-2','ROBO','bit24,kifpool'),
('robo','ROBO','tabdeal'),
('rune-2','RUNE','tabdeal'),
('thorchain','RUNE','kifpool'),
('allo','RWA','kifpool'),
('rwa-inc','RWA','kifpool'),
('uni','UNI','tabdeal'),
('uniswap','UNI','bit24,kifpool'),
('superform','UP','kifpool'),
('unitas','UP','kifpool'),
('landwolf','WOLF','kifpool'),
('wolf-2','WOLF','tabdeal'),
('yearn-finance','YFI','bit24,kifpool'),
('yfi','YFI','tabdeal'),
('zencash','ZEN','bit24,kifpool'),
('zen-2','ZEN','tabdeal');

DO $assert_inventory$
DECLARE
  v_assets integer;
  v_tickers integer;
  v_duplicate_groups integer;
BEGIN
  SELECT count(*), count(DISTINCT ticker)
  INTO v_assets, v_tickers
  FROM candidate_assets;

  SELECT count(*) INTO v_duplicate_groups
  FROM (
    SELECT ticker FROM candidate_assets
    GROUP BY ticker HAVING count(*) > 1
  ) d;

  IF v_assets <> 56 OR v_tickers <> 28 OR v_duplicate_groups <> 28 THEN
    RAISE EXCEPTION 'Inventory mismatch: assets %, tickers %, collision groups %',
      v_assets, v_tickers, v_duplicate_groups;
  END IF;
END
$assert_inventory$;

-- Reproduce the legacy key shape: one price row per ticker-derived pair.
CREATE TEMP TABLE legacy_symbol_prices (
  pair_symbol text PRIMARY KEY,
  coingecko_id text NOT NULL,
  price numeric NOT NULL
) ON COMMIT DROP;

INSERT INTO legacy_symbol_prices(pair_symbol,coingecko_id,price)
SELECT ticker || 'USDT', coingecko_id, 1
FROM candidate_assets
ON CONFLICT(pair_symbol) DO UPDATE
SET coingecko_id=EXCLUDED.coingecko_id,
    price=EXCLUDED.price;

-- Canonical quote identity preserves all 56 distinct assets.
CREATE TEMP TABLE canonical_quotes (
  coingecko_id text PRIMARY KEY,
  quote_asset text NOT NULL,
  price numeric NOT NULL
) ON COMMIT DROP;

INSERT INTO canonical_quotes(coingecko_id,quote_asset,price)
SELECT coingecko_id,'USDT',1
FROM candidate_assets;

DO $assert_identity$
DECLARE
  v_legacy_rows integer;
  v_canonical_rows integer;
BEGIN
  SELECT count(*) INTO v_legacy_rows FROM legacy_symbol_prices;
  SELECT count(*) INTO v_canonical_rows FROM canonical_quotes;

  IF v_legacy_rows <> 28 THEN
    RAISE EXCEPTION 'Expected legacy ticker-keyed table to collapse to 28 rows, got %',
      v_legacy_rows;
  END IF;
  IF v_canonical_rows <> 56 THEN
    RAISE EXCEPTION 'Expected canonical-ID quote table to preserve 56 rows, got %',
      v_canonical_rows;
  END IF;
END
$assert_identity$;

ROLLBACK;
