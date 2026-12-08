\set ON_ERROR_STOP on
DO $$
DECLARE
  v_pair_a uuid := '11111111-1111-4111-8111-111111111111';
  v_pair_b uuid := '22222222-2222-4222-8222-222222222222';
  v_user_a uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  v_user_b uuid := 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  v_order uuid := '33333333-3333-4333-8333-333333333333';
  v_reservation uuid := '44444444-4444-4444-8444-444444444444';
  v_count integer;
BEGIN
  INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,display_symbol,is_enabled)
  VALUES (v_pair_a,'asset-alpha','DUPUSDT',true),(v_pair_b,'asset-beta','DUPUSDT',true);

  INSERT INTO public.canonical_provider_asset_mappings
    (mapping_id,provider_key,provider_asset_id,network_key,pair_id,status,source_reference,reviewed_at)
  VALUES
    ('aaaaaaaa-1111-4111-8111-111111111111','coingecko','asset-alpha','',v_pair_a,'verified','fixture:coingecko/asset-alpha',now()),
    ('bbbbbbbb-2222-4222-8222-222222222222','coingecko','asset-beta','',v_pair_b,'verified','fixture:coingecko/asset-beta',now()),
    ('cccccccc-3333-4333-8333-333333333333','exampleexchange','native-alpha-123','network-a',v_pair_a,'verified','fixture:exampleexchange/native-alpha-123',now()),
    ('dddddddd-4444-4444-8444-444444444444','exampleexchange','native-alpha-123','network-b',v_pair_b,'verified','fixture:exampleexchange/native-alpha-123/network-b',now());

  INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
  VALUES ('aaaaaaaa-1111-4111-8111-111111111111',v_pair_a,0.000000000000000000000001,'coingecko','asset-alpha',now()),
         ('bbbbbbbb-2222-4222-8222-222222222222',v_pair_b,12.5,'coingecko','asset-beta',now()),
         ('cccccccc-3333-4333-8333-333333333333',v_pair_a,1.25,'exampleexchange','native-alpha-123',now());

  -- A mapping's exact pair/provider/native ID tuple is mandatory.
  BEGIN
    INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
    VALUES ('cccccccc-3333-4333-8333-333333333333',v_pair_b,1.25,'exampleexchange','native-alpha-123',now());
    RAISE EXCEPTION 'Wrong-pair provider-native quote unexpectedly accepted';
  EXCEPTION WHEN check_violation OR foreign_key_violation THEN NULL;
  END;

  -- Unverified and disabled mappings must never authorize quote ingestion.
  INSERT INTO public.canonical_provider_asset_mappings
    (mapping_id,provider_key,provider_asset_id,network_key,pair_id,status,source_reference)
  VALUES
    ('eeeeeeee-5555-4555-8555-555555555555','exampleexchange','pending-native','',v_pair_a,'pending','fixture:pending'),
    ('ffffffff-6666-4666-8666-666666666666','exampleexchange','disabled-native','',v_pair_a,'disabled','fixture:disabled');
  BEGIN
    INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
    VALUES ('eeeeeeee-5555-4555-8555-555555555555',v_pair_a,1,'exampleexchange','pending-native',now());
    RAISE EXCEPTION 'Pending mapping unexpectedly authorized a quote';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
    VALUES ('ffffffff-6666-4666-8666-666666666666',v_pair_a,1,'exampleexchange','disabled-native',now());
    RAISE EXCEPTION 'Disabled mapping unexpectedly authorized a quote';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  INSERT INTO public.canonical_demo_wallets(user_id,balance)
  VALUES (v_user_a,100),(v_user_b,50);
  INSERT INTO public.canonical_asset_balances(user_id,coingecko_id,balance)
  VALUES (v_user_a,'asset-alpha',2),(v_user_b,'asset-alpha',3);

  INSERT INTO public.canonical_demo_orders(id,user_id,pair_id,base_coingecko_id,side,order_type,amount,remaining_amount,status,idempotency_key)
  VALUES (v_order,v_user_a,v_pair_a,'asset-alpha','sell','limit',1,1,'pending','33333333-3333-4333-8333-333333333334');

  INSERT INTO public.canonical_order_reservations(id,order_id,user_id,pair_id,purpose,reserved_asset,reserved_coingecko_id,reserved_amount,status)
  VALUES (v_reservation,v_order,v_user_a,v_pair_a,'order_funds','BASE','asset-alpha',0.5,'reserved');

  INSERT INTO public.canonical_demo_trades(order_id,user_id,pair_id,base_coingecko_id,side,amount,price,fee,quote_amount,idempotency_key)
  VALUES (v_order,v_user_a,v_pair_a,'asset-alpha','sell',0.25,2,0.001,0.5,'fill:test-1');

  INSERT INTO public.canonical_demo_ledger_entries(user_id,order_id,trade_id,asset_key,entry_type,amount,idempotency_key)
  SELECT v_user_a,v_order,t.id,'asset-alpha','trade',-0.25,'ledger:test-1'
  FROM public.canonical_demo_trades t WHERE t.idempotency_key='fill:test-1';

  -- A ledger entry cannot point to another owner's order or trade.
  BEGIN
    INSERT INTO public.canonical_demo_ledger_entries(user_id,order_id,asset_key,entry_type,amount,idempotency_key)
    VALUES (v_user_b,v_order,'USDT','adjustment',-0.01,'ledger:wrong-order-owner');
    RAISE EXCEPTION 'Cross-owner ledger/order link unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN NULL; END;

  BEGIN
    INSERT INTO public.canonical_demo_ledger_entries(user_id,trade_id,asset_key,entry_type,amount,idempotency_key)
    SELECT v_user_b,id,'USDT','adjustment',-0.01,'ledger:wrong-trade-owner'
      FROM public.canonical_demo_trades WHERE idempotency_key='fill:test-1';
    RAISE EXCEPTION 'Cross-owner ledger/trade link unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation OR check_violation THEN NULL; END;

  -- Append-only ledger must reject every destructive mutation path.
  BEGIN
    UPDATE public.canonical_demo_ledger_entries
       SET amount = -0.5
     WHERE idempotency_key = 'ledger:test-1';
    RAISE EXCEPTION 'Ledger UPDATE unexpectedly succeeded';
  EXCEPTION WHEN SQLSTATE '55000' THEN NULL; END;

  BEGIN
    DELETE FROM public.canonical_demo_ledger_entries
     WHERE idempotency_key = 'ledger:test-1';
    RAISE EXCEPTION 'Ledger DELETE unexpectedly succeeded';
  EXCEPTION WHEN SQLSTATE '55000' THEN NULL; END;

  BEGIN
    TRUNCATE TABLE public.canonical_demo_ledger_entries;
    RAISE EXCEPTION 'Ledger TRUNCATE unexpectedly succeeded';
  EXCEPTION WHEN SQLSTATE '55000' THEN NULL; END;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
     WHERE tgrelid = 'public.canonical_demo_ledger_entries'::regclass
       AND tgname = 'canonical_demo_ledger_no_row_mutation'
       AND NOT tgisinternal
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_trigger
     WHERE tgrelid = 'public.canonical_demo_ledger_entries'::regclass
       AND tgname = 'canonical_demo_ledger_no_truncate'
       AND NOT tgisinternal
  ) THEN
    RAISE EXCEPTION 'Append-only ledger mutation guards are missing';
  END IF;

  -- Reservation status must not contradict its consumed/released arithmetic.
  BEGIN
    INSERT INTO public.canonical_order_reservations(order_id,user_id,pair_id,purpose,reserved_asset,reserved_coingecko_id,reserved_amount,consumed_amount,released_amount,status)
    VALUES (v_order,v_user_a,v_pair_a,'conditional_exit','BASE','asset-alpha',1,0.1,0,'reserved');
    RAISE EXCEPTION 'Reserved status with consumed funds unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL; END;

  BEGIN
    INSERT INTO public.canonical_order_reservations(order_id,user_id,pair_id,purpose,reserved_asset,reserved_coingecko_id,reserved_amount,consumed_amount,released_amount,status)
    VALUES (v_order,v_user_a,v_pair_a,'conditional_exit','BASE','asset-alpha',1,0.5,0,'consumed');
    RAISE EXCEPTION 'Consumed status with remaining funds unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL; END;

  BEGIN
    INSERT INTO public.canonical_order_reservations(order_id,user_id,pair_id,purpose,reserved_asset,reserved_coingecko_id,reserved_amount,consumed_amount,released_amount,status)
    VALUES (v_order,v_user_a,v_pair_a,'conditional_exit','BASE','asset-alpha',1,0.5,0.25,'released');
    RAISE EXCEPTION 'Released status with unaccounted remainder unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL; END;

  -- Structural gates: all 10 relations have RLS; write privileges are not granted.
  SELECT count(*) INTO v_count
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='public'
    AND c.relname IN ('canonical_demo_pairs','canonical_provider_asset_mappings','canonical_market_quotes','canonical_demo_wallets',
      'canonical_asset_balances','canonical_demo_orders','canonical_order_outbox','canonical_order_reservations',
      'canonical_conditional_orders','canonical_stop_limit_orders','canonical_demo_trades',
      'canonical_demo_ledger_entries')
    AND c.relrowsecurity;
  IF v_count <> 12 THEN RAISE EXCEPTION 'Expected RLS on 12 canonical tables, got %',v_count; END IF;
  IF has_table_privilege('authenticated','public.canonical_demo_orders','INSERT')
     OR has_table_privilege('authenticated','public.canonical_demo_wallets','UPDATE')
     OR has_table_privilege('anon','public.canonical_demo_pairs','SELECT') THEN
    RAISE EXCEPTION 'Unexpected client table privilege';
  END IF;

  -- Negative constraints must reject invalid accounting and lifecycle state.
  BEGIN
    INSERT INTO public.canonical_demo_wallets(user_id,balance) VALUES ('cccccccc-cccc-4ccc-8ccc-cccccccccccc',-1);
    RAISE EXCEPTION 'Negative wallet balance unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL; END;

  BEGIN
    INSERT INTO public.canonical_order_reservations(order_id,user_id,pair_id,purpose,reserved_asset,reserved_coingecko_id,reserved_amount,consumed_amount,released_amount,status)
    VALUES (v_order,v_user_a,v_pair_a,'conditional_exit','BASE','asset-alpha',1,0.8,0.3,'reserved');
    RAISE EXCEPTION 'Over-consumed reservation unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL; END;

  BEGIN
    INSERT INTO public.canonical_demo_orders(user_id,pair_id,base_coingecko_id,side,order_type,amount,filled_amount,remaining_amount,status,idempotency_key)
    VALUES (v_user_a,v_pair_a,'asset-alpha','buy','market',1,0.5,0.6,'pending','33333333-3333-4333-8333-333333333335');
    RAISE EXCEPTION 'Inconsistent order remainder unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL; END;

  BEGIN
    INSERT INTO public.canonical_demo_trades(order_id,user_id,pair_id,base_coingecko_id,side,amount,price,fee,quote_amount,idempotency_key)
    VALUES (v_order,v_user_a,v_pair_a,'asset-alpha','sell',0.25,2,0.001,0.5,'fill:test-1');
    RAISE EXCEPTION 'Duplicate fill idempotency key unexpectedly accepted';
  EXCEPTION WHEN unique_violation THEN NULL; END;
