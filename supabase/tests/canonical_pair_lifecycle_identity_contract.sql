-- Disposable canonical identity contract test for the 56-asset expansion.
-- This validates the target relational key contract only. It deliberately does
-- NOT claim to exercise current SECURITY DEFINER RPCs or production functions.
-- Run only in the PostgreSQL 17 CI database; all objects are TEMP tables.
BEGIN;

CREATE TEMP TABLE assets (
  coingecko_id text PRIMARY KEY,
  ticker text NOT NULL
) ON COMMIT DROP;
CREATE TEMP TABLE pairs (
  pair_id uuid PRIMARY KEY,
  base_coingecko_id text NOT NULL REFERENCES assets(coingecko_id),
  quote_asset text NOT NULL,
  UNIQUE(base_coingecko_id, quote_asset)
) ON COMMIT DROP;
CREATE TEMP TABLE quotes (
  pair_id uuid NOT NULL REFERENCES pairs(pair_id),
  source text NOT NULL,
  price numeric(38,18) NOT NULL CHECK(price > 0),
  PRIMARY KEY(pair_id, source)
) ON COMMIT DROP;
CREATE TEMP TABLE balances (
  user_id uuid NOT NULL,
  coingecko_id text NOT NULL REFERENCES assets(coingecko_id),
  quantity numeric(38,18) NOT NULL CHECK(quantity >= 0),
  PRIMARY KEY(user_id, coingecko_id)
) ON COMMIT DROP;
CREATE TEMP TABLE demo_orders (
  order_id uuid PRIMARY KEY,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL REFERENCES pairs(pair_id),
  display_symbol text NOT NULL,
  amount numeric(34,18) NOT NULL CHECK(amount > 0),
  status text NOT NULL
) ON COMMIT DROP;
CREATE TEMP TABLE reservations (
  order_id uuid PRIMARY KEY REFERENCES demo_orders(order_id),
  user_id uuid NOT NULL,
  coingecko_id text NOT NULL REFERENCES assets(coingecko_id),
  reserved numeric(38,18) NOT NULL CHECK(reserved > 0),
  consumed numeric(38,18) NOT NULL DEFAULT 0,
  released numeric(38,18) NOT NULL DEFAULT 0
) ON COMMIT DROP;
CREATE TEMP TABLE fills (
  fill_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id uuid NOT NULL REFERENCES demo_orders(order_id),
  pair_id uuid NOT NULL REFERENCES pairs(pair_id),
  base_coingecko_id text NOT NULL REFERENCES assets(coingecko_id),
  amount numeric(34,18) NOT NULL CHECK(amount > 0),
  price numeric(34,18) NOT NULL CHECK(price > 0)
) ON COMMIT DROP;
CREATE TEMP TABLE conditional_orders (
  conditional_id uuid PRIMARY KEY,
  order_id uuid NOT NULL REFERENCES demo_orders(order_id),
  pair_id uuid NOT NULL REFERENCES pairs(pair_id),
  base_coingecko_id text NOT NULL REFERENCES assets(coingecko_id),
  kind text NOT NULL CHECK(kind IN ('take_profit','stop_loss','stop_limit')),
  status text NOT NULL
) ON COMMIT DROP;

-- Two different assets intentionally share AERO. Pair IDs remain distinct.
INSERT INTO assets VALUES ('aero','AERO'),('aerodrome-finance','AERO');
INSERT INTO pairs VALUES
 ('00000000-0000-0000-0000-0000000000a1','aero','USDT'),
 ('00000000-0000-0000-0000-0000000000a2','aerodrome-finance','USDT');
INSERT INTO quotes VALUES
 ('00000000-0000-0000-0000-0000000000a1','provider-a',1.125),
 ('00000000-0000-0000-0000-0000000000a2','provider-a',9.875);
INSERT INTO balances VALUES
 ('00000000-0000-0000-0000-000000000001','aero',2),
 ('00000000-0000-0000-0000-000000000001','aerodrome-finance',7);

