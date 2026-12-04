-- Disposable PostgreSQL integration test. Never run against Production.
INSERT INTO public.profiles(id,is_active)
VALUES('00000000-0000-0000-0000-000000000091',true);
INSERT INTO public.wallets(user_id,balance_usdt)
VALUES('00000000-0000-0000-0000-000000000091',100);
INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled)
VALUES('ESCROWUSDT','USDT',true);
INSERT INTO public.market_prices(symbol,price,updated_at)
VALUES('ESCROWUSDT',10,now());

SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000091',false);

DO $wallet_summary_acl$
BEGIN
  IF NOT has_function_privilege('authenticated','public.get_my_demo_wallet_summary()','EXECUTE') THEN
    RAISE EXCEPTION 'authenticated must be able to call own wallet summary';
  END IF;
  IF has_function_privilege('anon','public.get_my_demo_wallet_summary()','EXECUTE') THEN
    RAISE EXCEPTION 'wallet summary must not be executable by anon or PUBLIC';
  END IF;
  IF has_function_privilege('authenticated','private.demo_usdt_outstanding_reservations(uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'private reservation aggregate must not be exposed to authenticated';
  END IF;
END
$wallet_summary_acl$;

DO $legacy_entry_cross_ledger$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000091';
  v_canonical_order uuid := gen_random_uuid();
  v_rejected boolean := false;
  v_summary jsonb;
BEGIN
  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,reserved_asset,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_canonical_order,v_user,'USDT',80,0,0,'reserved');

  v_summary := public.get_my_demo_wallet_summary();
  IF jsonb_typeof(v_summary->'balance_usdt') <> 'string'
     OR jsonb_typeof(v_summary->'reserved_usdt') <> 'string'
     OR jsonb_typeof(v_summary->'available_usdt') <> 'string' THEN
    RAISE EXCEPTION 'Wallet numeric values must cross JSON as exact decimal strings: %', v_summary;
  END IF;
  IF (v_summary->>'balance_usdt')::numeric <> 100
     OR (v_summary->>'reserved_usdt')::numeric <> 80
     OR (v_summary->>'available_usdt')::numeric <> 20
     OR (v_summary->>'over_reserved')::boolean IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'Wallet summary did not aggregate canonical reservation: %', v_summary;
  END IF;

  UPDATE public.wallets SET balance_usdt=50 WHERE user_id=v_user;
  v_summary := public.get_my_demo_wallet_summary();
  IF (v_summary->>'available_usdt')::numeric <> -30
     OR (v_summary->>'over_reserved')::boolean IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Wallet summary did not flag over-reserved wallet: %', v_summary;
  END IF;
  UPDATE public.wallets SET balance_usdt=100 WHERE user_id=v_user;

  BEGIN
    PERFORM public.place_limit_order('ESCROWUSDT','buy',1,50);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'Insufficient available USDT balance' THEN RAISE; END IF;
    v_rejected := true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Legacy entry ignored canonical USDT reservations';
  END IF;
  IF EXISTS(SELECT 1 FROM public.orders WHERE user_id=v_user) THEN
    RAISE EXCEPTION 'Rejected legacy placement left an order row';
  END IF;
  DELETE FROM public.canonical_order_reservations WHERE order_id=v_canonical_order;
END
$legacy_entry_cross_ledger$;

DO $legacy_worker_lock_order$
DECLARE
  v_definition text := pg_get_functiondef('public.process_limit_orders()'::regprocedure);
  v_wallet_lock integer;
  v_order_lock integer;
  v_reservation_lock integer;
BEGIN
  v_wallet_lock := position('FROM public.wallets AS w' in v_definition);
  v_order_lock := position('FOR UPDATE SKIP LOCKED' in v_definition);
  v_reservation_lock := position('FROM public.order_reservations AS r' in v_definition);
  IF v_wallet_lock = 0 OR v_order_lock = 0 OR v_reservation_lock = 0
     OR v_wallet_lock >= v_order_lock OR v_order_lock >= v_reservation_lock THEN
    RAISE EXCEPTION 'Legacy limit worker must lock wallet, then order, then reservation';
  END IF;
END
$legacy_worker_lock_order$;

DO $legacy_worker_cross_ledger$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000091';
  v_legacy_order uuid;
  v_canonical_order uuid := gen_random_uuid();
  v_result jsonb;
  v_wallet numeric;
  v_outstanding numeric;
BEGIN
  INSERT INTO public.orders(
    user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount
  ) VALUES(v_user,'ESCROWUSDT','buy','limit',6,10,'pending',0,6)
  RETURNING id INTO v_legacy_order;
  INSERT INTO public.order_reservations(
    order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_legacy_order,v_user,'USDT',60.06,0,0,'reserved');
  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,reserved_asset,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_canonical_order,v_user,'USDT',40,0,0,'reserved');

  UPDATE public.wallets SET balance_usdt=90 WHERE user_id=v_user;
  v_result:=public.process_limit_orders();
  IF (SELECT filled_amount FROM public.orders WHERE id=v_legacy_order)<>0
     OR (v_result->>'skipped')::integer<1 THEN
    RAISE EXCEPTION 'Legacy worker spent wallet funds reserved by canonical engine';
  END IF;

  UPDATE public.wallets SET balance_usdt=100.06 WHERE user_id=v_user;
  v_result:=public.process_limit_orders();
  IF (SELECT filled_amount FROM public.orders WHERE id=v_legacy_order)<=0 THEN
    RAISE EXCEPTION 'Legacy worker did not resume once the shared escrow was fully funded';
  END IF;

  SELECT balance_usdt INTO v_wallet FROM public.wallets WHERE user_id=v_user;
  v_outstanding:=private.demo_usdt_outstanding_reservations(v_user);
  IF v_wallet<>v_outstanding THEN
    RAISE EXCEPTION 'Wallet/escrow invariant diverged after fill: wallet %, outstanding %',v_wallet,v_outstanding;
  END IF;
END
$legacy_worker_cross_ledger$;
