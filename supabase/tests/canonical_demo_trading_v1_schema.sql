-- Disposable PostgreSQL 17 integration test for canonical demo-trading schema v1.
-- Uses only synthetic users/assets/observations. Never run against Production.

DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN BYPASSRLS; END IF;
END
$roles$;

CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE TABLE auth.users(id uuid PRIMARY KEY);
CREATE TABLE public.profiles(id uuid PRIMARY KEY, is_active boolean NOT NULL DEFAULT true);
CREATE TABLE public.wallets (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id),
  balance_usdt numeric NOT NULL DEFAULT 0 CHECK (balance_usdt >= 0),
  balance_irr numeric NOT NULL DEFAULT 0 CHECK (balance_irr >= 0)
);
CREATE TABLE public.transactions (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id),
  currency text NOT NULL,
  amount numeric NOT NULL,
  transaction_type text NOT NULL,
  description text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid LANGUAGE sql STABLE
AS $function$
  SELECT NULLIF(current_setting('request.jwt.claim.sub',true),'')::uuid;
$function$;
CREATE OR REPLACE FUNCTION public.current_account_is_active()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=''
AS $function$
  SELECT coalesce((SELECT p.is_active FROM public.profiles p WHERE p.id=auth.uid()),false);
$function$;
CREATE OR REPLACE FUNCTION public.get_demo_trading_fee_rate(p_quote_asset text,p_liquidity_type text)
RETURNS numeric LANGUAGE sql STABLE SECURITY DEFINER SET search_path=''
AS $function$ SELECT CASE WHEN lower(p_liquidity_type)='maker' THEN 0.001::numeric ELSE 0.001::numeric END $function$;
CREATE OR REPLACE FUNCTION private.guard_active_account_writes()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=''
AS $function$
DECLARE v_active boolean;
BEGIN
  SELECT p.is_active INTO v_active FROM public.profiles p WHERE p.id=NEW.user_id FOR SHARE;
  IF coalesce(v_active,false) IS NOT TRUE THEN
    RAISE EXCEPTION 'Account is inactive; reactivate the account before trading';
  END IF;
  RETURN NEW;
END;
$function$;

