\set ON_ERROR_STOP on
-- Owner A has an exact 24-place balance and a partially consumed USDT reserve.
-- A second pair proves USDT reservations are shared across markets, not pair-scoped.
-- Owner B deliberately has an over-reserved wallet; the RPC must not leak it to A.
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,display_symbol,is_enabled)
VALUES
 ('55555555-5555-4555-8555-555555555555','rpc-test-asset','RPCTESTUSDT',true),
 ('88888888-8888-4888-8888-888888888888','rpc-test-asset-b','RPCBTESTUSDT',true);

UPDATE public.canonical_demo_wallets
   SET balance = CASE user_id
     WHEN 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'::uuid THEN 100.123456789012345678901234
     WHEN 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'::uuid THEN 1
   END
 WHERE user_id IN (
   'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
   'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'
 );

INSERT INTO public.canonical_demo_orders(id,user_id,pair_id,base_coingecko_id,side,order_type,amount,remaining_amount,status,idempotency_key)
VALUES
 ('66666666-6666-4666-8666-666666666666','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','55555555-5555-4555-8555-555555555555','rpc-test-asset','buy','limit',1,1,'pending', '16666666-6666-4666-8666-666666666666'),
 ('77777777-7777-4777-8777-777777777777','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','55555555-5555-4555-8555-555555555555','rpc-test-asset','buy','limit',1,1,'pending', '17777777-7777-4777-8777-777777777777'),
 ('99999999-9999-4999-8999-999999999999','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','88888888-8888-4888-8888-888888888888','rpc-test-asset-b','buy','limit',1,1,'pending', '19999999-9999-4999-8999-999999999999'),
 ('cccccccc-cccc-4ccc-8ccc-cccccccccccc','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','55555555-5555-4555-8555-555555555555','rpc-test-asset','buy','limit',1,1,'cancelled', '1ccccccc-cccc-4ccc-8ccc-cccccccccccc'),
 ('dddddddd-dddd-4ddd-8ddd-dddddddddddd','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','55555555-5555-4555-8555-555555555555','rpc-test-asset','buy','limit',1,1,'pending', '1ddddddd-dddd-4ddd-8ddd-dddddddddddd');

INSERT INTO public.canonical_order_reservations(order_id,user_id,pair_id,purpose,reserved_asset,reserved_amount,consumed_amount,released_amount,status)
VALUES
 ('66666666-6666-4666-8666-666666666666','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','55555555-5555-4555-8555-555555555555','order_funds','USDT',10.123456789012345678901234,1.123456789012345678901234,2,'partially_consumed'),
 ('77777777-7777-4777-8777-777777777777','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','55555555-5555-4555-8555-555555555555','order_funds','USDT',2,0,0,'reserved'),
 ('99999999-9999-4999-8999-999999999999','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','88888888-8888-4888-8888-888888888888','order_funds','USDT',0.5,0,0,'reserved'),
 ('cccccccc-cccc-4ccc-8ccc-cccccccccccc','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','55555555-5555-4555-8555-555555555555','order_funds','USDT',4,0,4,'released'),
 ('dddddddd-dddd-4ddd-8ddd-dddddddddddd','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','55555555-5555-4555-8555-555555555555','order_funds','USDT',5,1,1,'partially_consumed');

DO $function_security$
DECLARE
  v_security_definer boolean;
  v_config text[];
  v_arg_count integer;
BEGIN
  SELECT p.prosecdef, p.proconfig, p.pronargs
    INTO v_security_definer, v_config, v_arg_count
    FROM pg_proc p
   WHERE p.oid = 'public.get_my_demo_wallet_summary()'::regprocedure;
  IF v_security_definer IS DISTINCT FROM true OR v_arg_count <> 0
     OR NOT ('search_path=pg_catalog, public' = ANY(COALESCE(v_config, ARRAY[]::text[]))) THEN
    RAISE EXCEPTION 'Wallet summary RPC security-definer/search_path/signature contract failed';
  END IF;
  IF has_function_privilege('anon','public.get_my_demo_wallet_summary()','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.get_my_demo_wallet_summary()','EXECUTE') THEN
    RAISE EXCEPTION 'Wallet summary RPC execute grants are incorrect';
  END IF;
END;
$function_security$;

SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
DO $wallet_test$
DECLARE
  v_result jsonb;
BEGIN
  v_result := public.get_my_demo_wallet_summary();
  IF v_result->>'balance_usdt' <> '100.123456789012345678901234'
     OR v_result->>'reserved_usdt' <> '10.500000000000000000000000'
     OR v_result->>'available_usdt' <> '89.623456789012345678901234'
     OR v_result->>'over_reserved' <> 'false' THEN
    RAISE EXCEPTION 'Owner A shared cross-pair wallet summary mismatch: %', v_result;
  END IF;
END;
$wallet_test$;

SELECT set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
DO $over_reserved_test$
DECLARE
  v_result jsonb;
BEGIN
  v_result := public.get_my_demo_wallet_summary();
  IF v_result->>'balance_usdt' <> '1.000000000000000000000000'
     OR v_result->>'reserved_usdt' <> '2.000000000000000000000000'
     OR v_result->>'available_usdt' <> '0.000000000000000000000000'
     OR v_result->>'over_reserved' <> 'true' THEN
    RAISE EXCEPTION 'Owner B over-reserved summary mismatch: %', v_result;
  END IF;
END;
$over_reserved_test$;

SELECT set_config('request.jwt.claim.sub','',false);
DO $unauthenticated_test$
BEGIN
  PERFORM public.get_my_demo_wallet_summary();
  RAISE EXCEPTION 'Unauthenticated wallet summary unexpectedly succeeded';
EXCEPTION WHEN insufficient_privilege THEN
  NULL;
END;
$unauthenticated_test$;
RESET ROLE;

SELECT 'canonical wallet summary RPC: PASS' AS result;