DO $identity$
DECLARE n integer; total numeric;
BEGIN
 SELECT count(*),sum(price) INTO n,total FROM quotes;
 IF n <> 2 OR total <> 11 THEN RAISE EXCEPTION 'pair quote identity collision'; END IF;
 SELECT count(*),sum(quantity) INTO n,total FROM balances;
 IF n <> 2 OR total <> 9 THEN RAISE EXCEPTION 'canonical balance identity collision'; END IF;
 IF (SELECT count(DISTINCT pair_id) FROM pairs) <> 2 THEN
   RAISE EXCEPTION 'pair IDs are not unique';
 END IF;
END
$identity$;

-- Lifecycle rows must carry canonical pair/asset identity, not infer it from
-- display_symbol. Repeated ticker text is permitted and non-authoritative.
INSERT INTO demo_orders VALUES
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a1','AEROUSDT',1,'open'),
 ('10000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a2','AEROUSDT',3,'open');
INSERT INTO reservations VALUES
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','aero',1,0,0),
 ('10000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','aerodrome-finance',3,0,0);
INSERT INTO fills(order_id,pair_id,base_coingecko_id,amount,price) VALUES
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a1','aero',1,1.125),
 ('10000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-0000000000a2','aerodrome-finance',3,9.875);
INSERT INTO conditional_orders VALUES
 ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a1','aero','take_profit','pending'),
 ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-0000000000a2','aerodrome-finance','stop_limit','pending');

DO $lifecycle$
DECLARE bad integer;
BEGIN
 SELECT count(*) INTO bad
 FROM demo_orders o
 JOIN reservations r USING(order_id)
 JOIN fills f USING(order_id)
 JOIN conditional_orders c USING(order_id)
 WHERE o.pair_id <> f.pair_id
    OR o.pair_id <> c.pair_id
    OR r.coingecko_id <> f.base_coingecko_id
    OR r.coingecko_id <> c.base_coingecko_id;
 IF bad <> 0 THEN RAISE EXCEPTION 'cross-asset routing detected in lifecycle'; END IF;

 IF (SELECT count(*) FROM fills WHERE base_coingecko_id='aero') <> 1
 OR (SELECT count(*) FROM fills WHERE base_coingecko_id='aerodrome-finance') <> 1 THEN
   RAISE EXCEPTION 'fill history merged same-ticker assets';
 END IF;
 IF (SELECT count(DISTINCT pair_id) FROM conditional_orders) <> 2 THEN
   RAISE EXCEPTION 'conditional orders lost pair identity';
 END IF;
END
$lifecycle$;

-- Full 56-candidate collision matrix: all exchange-observed canonical IDs
-- receive distinct pair identities and independent quote/balance namespaces.
CREATE TEMP TABLE candidate_matrix(coingecko_id text PRIMARY KEY,ticker text NOT NULL) ON COMMIT DROP;
INSERT INTO candidate_matrix VALUES
 ('aero','AERO'),('aerodrome-finance','AERO'),
 ('alt','ALT'),('altlayer','ALT'),
 ('ape-3','APE'),('apecoin','APE'),
 ('bankercoin','BANK'),('lorenzo-protocol','BANK'),
 ('bitboard','BB'),('bouncebit','BB'),
 ('bert','BERT'),('bertram-the-pomeranian','BERT'),
 ('c','C'),('chainbase','C'),
 ('cow','COW'),('cow-protocol','COW'),
 ('dot','DOT'),('polkadot','DOT'),
 ('eden','EDEN'),('openeden','EDEN'),
 ('definitive','EDGE'),('edgex','EDGE'),
 ('f','F'),('synfutures','F'),
 ('giga-2','GIGA'),('gigachad-2','GIGA'),
 ('goat-2','GOAT'),('goatseus-maximus','GOAT'),
 ('latoken','LA'),('lagrange','LA'),
 ('mog','MOG'),('mog-coin','MOG'),
 ('harmony','ONE'),('one','ONE'),
 ('open','OPEN'),('openledger-2','OPEN'),
 ('peanut-the-squirrel','PNUT'),('pnut','PNUT'),
 ('pump','PUMP'),('pump-fun','PUMP'),
 ('robo-token-2','ROBO'),('robo','ROBO'),
 ('rune-2','RUNE'),('thorchain','RUNE'),
 ('allo','RWA'),('rwa-inc','RWA'),
 ('uni','UNI'),('uniswap','UNI'),
 ('superform','UP'),('unitas','UP'),
 ('landwolf','WOLF'),('wolf-2','WOLF'),
 ('yearn-finance','YFI'),('yfi','YFI'),
 ('zencash','ZEN'),('zen-2','ZEN');