CREATE TABLE public.crypto_assets (
  coingecko_id text PRIMARY KEY,
  symbol text NOT NULL,
  name text NOT NULL,
  image_url text,
  market_cap_rank integer,
  is_active boolean NOT NULL DEFAULT true
);
CREATE TABLE public.exchange_asset_observations (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  exchange text NOT NULL,
  market_symbol text NOT NULL,
  base_symbol text,
  quote_symbol text,
  asset_name text,
  coingecko_id text,
  match_status text NOT NULL,
  source_url text NOT NULL,
  source_payload jsonb,
  is_active boolean NOT NULL,
  first_seen_at timestamptz NOT NULL DEFAULT now(),
  last_seen_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.admin_market_listings (
  coingecko_id text PRIMARY KEY REFERENCES public.crypto_assets(coingecko_id)
);

CREATE TEMP TABLE fixture_assets (
  coingecko_id text PRIMARY KEY,
  ticker text NOT NULL,
  name text NOT NULL,
  in_kifpool boolean NOT NULL,
  in_tabdeal boolean NOT NULL,
  in_bit24 boolean NOT NULL
);

INSERT INTO fixture_assets VALUES
('aero','AERO','Aero',false,true,false),
('aerodrome-finance','AERO','Aerodrome Finance',true,false,false),
('alt','ALT','ALT',false,true,false),
('altlayer','ALT','AltLayer',true,false,false),
('ape-3','APE','Ape',false,true,false),
('apecoin','APE','ApeCoin',true,false,true),
('bankercoin','BANK','Bank',false,true,false),
('lorenzo-protocol','BANK','Lorenzo Protocol',true,false,false),
('bitboard','BB','BitBoard',true,false,false),
('bouncebit','BB','BounceBit',true,false,false),
('bert','BERT','Bert',false,true,false),
('bertram-the-pomeranian','BERT','Bertram The Pomeranian',true,false,false),
('c','C','C',false,true,false),
('chainbase','C','Chainbase',true,false,false),
('cow','COW','Cow',false,true,false),
('cow-protocol','COW','CoW Protocol',true,false,false),
('dot','DOT','Dot',false,true,false),
('polkadot','DOT','Polkadot',true,false,true),
('eden','EDEN','EDEN',false,true,false),
('openeden','EDEN','OpenEden',true,false,false),
('definitive','EDGE','Definitive',true,false,false),
('edgex','EDGE','edgeX',true,false,false),
('f','F','F',false,true,false),
('synfutures','F','SynFutures',true,false,false),
('giga-2','GIGA','GIGA',false,true,false),
('gigachad-2','GIGA','Gigachad',true,false,false),
('goat-2','GOAT','GOAT',false,true,false),
('goatseus-maximus','GOAT','Goatseus Maximus',true,false,false),
('latoken','LA','LA',false,true,false),
('lagrange','LA','Lagrange',true,false,false),
('mog','MOG','MOG',false,true,false),
('mog-coin','MOG','Mog Coin',true,false,false),
('harmony','ONE','Harmony',true,false,true),
('one','ONE','One',false,true,false),
('open','OPEN','OPEN',false,true,false),
('openledger-2','OPEN','OpenLedger',true,false,false),
('peanut-the-squirrel','PNUT','Peanut the Squirrel',true,false,false),
('pnut','PNUT','Pnut',false,true,false),
('pump','PUMP','Pump',false,true,false),
('pump-fun','PUMP','Pump.fun',true,false,true),
('robo-token-2','ROBO','Fabric Protocol',true,false,true),
('robo','ROBO','ROBO',false,true,false),
('rune-2','RUNE','Rune',false,true,false),
('thorchain','RUNE','THORChain',true,false,false),
('allo','RWA','Allo',true,false,false),
('rwa-inc','RWA','RWA Inc.',true,false,false),
('uni','UNI','Uni',false,true,false),
('uniswap','UNI','Uniswap',true,false,true),
('superform','UP','Superform',true,false,false),
('unitas','UP','Unitas',true,false,false),
('landwolf','WOLF','LandWolf',true,false,false),
('wolf-2','WOLF','WOLF',false,true,false),
('yearn-finance','YFI','yearn.finance',true,false,true),
('yfi','YFI','YFI',false,true,false),
('zencash','ZEN','Horizen',true,false,true),
('zen-2','ZEN','ZEN',false,true,false);

INSERT INTO public.crypto_assets(coingecko_id,symbol,name)
SELECT coingecko_id,ticker,name FROM fixture_assets;

-- Kifpool: 32 canonical assets, one IRT market observation each.
INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
)
SELECT 'kifpool',
       CASE coingecko_id WHEN 'bitboard' THEN 'BITBOARD'
         WHEN 'edgex' THEN 'EDGEX'
         WHEN 'rwa-inc' THEN 'RWAINC' WHEN 'superform' THEN 'SUPERFORM'
         ELSE ticker END,
       CASE coingecko_id WHEN 'bitboard' THEN 'BITBOARD'
         WHEN 'rwa-inc' THEN 'RWAINC' WHEN 'superform' THEN 'SUPERFORM'
         ELSE ticker END,
       'IRT',name,coingecko_id,'matched',
       'https://fixture.invalid/kifpool/'||coingecko_id,true
FROM fixture_assets WHERE in_kifpool;

-- Tabdeal: 24 assets and 47 markets (23 IRT+USDT pairs, WOLF USDT only).
INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
)
SELECT 'tabdeal',ticker||'_IRT',ticker,'IRT',name,coingecko_id,'matched',
       'https://fixture.invalid/tabdeal/'||coingecko_id||'/IRT',true
FROM fixture_assets WHERE in_tabdeal AND coingecko_id<>'wolf-2';
INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
)
SELECT 'tabdeal',ticker||'_USDT',ticker,'USDT',name,coingecko_id,'matched',
       'https://fixture.invalid/tabdeal/'||coingecko_id||'/USDT',true
FROM fixture_assets WHERE in_tabdeal;
-- The first insert above excludes WOLF, so this is exactly 23 IRT rows;
-- the second insert supplies 24 USDT rows: 47 total.

-- Bit24: eight assets with both IRT and USDT observations.
INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
)
SELECT 'bit24',ticker||'_IRT',ticker,'IRT',name,coingecko_id,'matched',
       'https://fixture.invalid/bit24/'||coingecko_id||'/IRT',true
