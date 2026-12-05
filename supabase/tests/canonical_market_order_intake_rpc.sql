\set ON_ERROR_STOP on
-- Runs only against the disposable canonical schema rehearsal.
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,display_symbol,is_enabled)
VALUES
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','asset-market-intake','MKTUSDT',true),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee2','asset-market-stale','STALEUSDT',true),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee3','asset-market-disabled','OFFUSDT',false);
INSERT INTO public.canonical_provider_asset_mappings
  (mapping_id,provider_key,provider_asset_id,network_key,pair_id,status,source_reference,reviewed_at)
VALUES
 ('aeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','coingecko','asset-market-intake','',
  'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','verified','fixture:asset-market-intake',clock_timestamp()),
 ('aeeeeeee-eeee-4eee-8eee-eeeeeeeeeee2','coingecko','asset-market-stale','',
  'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee2','verified','fixture:asset-market-stale',clock_timestamp()),
 ('aeeeeeee-eeee-4eee-8eee-eeeeeeeeeee3','coingecko','asset-market-disabled','',
  'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee3','verified','fixture:asset-market-disabled',clock_timestamp());
INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
VALUES
 ('aeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1',10,'coingecko','asset-market-intake',clock_timestamp()),
 ('aeeeeeee-eeee-4eee-8eee-eeeeeeeeeee2','eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee2',10,'coingecko','asset-market-stale',clock_timestamp()-interval '2 minutes'),
 ('aeeeeeee-eeee-4eee-8eee-eeeeeeeeeee3','eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee3',10,'coingecko','asset-market-disabled',clock_timestamp());
INSERT INTO public.canonical_asset_balances(user_id,coingecko_id,balance)
VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','asset-market-intake',2);
-- The schema/RLS rehearsal already seeded this owner's wallet (balance 50).
-- Give the independent second-owner request a deterministic quote budget; this
-- test verifies owner-scoped idempotency, not the separate insufficient-funds path.
DO $market_second_owner_wallet_fixture$
DECLARE v_rows integer;
BEGIN
  UPDATE public.canonical_demo_wallets
     SET balance=100
   WHERE user_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  GET DIAGNOSTICS v_rows=ROW_COUNT;
  IF v_rows<>1 THEN
    RAISE EXCEPTION 'Expected exactly one second-owner demo wallet fixture, updated %',v_rows;
  END IF;
END;
$market_second_owner_wallet_fixture$;

DO $market_security$
DECLARE
  v_definer boolean;
  v_config text[];
BEGIN
  SELECT p.prosecdef,p.proconfig INTO v_definer,v_config
    FROM pg_proc p
   WHERE p.oid='public.place_canonical_market_order(uuid,text,text,uuid)'::regprocedure;
  IF v_definer IS DISTINCT FROM true
     OR NOT ('search_path=pg_catalog, public'=ANY(COALESCE(v_config,ARRAY[]::text[]))) THEN
    RAISE EXCEPTION 'Market RPC security-definer/search_path contract failed';
  END IF;
  IF has_function_privilege('anon','public.place_canonical_market_order(uuid,text,text,uuid)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.place_canonical_market_order(uuid,text,text,uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'Market RPC execute grants are incorrect';
  END IF;
END;
$market_security$;

SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
DO $market_buy$
DECLARE
  v_first jsonb;
  v_replay jsonb;
  v_order uuid;
  v_count integer;
  v_reserved numeric(50,24);
BEGIN
  v_first:=public.place_canonical_market_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','2.0000',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11'
  );
  IF v_first->>'success'<>'true' OR v_first->>'status'<>'pending'
     OR v_first->>'replayed'<>'false'
     OR v_first->>'max_slippage_bps'<>'100'
     OR v_first->>'reserved_asset'<>'USDT'
     OR v_first->>'reserved_amount'<>'20.200000000000000000000000' THEN
    RAISE EXCEPTION 'Market buy intake response mismatch: %',v_first;
  END IF;
  v_order:=(v_first->>'order_id')::uuid;

  v_replay:=public.place_canonical_market_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','2.0000',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11'
  );
  IF v_replay->>'replayed'<>'true' OR (v_replay->>'order_id')::uuid<>v_order THEN
    RAISE EXCEPTION 'Same-payload Market retry did not replay original order: %',v_replay;
  END IF;

  BEGIN
    PERFORM public.place_canonical_market_order(
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','2.0001',
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11'
    );
    RAISE EXCEPTION 'Changed-payload Market retry unexpectedly succeeded';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  SELECT count(*) INTO v_count FROM public.canonical_demo_orders
   WHERE user_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
     AND idempotency_key='eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11';
  IF v_count<>1 THEN RAISE EXCEPTION 'Market replay created duplicate orders: %',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_order_reservations WHERE order_id=v_order;
  IF v_count<>1 THEN RAISE EXCEPTION 'Market buy must create exactly one reservation'; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_demo_ledger_entries
   WHERE order_id=v_order AND entry_type='reserve';
  IF v_count<>1 THEN RAISE EXCEPTION 'Market buy must create exactly one reserve ledger entry'; END IF;
  SELECT reserved_amount INTO v_reserved FROM public.canonical_order_reservations WHERE order_id=v_order;
  IF v_reserved<>20.2 THEN RAISE EXCEPTION 'Market buy reserve amount mismatch: %',v_reserved; END IF;