INSERT INTO assets(coingecko_id,ticker)
SELECT coingecko_id,ticker FROM candidate_matrix
ON CONFLICT(coingecko_id) DO NOTHING;

INSERT INTO pairs(pair_id,base_coingecko_id,quote_asset)
SELECT md5(m.coingecko_id)::uuid,m.coingecko_id,'USDT'
FROM candidate_matrix m
WHERE NOT EXISTS(SELECT 1 FROM pairs p WHERE p.base_coingecko_id=m.coingecko_id AND p.quote_asset='USDT');

INSERT INTO quotes(pair_id,source,price)
SELECT p.pair_id,'matrix-fixture',row_number() OVER(ORDER BY p.base_coingecko_id)::numeric
FROM pairs p JOIN candidate_matrix m ON m.coingecko_id=p.base_coingecko_id
WHERE NOT EXISTS(SELECT 1 FROM quotes q WHERE q.pair_id=p.pair_id AND q.source='matrix-fixture');

DO $matrix$
DECLARE v_assets integer; v_tickers integer; v_pairs integer; v_quotes integer;
BEGIN
 SELECT count(*),count(DISTINCT ticker) INTO v_assets,v_tickers FROM candidate_matrix;
 SELECT count(*) INTO v_pairs FROM pairs p JOIN candidate_matrix m ON m.coingecko_id=p.base_coingecko_id AND p.quote_asset='USDT';
 SELECT count(*) INTO v_quotes FROM quotes q JOIN pairs p USING(pair_id) JOIN candidate_matrix m ON m.coingecko_id=p.base_coingecko_id WHERE q.source='matrix-fixture';
 IF v_assets<>56 OR v_tickers<>28 OR v_pairs<>56 OR v_quotes<>56 THEN
   RAISE EXCEPTION '56-asset matrix mismatch: assets %, tickers %, pairs %, quotes %',v_assets,v_tickers,v_pairs,v_quotes;
 END IF;
 IF (SELECT count(DISTINCT pair_id) FROM pairs p JOIN candidate_matrix m ON m.coingecko_id=p.base_coingecko_id)<>56 THEN
   RAISE EXCEPTION 'canonical pair identity collapsed in 56-asset matrix';
 END IF;
END
$matrix$;

-- A deliberate cross-route must be rejected by the relational constraints.
DO $negative$
BEGIN
 BEGIN
   INSERT INTO reservations(order_id,user_id,coingecko_id,reserved)
   VALUES ('10000000-0000-0000-0000-000000000001',
           '00000000-0000-0000-0000-000000000001','aerodrome-finance',1);
   RAISE EXCEPTION 'duplicate reservation unexpectedly accepted';
 EXCEPTION WHEN unique_violation THEN NULL;
 END;
 BEGIN
   INSERT INTO pairs VALUES
    ('00000000-0000-0000-0000-0000000000a3','aero','USDT');
   RAISE EXCEPTION 'duplicate canonical base/quote pair unexpectedly accepted';
 EXCEPTION WHEN unique_violation THEN NULL;
 END;
END
$negative$;

ROLLBACK;