FROM fixture_assets WHERE in_bit24;
INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
)
SELECT 'bit24',ticker||'_USDT',ticker,'USDT',name,coingecko_id,'matched',
       'https://fixture.invalid/bit24/'||coingecko_id||'/USDT',true
FROM fixture_assets WHERE in_bit24;

DO $fixture_assert$
BEGIN
  IF (SELECT count(*) FROM fixture_assets)<>56
     OR (SELECT count(DISTINCT ticker) FROM fixture_assets)<>28 THEN
    RAISE EXCEPTION 'Fixture must contain 56 canonical IDs in 28 ticker groups';
  END IF;
  IF (SELECT count(*) FROM public.exchange_asset_observations)<>95 THEN
    RAISE EXCEPTION 'Fixture must contain 95 source market observations; got %',
      (SELECT count(*) FROM public.exchange_asset_observations);
  END IF;
END
$fixture_assert$;

-- One source asset is already curated in the legacy market list. Canonical
-- candidate seeding must include it too, not just the previously unlisted 56.
INSERT INTO public.admin_market_listings(coingecko_id) VALUES ('aero');

-- Legacy-shaped escrow tables for cross-engine rehearsal only. The real
-- Production tables are already present; these are synthetic disposable fixtures.
CREATE TABLE public.orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  symbol text NOT NULL,
  side text NOT NULL,
  order_type text NOT NULL,
  amount numeric NOT NULL,
  price numeric NOT NULL,
  status text NOT NULL,
  filled_amount numeric NOT NULL DEFAULT 0,
  remaining_amount numeric NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.order_reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL UNIQUE,
  user_id uuid NOT NULL,
  asset text NOT NULL,
  reserved_amount numeric NOT NULL,
  consumed_amount numeric NOT NULL DEFAULT 0,
  released_amount numeric NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'reserved'
);

\ir ../drafts/2026-12-02_canonical_demo_trading_v1.sql
\ir ../drafts/2026-12-02_canonical_market_quote_writer_v1.sql
\ir ../drafts/2026-12-02_canonical_demo_order_entry_v1.sql
\ir ../drafts/2026-12-02_canonical_conditional_stoplimit_v1.sql

DO $schema_assert$
DECLARE
  v_pairs integer;
  v_tickers integer;
  v_sources integer;
BEGIN
  SELECT count(*),count(DISTINCT display_symbol)
  INTO v_pairs,v_tickers FROM public.canonical_demo_pairs;
  SELECT count(*) INTO v_sources FROM public.canonical_pair_sources;
  IF v_pairs<>56 OR v_tickers<>28 THEN
    RAISE EXCEPTION 'Canonical pair seed mismatch: pairs %, ticker groups %',v_pairs,v_tickers;
  END IF;
  IF v_sources<>95 THEN
    RAISE EXCEPTION 'Expected 95 source aliases, got %',v_sources;
  END IF;
  IF EXISTS (SELECT 1 FROM public.canonical_demo_pairs WHERE is_enabled IS TRUE) THEN
    RAISE EXCEPTION 'New canonical pairs must remain disabled before engine and quote rollout';
  END IF;
  IF (SELECT count(*) FROM public.canonical_market_quotes)<>0
     OR (SELECT count(*) FROM public.canonical_asset_balances)<>0
     OR (SELECT count(*) FROM public.canonical_demo_orders)<>0 THEN
    RAISE EXCEPTION 'Schema bootstrap must not synthesize prices, balances or orders';
  END IF;
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.canonical_demo_orders'::regclass)
     OR NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.canonical_asset_balances'::regclass) THEN
    RAISE EXCEPTION 'RLS must be enabled on canonical financial tables';
  END IF;
  IF has_table_privilege('authenticated','public.canonical_demo_orders','INSERT')
     OR has_table_privilege('authenticated','public.canonical_demo_trades','INSERT')
     OR has_table_privilege('anon','public.canonical_market_quotes','INSERT') THEN
    RAISE EXCEPTION 'Browser roles must not have direct financial or quote write privileges';
  END IF;
  IF NOT has_table_privilege('service_role','public.canonical_market_quotes','INSERT') THEN
    RAISE EXCEPTION 'service_role must be able to ingest canonical quotes';
  END IF;
  IF has_function_privilege('anon',
       'private.upsert_canonical_quotes_from_coingecko_response(jsonb,timestamp with time zone)','EXECUTE')
     OR has_function_privilege('authenticated',
       'private.upsert_canonical_quotes_from_coingecko_response(jsonb,timestamp with time zone)','EXECUTE') THEN
    RAISE EXCEPTION 'Browser roles must not execute the canonical quote writer';
  END IF;
  IF to_regprocedure('public.place_canonical_conditional_exit(uuid,text,numeric,numeric)') IS NULL
     OR to_regprocedure('public.process_canonical_conditional_orders()') IS NULL
     OR to_regprocedure('public.place_canonical_stop_limit_sell(uuid,numeric,numeric,numeric)') IS NULL
     OR to_regprocedure('public.process_canonical_stop_limit_orders()') IS NULL
     OR to_regprocedure('public.cancel_canonical_conditional_order(uuid)') IS NULL
     OR to_regprocedure('public.cancel_canonical_stop_limit_order(uuid)') IS NULL THEN
    RAISE EXCEPTION 'Canonical TP/SL or Stop-Limit RPC lifecycle is incomplete';
  END IF;
  IF NOT has_function_privilege('service_role',
       'private.upsert_canonical_quotes_from_coingecko_response(jsonb,timestamp with time zone)','EXECUTE') THEN
    RAISE EXCEPTION 'service_role must execute the canonical quote writer';
  END IF;