END;
$market_buy$;

-- Reusing another owner's key must create an independent request, not replay
-- or disclose the first owner's order. The second owner has its own quote wallet.
DO $market_cross_owner_key$
DECLARE
  v_result jsonb;
  v_order uuid;
  v_owner uuid;
  v_count integer;
BEGIN
  PERFORM set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
  v_result:=public.place_canonical_market_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','2.0000',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11'
  );
  IF v_result->>'success'<>'true' OR v_result->>'status'<>'pending'
     OR v_result->>'replayed'<>'false' THEN
    RAISE EXCEPTION 'Cross-owner key reuse must create a separate Market order: %',v_result;
  END IF;
  v_order:=(v_result->>'order_id')::uuid;
  SELECT user_id INTO v_owner FROM public.canonical_demo_orders WHERE id=v_order;
  IF v_owner IS DISTINCT FROM 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'::uuid THEN
    RAISE EXCEPTION 'Cross-owner Market order has wrong owner: %',v_owner;
  END IF;
  -- Authenticated RLS intentionally hides the first owner's row here.
  -- Verify the second owner's row within this session; the schema rehearsal
  -- separately proves the unique key is scoped by (user_id, idempotency_key).
  SELECT count(*) INTO v_count FROM public.canonical_demo_orders
   WHERE user_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'
     AND idempotency_key='eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11';
  IF v_count<>1 THEN
    RAISE EXCEPTION 'Second owner should see exactly its own idempotent order; found %',v_count;
  END IF;
  PERFORM set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
END;
$market_cross_owner_key$;

DO $market_sell$
DECLARE
  v_result jsonb;
  v_order uuid;
  v_asset text;
  v_amount numeric(50,24);
BEGIN
  v_result:=public.place_canonical_market_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','sell','0.5000',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee12'
  );
  v_order:=(v_result->>'order_id')::uuid;
  SELECT reserved_asset,reserved_amount INTO v_asset,v_amount
    FROM public.canonical_order_reservations WHERE order_id=v_order;
  IF v_result->>'status'<>'pending' OR v_asset<>'BASE' OR v_amount<>0.5 THEN
    RAISE EXCEPTION 'Market sell must reserve exact base quantity: %, %, %',v_result,v_asset,v_amount;
  END IF;
END;
$market_sell$;

DO $market_reject$
BEGIN
  BEGIN
    PERFORM public.place_canonical_market_order(
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee2','buy','1',
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee13'
    );
    RAISE EXCEPTION 'Stale Market quote unexpectedly accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.place_canonical_market_order(
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee3','buy','1',
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee14'
    );
    RAISE EXCEPTION 'Disabled Market pair unexpectedly accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.place_canonical_market_order(
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','9',
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee15'
    );
    RAISE EXCEPTION 'Insufficient USDT Market order unexpectedly accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE 'Insufficient available USDT%' THEN RAISE; END IF;
  END;
  IF EXISTS (
    SELECT 1 FROM public.canonical_demo_orders
     WHERE idempotency_key IN (
       'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee13',
       'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee14',
       'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee15'
     )
  ) THEN
    RAISE EXCEPTION 'Rejected Market intake left a durable order behind';
  END IF;
END;
$market_reject$;

DO $market_input_and_base_boundary$
BEGIN
  BEGIN
    PERFORM public.place_canonical_market_order(
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','1e2',
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee18'
    );
    RAISE EXCEPTION 'Scientific-notation Market amount unexpectedly accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;

  BEGIN
    -- The prior sell reserved 0.5 BASE from a balance of 2; only 1.5 remains.
    PERFORM public.place_canonical_market_order(
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','sell','1.5001',
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee19'
    );
    RAISE EXCEPTION 'Market sell exceeding available base unexpectedly accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM NOT LIKE 'Insufficient available base asset%' THEN RAISE; END IF;
  END;

  IF EXISTS (
    SELECT 1 FROM public.canonical_demo_orders
     WHERE idempotency_key IN (
       'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee18',
       'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee19'
     )
  ) THEN
    RAISE EXCEPTION 'Rejected Market boundary request left a durable order behind';
  END IF;
END;
$market_input_and_base_boundary$;

-- Change provider mapping as the disposable database owner, outside PL/pgSQL.
RESET ROLE;
UPDATE public.canonical_provider_asset_mappings
   SET status='disabled', reviewed_at=NULL
 WHERE mapping_id='aeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1';
