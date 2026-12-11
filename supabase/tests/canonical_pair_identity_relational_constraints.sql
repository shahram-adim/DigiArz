-- Strong relational contract for the canonical pair_id rollout.
-- Disposable PostgreSQL only. This is a target-schema rehearsal, NOT a migration.
-- It intentionally enforces that pair, base asset, order, reservation, fill,
-- and conditional-exit identities cannot be mixed even when tickers collide.
BEGIN;

CREATE TEMP TABLE ci_assets (
  coingecko_id text PRIMARY KEY,
  ticker text NOT NULL
) ON COMMIT DROP;

CREATE TEMP TABLE ci_pairs (
  pair_id uuid PRIMARY KEY,
  base_coingecko_id text NOT NULL REFERENCES ci_assets(coingecko_id),
  quote_asset text NOT NULL CHECK (quote_asset = 'USDT'),
  display_symbol text NOT NULL,
  UNIQUE (base_coingecko_id, quote_asset),
  UNIQUE (pair_id, base_coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE ci_quotes (
  pair_id uuid NOT NULL REFERENCES ci_pairs(pair_id),
  provider text NOT NULL,
  provider_asset_id text NOT NULL,
  price numeric(38,18) NOT NULL CHECK (price > 0),
  observed_at timestamptz NOT NULL,
  PRIMARY KEY (pair_id, provider),
  FOREIGN KEY (pair_id, provider_asset_id)
    REFERENCES ci_pairs(pair_id, base_coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE ci_balances (
  user_id uuid NOT NULL,
  coingecko_id text NOT NULL REFERENCES ci_assets(coingecko_id),
  quantity numeric(38,18) NOT NULL CHECK (quantity >= 0),
  PRIMARY KEY (user_id, coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE ci_orders (
  order_id uuid PRIMARY KEY,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  display_symbol text NOT NULL,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  amount numeric(38,18) NOT NULL CHECK (amount > 0),
  filled numeric(38,18) NOT NULL DEFAULT 0 CHECK (filled >= 0 AND filled <= amount),
  remaining numeric(38,18) NOT NULL,
  status text NOT NULL,
  CHECK (filled + remaining = amount),
  FOREIGN KEY (pair_id, base_coingecko_id)
    REFERENCES ci_pairs(pair_id, base_coingecko_id),
  UNIQUE (order_id, user_id),
  UNIQUE (order_id, pair_id, base_coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE ci_reservations (
  order_id uuid PRIMARY KEY,
  user_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  reserved numeric(38,18) NOT NULL CHECK (reserved > 0),
  consumed numeric(38,18) NOT NULL DEFAULT 0 CHECK (consumed >= 0),
  released numeric(38,18) NOT NULL DEFAULT 0 CHECK (released >= 0),
  CHECK (consumed + released <= reserved),
  FOREIGN KEY (order_id, user_id) REFERENCES ci_orders(order_id, user_id),
  FOREIGN KEY (order_id, pair_id, base_coingecko_id)
    REFERENCES ci_orders(order_id, pair_id, base_coingecko_id),
  FOREIGN KEY (user_id, base_coingecko_id)
    REFERENCES ci_balances(user_id, coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE ci_fills (
  fill_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  amount numeric(38,18) NOT NULL CHECK (amount > 0),
  price numeric(38,18) NOT NULL CHECK (price > 0),
  FOREIGN KEY (order_id, pair_id, base_coingecko_id)
    REFERENCES ci_orders(order_id, pair_id, base_coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE ci_conditionals (
  conditional_id uuid PRIMARY KEY,
  order_id uuid NOT NULL UNIQUE,
  pair_id uuid NOT NULL,
  base_coingecko_id text NOT NULL,
  kind text NOT NULL CHECK (kind IN ('take_profit','stop_loss','stop_limit')),
  trigger_price numeric(38,18) NOT NULL CHECK (trigger_price > 0),
  limit_price numeric(38,18),
  CHECK ((kind = 'stop_limit' AND limit_price > 0)
      OR (kind IN ('take_profit','stop_loss') AND limit_price IS NULL)),
  FOREIGN KEY (order_id, pair_id, base_coingecko_id)
    REFERENCES ci_orders(order_id, pair_id, base_coingecko_id)
) ON COMMIT DROP;

-- Same ticker, different canonical assets and pair identities.
INSERT INTO ci_assets VALUES ('aero','AERO'), ('aerodrome-finance','AERO');
INSERT INTO ci_pairs VALUES
 ('00000000-0000-0000-0000-0000000000a1','aero','USDT','AEROUSDT'),
 ('00000000-0000-0000-0000-0000000000a2','aerodrome-finance','USDT','AEROUSDT');
INSERT INTO ci_quotes VALUES
 ('00000000-0000-0000-0000-0000000000a1','provider-x','aero',1.25,now()),
 ('00000000-0000-0000-0000-0000000000a2','provider-x','aerodrome-finance',8.75,now());
INSERT INTO ci_balances VALUES
 ('00000000-0000-0000-0000-000000000001','aero',4),
 ('00000000-0000-0000-0000-000000000001','aerodrome-finance',9);
INSERT INTO ci_orders VALUES
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a1','aero','AEROUSDT','sell',1,0,1,'open'),
 ('10000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a2','aerodrome-finance','AEROUSDT','sell',2,0,2,'open');
INSERT INTO ci_reservations VALUES
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a1','aero',1,0,0),
 ('10000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a2','aerodrome-finance',2,0,0);
INSERT INTO ci_fills(order_id,pair_id,base_coingecko_id,amount,price) VALUES
 ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a1','aero',1,1.25),
 ('10000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-0000000000a2','aerodrome-finance',2,8.75);
INSERT INTO ci_conditionals VALUES
 ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-0000000000a1','aero','take_profit',1.5,NULL),
 ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-0000000000a2','aerodrome-finance','stop_limit',8.5,8.4);

DO $assert$
BEGIN
  IF (SELECT count(*) FROM ci_quotes) <> 2
     OR (SELECT sum(price) FROM ci_quotes) <> 10 THEN
    RAISE EXCEPTION 'price namespace merged same-ticker assets';
  END IF;
  IF (SELECT count(*) FROM ci_balances) <> 2
     OR (SELECT sum(quantity) FROM ci_balances) <> 13 THEN
    RAISE EXCEPTION 'balance namespace merged same-ticker assets';
  END IF;
  IF (SELECT count(DISTINCT pair_id) FROM ci_fills) <> 2
     OR (SELECT count(DISTINCT base_coingecko_id) FROM ci_fills) <> 2 THEN
    RAISE EXCEPTION 'fill history lost canonical identity';
  END IF;
END
$assert$;

-- Negative tests: each attempted cross-asset association must be rejected.
DO $negative$
DECLARE rejected integer := 0;
BEGIN
  BEGIN
    INSERT INTO ci_quotes VALUES
      ('00000000-0000-0000-0000-0000000000a1','provider-x','aero',99,now());
    -- Duplicate provider for this pair is expected to fail; proves uniqueness.
  EXCEPTION WHEN unique_violation THEN rejected := rejected + 1;
  END;

  BEGIN
    INSERT INTO ci_quotes VALUES
      ('00000000-0000-0000-0000-0000000000a1','provider-y','aerodrome-finance',99,now());
  EXCEPTION WHEN foreign_key_violation THEN rejected := rejected + 1;
  END;

  BEGIN
    INSERT INTO ci_fills(order_id,pair_id,base_coingecko_id,amount,price) VALUES
      ('10000000-0000-0000-0000-000000000001',
       '00000000-0000-0000-0000-0000000000a2','aerodrome-finance',1,99);
  EXCEPTION WHEN foreign_key_violation THEN rejected := rejected + 1;
  END;

  BEGIN
    INSERT INTO ci_reservations VALUES
      ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001',
       '00000000-0000-0000-0000-0000000000a2','aerodrome-finance',1,0,0);
  EXCEPTION WHEN unique_violation THEN rejected := rejected + 1;
  END;

  BEGIN
    INSERT INTO ci_conditionals VALUES
      ('20000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-000000000001',
       '00000000-0000-0000-0000-0000000000a2','aerodrome-finance','stop_loss',7,NULL);
  EXCEPTION WHEN unique_violation OR foreign_key_violation THEN rejected := rejected + 1;
  END;

  IF rejected <> 5 THEN
    RAISE EXCEPTION 'expected five relational rejections, got %', rejected;
  END IF;
END
$negative$;

ROLLBACK;