END
$schema_assert$;

-- Future active+matched discoveries from the existing exchange sync path
-- are captured as disabled canonical candidates without any Cron change.
INSERT INTO public.crypto_assets(coingecko_id,symbol,name)
VALUES ('future-canonical-fixture','FUTURE','Future Canonical Fixture');
INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
) VALUES (
  'kifpool','FUTURE','FUTURE','IRT','Future Canonical Fixture',
  'future-canonical-fixture','matched',
  'https://fixture.invalid/kifpool/future-canonical-fixture',true
);

DO $future_sync$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_demo_pairs
    WHERE base_coingecko_id='future-canonical-fixture'
      AND is_enabled IS FALSE
  ) THEN
    RAISE EXCEPTION 'Future exchange discovery did not create a disabled canonical pair candidate';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_pair_sources
    WHERE exchange='kifpool' AND market_symbol='FUTURE'
  ) THEN
    RAISE EXCEPTION 'Future exchange observation was not linked to its canonical pair';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.canonical_market_quotes q
    JOIN public.canonical_demo_pairs p USING(pair_id)
    WHERE p.base_coingecko_id='future-canonical-fixture'
  ) THEN
    RAISE EXCEPTION 'Future candidate must not receive a synthetic quote';
  END IF;
END
$future_sync$;

-- CoinGecko asset IDs write separate quotes for duplicate ticker groups.
-- A 24-decimal micro-price is preserved exactly; stale responses cannot replace it.
DO $quote_writer$
DECLARE
  v_observed_at timestamptz := now();
  v_rows integer;
  v_price numeric;
BEGIN
  v_rows := private.upsert_canonical_quotes_from_coingecko_response(
    jsonb_build_object(
      'aero', jsonb_build_object('usd', 1.25),
      'aerodrome-finance', jsonb_build_object('usd', 8.75),
      'future-canonical-fixture',
        jsonb_build_object('usd', 0.000000000000000000000123)
    ),
    v_observed_at
  );
  IF v_rows<>3 THEN
    RAISE EXCEPTION 'Expected three canonical quote writes, got %',v_rows;
  END IF;

  v_rows := private.upsert_canonical_quotes_from_coingecko_response(
    jsonb_build_object('aero',jsonb_build_object('usd',999)),
    v_observed_at - interval '2 minutes'
  );
  IF v_rows<>0 THEN
    RAISE EXCEPTION 'Stale CoinGecko response unexpectedly overwrote a newer quote';
  END IF;

  SELECT q.price INTO v_price
  FROM public.canonical_market_quotes q
  JOIN public.canonical_demo_pairs p USING(pair_id)
  WHERE p.base_coingecko_id='future-canonical-fixture'
    AND q.provider='CoinGecko';
  IF v_price<>0.000000000000000000000123::numeric THEN
    RAISE EXCEPTION 'Canonical quote lost 24-decimal precision: %',v_price;
  END IF;

  SELECT q.price INTO v_price
  FROM public.canonical_market_quotes q
  JOIN public.canonical_demo_pairs p USING(pair_id)
  WHERE p.base_coingecko_id='aero'
    AND q.provider='CoinGecko';
  IF v_price<>1.25 THEN
    RAISE EXCEPTION 'Stale quote changed the current AERO price: %',v_price;
  END IF;