END $$;


-- Adapter/schema contract: every selected lifecycle display/diagnostic column exists.
DO $contract$
DECLARE
  v_missing text;
BEGIN
  SELECT string_agg(required.table_name || '.' || required.column_name, ', ' ORDER BY required.table_name, required.column_name)
    INTO v_missing
  FROM (VALUES
    ('canonical_demo_orders','display_symbol'),
    ('canonical_demo_trades','display_symbol'),
    ('canonical_conditional_orders','last_error'),
    ('canonical_stop_limit_orders','last_error')
  ) AS required(table_name,column_name)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns c
    WHERE c.table_schema='public'
      AND c.table_name=required.table_name
      AND c.column_name=required.column_name
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'Canonical adapter/schema contract missing columns: %', v_missing;
  END IF;
END $contract$;

-- RLS must expose only the authenticated user's wallet/balances/orders.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
DO $$
DECLARE v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.canonical_demo_wallets;
  IF v_count <> 1 THEN RAISE EXCEPTION 'Wallet RLS leak or missing owner row: %',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_asset_balances;
  IF v_count <> 1 THEN RAISE EXCEPTION 'Asset balance RLS leak or missing owner row: %',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_demo_orders;
  IF v_count <> 1 THEN RAISE EXCEPTION 'Order RLS leak or missing owner row: %',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_demo_pairs;
  IF v_count <> 2 THEN RAISE EXCEPTION 'Authenticated pair catalog read failed: %',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_provider_asset_mappings;
  IF v_count <> 4 THEN RAISE EXCEPTION 'Only verified provider mappings should be visible: %',v_count; END IF;