SET ROLE authenticated;
DO $market_disabled_mapping_reject$
BEGIN
  BEGIN
    PERFORM public.place_canonical_market_order(
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','1',
      'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee17'
    );
    RAISE EXCEPTION 'Market order used a quote after its mapping was disabled';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  IF EXISTS (
    SELECT 1 FROM public.canonical_demo_orders
     WHERE idempotency_key='eeeeeeee-eeee-4eee-8eee-eeeeeeeeee17'
  ) THEN
    RAISE EXCEPTION 'Disabled mapping Market intake left a durable order behind';
  END IF;
END;
$market_disabled_mapping_reject$;

SELECT set_config('request.jwt.claim.sub','',false);
DO $market_unauthenticated$
BEGIN
  PERFORM public.place_canonical_market_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','1',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee16'
  );
  RAISE EXCEPTION 'Unauthenticated Market intake unexpectedly succeeded';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END;
$market_unauthenticated$;
RESET ROLE;

-- Outbox is intentionally not readable by client roles; inspect it as the
-- disposable database owner only after leaving authenticated role.
DO $market_outbox_verify$
DECLARE
  v_order uuid;
  v_count integer;
BEGIN
  SELECT id INTO v_order FROM public.canonical_demo_orders
   WHERE user_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
     AND idempotency_key='eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11';
  SELECT count(*) INTO v_count FROM public.canonical_order_outbox WHERE order_id=v_order;
  IF v_count<>1 THEN RAISE EXCEPTION 'Market buy must create exactly one outbox job'; END IF;
END;
$market_outbox_verify$;

SELECT 'canonical Market intake RPC: PASS' AS result;


-- Canonical Limit intake shares the same funds mutex and reservation ledger as
-- Market. These fixtures run only in the disposable PostgreSQL rehearsal.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
DO $canonical_limit_lifecycle$
DECLARE
  v_first jsonb;
  v_replay jsonb;
  v_cancel jsonb;
  v_order uuid;
  v_reservation numeric(50,24);
  v_released numeric(50,24);
  v_count integer;
BEGIN
  v_first:=public.place_canonical_limit_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','1.25','5.00',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee21');
  IF v_first->>'success'<>'true' OR v_first->>'status'<>'pending'
     OR v_first->>'reserved_asset'<>'USDT'
     OR v_first->>'reserved_amount'<>'6.250000000000000000000000'
     OR v_first->>'replayed'<>'false' THEN
    RAISE EXCEPTION 'Limit buy intake mismatch: %',v_first;
  END IF;
  v_order:=(v_first->>'order_id')::uuid;
  v_replay:=public.place_canonical_limit_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','buy','1.250','5.000',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee21');
  IF v_replay->>'replayed'<>'true' OR (v_replay->>'order_id')::uuid<>v_order THEN
    RAISE EXCEPTION 'Limit idempotent retry did not replay: %',v_replay;
  END IF;
  SELECT reserved_amount INTO v_reservation FROM public.canonical_order_reservations
   WHERE order_id=v_order AND purpose='order_funds';
  IF v_reservation<>6.25 THEN RAISE EXCEPTION 'Limit buy reserve incorrect: %',v_reservation; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_order_outbox WHERE order_id=v_order;
  IF v_count<>1 THEN RAISE EXCEPTION 'Limit buy must enqueue exactly one outbox event'; END IF;

  v_cancel:=public.cancel_canonical_limit_order(v_order);
  IF v_cancel->>'success'<>'true' OR v_cancel->>'status'<>'cancelled'
     OR v_cancel->>'released_amount'<>'6.250000000000000000000000' THEN
    RAISE EXCEPTION 'Limit cancellation mismatch: %',v_cancel;
  END IF;
  SELECT released_amount INTO v_released FROM public.canonical_order_reservations
   WHERE order_id=v_order;
  IF v_released<>6.25 THEN RAISE EXCEPTION 'Limit cancellation did not release funds: %',v_released; END IF;
  SELECT count(*) INTO v_count FROM public.canonical_demo_ledger_entries
   WHERE order_id=v_order AND entry_type='release' AND amount=6.25;
  IF v_count<>1 THEN RAISE EXCEPTION 'Limit cancellation must append exactly one release entry'; END IF;

  v_first:=public.place_canonical_limit_order(
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1','sell','0.25','4.5',
    'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee22');
  IF v_first->>'success'<>'true' OR v_first->>'reserved_asset'<>'BASE'
     OR v_first->>'reserved_amount'<>'0.250000000000000000000000' THEN
    RAISE EXCEPTION 'Limit sell intake mismatch: %',v_first;
  END IF;
  v_order:=(v_first->>'order_id')::uuid;
  PERFORM public.cancel_canonical_limit_order(v_order);
  SELECT released_amount INTO v_released FROM public.canonical_order_reservations
   WHERE order_id=v_order;
  IF v_released<>0.25 THEN RAISE EXCEPTION 'Limit sell cancellation did not release base: %',v_released; END IF;
END;
$canonical_limit_lifecycle$;
RESET ROLE;
SELECT 'canonical Limit intake/cancel lifecycle: PASS' AS result;