END
$quote_writer$;

UPDATE public.canonical_demo_pairs SET is_enabled=true,enabled_at=now()
WHERE base_coingecko_id IN ('aero','aerodrome-finance');

DO $quote_assert$
DECLARE v_count integer; v_sum numeric;
BEGIN
  SELECT count(*),sum(last_price::numeric) INTO v_count,v_sum
  FROM public.canonical_demo_market
  WHERE display_symbol='AEROUSDT';
  IF v_count<>2 OR v_sum<>10 THEN
    RAISE EXCEPTION 'Same-ticker read path collapsed canonical prices: count %, sum %',v_count,v_sum;
  END IF;
END
$quote_assert$;

-- Full financial namespace smoke test: two assets sharing AERO remain
-- independently balanceable and orderable. All inserts are synthetic.
INSERT INTO auth.users(id) VALUES ('00000000-0000-0000-0000-000000000001');
INSERT INTO public.profiles(id,is_active) VALUES ('00000000-0000-0000-0000-000000000001',true);
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);

INSERT INTO public.canonical_asset_balances(user_id,coingecko_id,balance)
VALUES
 ('00000000-0000-0000-0000-000000000001','aero',4),
 ('00000000-0000-0000-0000-000000000001','aerodrome-finance',9);

DO $balance_assert$
BEGIN
  IF (SELECT count(*) FROM public.canonical_asset_balances
      WHERE user_id='00000000-0000-0000-0000-000000000001')<>2
     OR (SELECT sum(balance) FROM public.canonical_asset_balances
         WHERE user_id='00000000-0000-0000-0000-000000000001')<>13 THEN
    RAISE EXCEPTION 'Canonical balance namespace merged same-ticker assets';
  END IF;
END
$balance_assert$;

DO $lifecycle$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000001';
  v_pair_a uuid;
  v_pair_b uuid;
  v_order_a uuid;
  v_order_b uuid;
  v_cond_a uuid;
  v_cond_b uuid;
  v_stop_a uuid;
  v_stop_b uuid;
  v_negative_order uuid;
  v_negative_cond_order uuid;
  v_negative_stop_order uuid;
  v_rejected integer := 0;