END $$;
RESET ROLE;


-- Placement keys must be present and canonical UUIDs at the database boundary.
DO $required_key$
DECLARE
  v_pair uuid := '11111111-1111-4111-8111-111111111111';
  v_user uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
BEGIN
  BEGIN
    INSERT INTO public.canonical_demo_orders(user_id,pair_id,base_coingecko_id,side,order_type,amount,remaining_amount,status,idempotency_key)
    VALUES (v_user,v_pair,'asset-alpha','buy','market',0.1,0.1,'pending',NULL);
    RAISE EXCEPTION 'NULL idempotency key unexpectedly accepted';
  EXCEPTION WHEN not_null_violation THEN NULL;
  END;
  BEGIN
    INSERT INTO public.canonical_demo_orders(user_id,pair_id,base_coingecko_id,side,order_type,amount,remaining_amount,status,idempotency_key)
    VALUES (v_user,v_pair,'asset-alpha','buy','market',0.1,0.1,'pending','not-a-uuid');
    RAISE EXCEPTION 'Malformed idempotency key unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END;
$required_key$;

-- Request idempotency is scoped to the owner: same key may exist for another
-- user, but one owner cannot create two distinct orders with the same key.
DO $idempotency$
DECLARE
  v_pair uuid := '11111111-1111-4111-8111-111111111111';
  v_user_a uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  v_user_b uuid := 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  v_key text := '55555555-5555-4555-8555-555555555555';
BEGIN
  INSERT INTO public.canonical_demo_orders(user_id,pair_id,base_coingecko_id,side,order_type,amount,remaining_amount,status,idempotency_key)
  VALUES (v_user_a,v_pair,'asset-alpha','buy','market',0.1,0.1,'pending',v_key);
  INSERT INTO public.canonical_demo_orders(user_id,pair_id,base_coingecko_id,side,order_type,amount,remaining_amount,status,idempotency_key)
  VALUES (v_user_b,v_pair,'asset-alpha','buy','market',0.1,0.1,'pending',v_key);

  BEGIN
    INSERT INTO public.canonical_demo_orders(user_id,pair_id,base_coingecko_id,side,order_type,amount,remaining_amount,status,idempotency_key)
    VALUES (v_user_a,v_pair,'asset-alpha','sell','market',0.2,0.2,'pending',v_key);
    RAISE EXCEPTION 'Duplicate owner-scoped order request key unexpectedly accepted';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;
END;
$idempotency$;

SELECT 'canonical pair schema prototype: PASS' AS result;