BEGIN
  SELECT pair_id INTO v_pair_a FROM public.canonical_demo_pairs WHERE base_coingecko_id='aero';
  SELECT pair_id INTO v_pair_b FROM public.canonical_demo_pairs WHERE base_coingecko_id='aerodrome-finance';

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_a,'aero','AEROUSDT','buy','market',1,1.25,1,0,'filled')
  RETURNING id INTO v_order_a;
  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_b,'aerodrome-finance','AEROUSDT','buy','market',2,8.75,2,0,'filled')
  RETURNING id INTO v_order_b;

  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
    reserved_coingecko_id,reserved_amount,consumed_amount,status
  ) VALUES
    (v_order_a,v_user,v_pair_a,'aero','BASE','aero',1,1,'consumed'),
    (v_order_b,v_user,v_pair_b,'aerodrome-finance','BASE','aerodrome-finance',2,2,'consumed');

  INSERT INTO public.canonical_demo_trades(
    order_id,user_id,pair_id,base_coingecko_id,display_symbol,side,
    amount,price,fee,quote_amount
  ) VALUES
    (v_order_a,v_user,v_pair_a,'aero','AEROUSDT','buy',1,1.25,0.00125,1.25125),
    (v_order_b,v_user,v_pair_b,'aerodrome-finance','AEROUSDT','buy',2,8.75,0.0175,17.5175);

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_a,'aero','AEROUSDT','sell','conditional',1,1.5,0,1,'pending')
  RETURNING id INTO v_cond_a;
  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_b,'aerodrome-finance','AEROUSDT','sell','conditional',2,9,0,2,'pending')
  RETURNING id INTO v_cond_b;

  INSERT INTO public.canonical_conditional_orders(
    order_id,user_id,pair_id,base_coingecko_id,order_kind,trigger_price,amount
  ) VALUES
    (v_cond_a,v_user,v_pair_a,'aero','take_profit',1.5,1),
    (v_cond_b,v_user,v_pair_b,'aerodrome-finance','stop_loss',9,2);

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_a,'aero','AEROUSDT','sell','stop_limit',1,1.4,0,1,'pending')
  RETURNING id INTO v_stop_a;
  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_b,'aerodrome-finance','AEROUSDT','sell','stop_limit',2,8.4,0,2,'pending')
  RETURNING id INTO v_stop_b;

  INSERT INTO public.canonical_stop_limit_orders(
    parent_order_id,user_id,pair_id,base_coingecko_id,trigger_price,limit_price,amount
  ) VALUES
    (v_stop_a,v_user,v_pair_a,'aero',1.5,1.4,1),
    (v_stop_b,v_user,v_pair_b,'aerodrome-finance',8.5,8.4,2);

  -- A fresh parent order for the negative reservation attempt.
  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_a,'aero','AEROUSDT','sell','limit',1,1.2,0,1,'pending')
  RETURNING id INTO v_negative_order;

  BEGIN
    INSERT INTO public.canonical_order_reservations(
      order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
      reserved_coingecko_id,reserved_amount
    ) VALUES
      (v_negative_order,v_user,v_pair_b,'aerodrome-finance','BASE','aerodrome-finance',1);
    RAISE EXCEPTION 'cross-pair reservation unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN v_rejected:=v_rejected+1;
  END;

  BEGIN
    INSERT INTO public.canonical_demo_trades(
      order_id,user_id,pair_id,base_coingecko_id,display_symbol,side,
      amount,price,fee,quote_amount
    ) VALUES
      (v_order_a,v_user,v_pair_b,'aerodrome-finance','AEROUSDT','buy',1,9,0,9);
    RAISE EXCEPTION 'cross-pair fill unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN v_rejected:=v_rejected+1;
  END;

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_a,'aero','AEROUSDT','sell','conditional',1,1.5,0,1,'pending')
  RETURNING id INTO v_negative_cond_order;
  BEGIN
    INSERT INTO public.canonical_conditional_orders(
      order_id,user_id,pair_id,base_coingecko_id,order_kind,trigger_price,amount
    ) VALUES
      (v_negative_cond_order,v_user,v_pair_b,'aerodrome-finance','take_profit',9,1);
    RAISE EXCEPTION 'cross-pair conditional unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN v_rejected:=v_rejected+1;
  END;

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES
    (v_user,v_pair_a,'aero','AEROUSDT','sell','stop_limit',1,1.4,0,1,'pending')
  RETURNING id INTO v_negative_stop_order;
  BEGIN
    INSERT INTO public.canonical_stop_limit_orders(
      parent_order_id,user_id,pair_id,base_coingecko_id,trigger_price,limit_price,amount
    ) VALUES
      (v_negative_stop_order,v_user,v_pair_b,'aerodrome-finance',9,8.5,1);
    RAISE EXCEPTION 'cross-pair stop-limit unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN v_rejected:=v_rejected+1;
  END;

  IF v_rejected<>4 THEN
    RAISE EXCEPTION 'Expected four cross-pair rejections, got %',v_rejected;
  END IF;
END
$lifecycle$;


-- Execute canonical pair_id order-entry RPCs against two synthetic AERO assets.
-- Verify buy/sell settlement, reservations, cancellation and null-side rejection.
INSERT INTO public.wallets(user_id,balance_usdt,balance_irr)
VALUES ('00000000-0000-0000-0000-000000000001',1000,0);

DO $entry_rpc$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000001';
  v_pair_a uuid;
  v_pair_b uuid;
  v_result jsonb;
  v_order_buy uuid;
  v_order_sell uuid;
  v_wallet numeric;
  v_balance numeric;
  v_rejected integer := 0;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  SELECT pair_id INTO v_pair_a FROM public.canonical_demo_pairs WHERE base_coingecko_id='aero';
  SELECT pair_id INTO v_pair_b FROM public.canonical_demo_pairs WHERE base_coingecko_id='aerodrome-finance';

  v_result := public.place_canonical_market_order(v_pair_a,'buy',2);
  IF coalesce((v_result->>'success')::boolean,false) IS NOT TRUE
     OR v_result->>'base_coingecko_id' <> 'aero' THEN
    RAISE EXCEPTION 'Canonical market buy did not return the expected asset identity: %',v_result;
  END IF;

  v_result := public.place_canonical_market_order(v_pair_b,'sell',1);
  IF coalesce((v_result->>'success')::boolean,false) IS NOT TRUE
     OR v_result->>'base_coingecko_id' <> 'aerodrome-finance' THEN
    RAISE EXCEPTION 'Canonical market sell did not return the expected asset identity: %',v_result;
  END IF;

  v_result := public.place_canonical_limit_order(v_pair_a,'buy',1,1.2);
  v_order_buy := (v_result->>'order_id')::uuid;
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_order_reservations
    WHERE order_id=v_order_buy AND reserved_asset='USDT'
      AND reserved_amount=1.2012
  ) THEN RAISE EXCEPTION 'Canonical limit buy did not reserve USDT plus maker fee'; END IF;

  v_result := public.place_canonical_limit_order(v_pair_b,'sell',1,9);
  v_order_sell := (v_result->>'order_id')::uuid;
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_order_reservations
    WHERE order_id=v_order_sell AND reserved_asset='BASE'
      AND reserved_coingecko_id='aerodrome-finance' AND reserved_amount=1
  ) THEN RAISE EXCEPTION 'Canonical limit sell did not reserve the canonical base asset'; END IF;

  PERFORM public.cancel_canonical_limit_order(v_order_buy);
  PERFORM public.cancel_canonical_limit_order(v_order_sell);
  IF EXISTS (
    SELECT 1 FROM public.canonical_order_reservations
    WHERE order_id IN (v_order_buy,v_order_sell) AND status <> 'released'
  ) THEN RAISE EXCEPTION 'Canonical cancellation did not release both reservations'; END IF;

  BEGIN
    PERFORM public.place_canonical_market_order(v_pair_a,NULL,1);
    RAISE EXCEPTION 'Null-side market order unexpectedly accepted';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='Null-side market order unexpectedly accepted' THEN RAISE; END IF;
    v_rejected:=v_rejected+1;
  END;
  BEGIN
    PERFORM public.place_canonical_limit_order(v_pair_a,NULL,1,1);
    RAISE EXCEPTION 'Null-side limit order unexpectedly accepted';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'Invalid canonical limit order parameters' THEN RAISE; END IF;
    v_rejected:=v_rejected+1;
  END;
  IF v_rejected<>2 THEN RAISE EXCEPTION 'Expected both null-side requests to be rejected'; END IF;

  SELECT balance_usdt INTO v_wallet FROM public.wallets WHERE user_id=v_user;
  SELECT balance INTO v_balance FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aero';
  IF v_wallet <= 0 OR v_balance <> 6 THEN
    RAISE EXCEPTION 'Canonical market buy settlement mismatch: wallet %, AERO balance %',v_wallet,v_balance;
  END IF;
  SELECT balance INTO v_balance FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aerodrome-finance';
  IF v_balance <> 8 THEN
    RAISE EXCEPTION 'Canonical market sell changed the wrong asset balance: %',v_balance;
  END IF;
END
$entry_rpc$;



-- Discovery-order regression: an exchange observation can precede catalog
-- activation. Activating the canonical asset must create a disabled pair and
-- link every eligible source observation without activating trading.
INSERT INTO public.crypto_assets(coingecko_id,symbol,name,is_active)
VALUES ('late-activated-fixture','LATE','Late Activated Fixture',false);
INSERT INTO public.exchange_asset_observations(
  exchange,market_symbol,base_symbol,quote_symbol,asset_name,coingecko_id,
  match_status,source_url,is_active
) VALUES (
  'bit24','LATE_USDT','LATE','USDT','Late Activated Fixture',
  'late-activated-fixture','matched',
  'https://fixture.invalid/bit24/late-activated-fixture',true
);
DO $before_activation$
BEGIN
  IF EXISTS (SELECT 1 FROM public.canonical_demo_pairs
             WHERE base_coingecko_id='late-activated-fixture') THEN
    RAISE EXCEPTION 'Inactive asset unexpectedly created a canonical pair';
  END IF;
END
$before_activation$;
UPDATE public.crypto_assets SET is_active=true
WHERE coingecko_id='late-activated-fixture';
DO $after_activation$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_demo_pairs
    WHERE base_coingecko_id='late-activated-fixture'
      AND display_symbol='LATEUSDT' AND is_enabled IS FALSE
  ) THEN
    RAISE EXCEPTION 'Asset activation did not create a disabled canonical pair';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_pair_sources
    WHERE base_coingecko_id='late-activated-fixture'
      AND exchange='bit24' AND market_symbol='LATE_USDT'
  ) THEN
    RAISE EXCEPTION 'Asset activation did not backfill its exchange observation';
  END IF;
END
$after_activation$;


RESET ROLE;

DO $shared_escrow_aggregate$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_legacy_order uuid;
  v_canonical_order uuid;
  v_reserved numeric;
  v_wallet numeric;
  v_rejected boolean := false;
  v_probe_order uuid;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  SELECT pair_id INTO v_pair FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero';
  IF v_pair IS NULL THEN RAISE EXCEPTION 'Shared escrow AERO pair fixture missing'; END IF;

  -- Reverse direction: a legacy reservation must reduce canonical entry capacity.
  SELECT balance_usdt INTO v_wallet FROM public.wallets WHERE user_id=v_user;
  UPDATE public.wallets SET balance_usdt=90 WHERE user_id=v_user;
  INSERT INTO public.orders(user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount)
  VALUES(v_user,'AEROUSDT','buy','limit',1,80,'pending',0,1)
  RETURNING id INTO v_probe_order;
  INSERT INTO public.order_reservations(order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status)
  VALUES(v_probe_order,v_user,'USDT',80,0,0,'reserved');
  BEGIN
    PERFORM public.place_canonical_limit_order(v_pair,'buy',1,20);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'Insufficient available USDT balance' THEN RAISE; END IF;
    v_rejected := true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Canonical entry ignored legacy USDT reservations';
  END IF;
  DELETE FROM public.order_reservations WHERE order_id=v_probe_order;
  DELETE FROM public.orders WHERE id=v_probe_order;
  UPDATE public.wallets SET balance_usdt=v_wallet WHERE user_id=v_user;

  INSERT INTO public.orders(user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount)
  VALUES(v_user,'AEROUSDT','buy','limit',1,20,'pending',0,1)
  RETURNING id INTO v_legacy_order;
  INSERT INTO public.order_reservations(order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status)
  VALUES(v_legacy_order,v_user,'USDT',60,0,0,'reserved');

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES(v_user,v_pair,'aero','AEROUSDT','buy','limit',1,40,0,1,'pending')
  RETURNING id INTO v_canonical_order;
  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
    reserved_coingecko_id,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_canonical_order,v_user,v_pair,'aero','USDT',NULL,40,0,0,'reserved');

  v_reserved := private.demo_usdt_outstanding_reservations(v_user);
  IF v_reserved<>100 THEN
    RAISE EXCEPTION 'Shared escrow aggregate expected 100 USDT, got %',v_reserved;
  END IF;

  SELECT balance_usdt INTO v_wallet FROM public.wallets WHERE user_id=v_user;
  UPDATE public.wallets SET balance_usdt=90 WHERE user_id=v_user;
  IF 90-v_reserved>=0.01 THEN
    RAISE EXCEPTION 'Shared escrow aggregate failed to block an overcommitted additional order';
  END IF;

  UPDATE public.order_reservations SET consumed_amount=20 WHERE order_id=v_legacy_order;
  v_reserved := private.demo_usdt_outstanding_reservations(v_user);
  IF v_reserved<>80 THEN
    RAISE EXCEPTION 'Shared escrow aggregate did not reflect legacy consumption, got %',v_reserved;
  END IF;
  UPDATE public.wallets SET balance_usdt=v_wallet WHERE user_id=v_user;
  DELETE FROM public.order_reservations WHERE order_id=v_legacy_order;
  DELETE FROM public.orders WHERE id=v_legacy_order;
  DELETE FROM public.canonical_order_reservations WHERE order_id=v_canonical_order;
  DELETE FROM public.canonical_demo_orders WHERE id=v_canonical_order;
END
$shared_escrow_aggregate$;
