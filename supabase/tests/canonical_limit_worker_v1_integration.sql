-- DRAFT ONLY — disposable PostgreSQL 17 integration test.
-- Exercises pair_id limit fills, partial-fill progression, fee settlement,
-- canonical balances, reservation consumption/release and duplicate tickers.

SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);

DO $canonical_worker_lock_order$
DECLARE
  v_definition text := pg_get_functiondef('public.process_canonical_limit_orders()'::regprocedure);
  v_wallet_lock integer;
  v_order_lock integer;
  v_reservation_lock integer;
BEGIN
  v_wallet_lock := position('SELECT w.balance_usdt INTO v_wallet' in v_definition);
  v_order_lock := position('INTO v_order' in v_definition);
  v_reservation_lock := position('INTO v_res' in v_definition);
  IF v_wallet_lock = 0 OR v_order_lock = 0 OR v_reservation_lock = 0
     OR v_wallet_lock >= v_order_lock OR v_order_lock >= v_reservation_lock THEN
    RAISE EXCEPTION 'Canonical limit worker must lock wallet, then order, then reservation';
  END IF;
END
$canonical_worker_lock_order$;


DO $canonical_cancel_lock_order$
DECLARE
  v_definition text := pg_get_functiondef('public.cancel_canonical_limit_order(uuid)'::regprocedure);
  v_wallet_lock integer;
  v_order_lock integer;
  v_reservation_lock integer;
BEGIN
  v_wallet_lock := position('FROM public.wallets w' in v_definition);
  v_order_lock := position('FROM public.canonical_demo_orders' in v_definition);
  v_reservation_lock := position('FROM public.canonical_order_reservations' in v_definition);
  IF v_wallet_lock = 0 OR v_order_lock = 0 OR v_reservation_lock = 0
     OR v_wallet_lock >= v_order_lock OR v_order_lock >= v_reservation_lock THEN
    RAISE EXCEPTION 'Canonical cancellation must lock wallet, then order, then reservation';
  END IF;
END
$canonical_cancel_lock_order$;

-- Cross-ledger guard: canonical worker must not spend USDT reserved by legacy orders.
DO $canonical_worker_cross_ledger$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_legacy_order uuid;
  v_canonical_order uuid;
  v_wallet_before numeric;
  v_wallet_after numeric;
  v_result jsonb;
BEGIN
  SELECT pair_id INTO v_pair FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  SELECT balance_usdt INTO v_wallet_before FROM public.wallets WHERE user_id=v_user;
  UPDATE public.wallets SET balance_usdt=50 WHERE user_id=v_user;

  INSERT INTO public.orders(
    user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount
  ) VALUES(v_user,'AEROUSDT','buy','limit',1,10,'pending',0,1)
  RETURNING id INTO v_legacy_order;
  INSERT INTO public.order_reservations(
    order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_legacy_order,v_user,'USDT',45,0,0,'reserved');

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES(v_user,v_pair,'aero','AEROUSDT','buy','limit',4,1.30,0,4,'pending')
  RETURNING id INTO v_canonical_order;
  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
    reserved_coingecko_id,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_canonical_order,v_user,v_pair,'aero','USDT',NULL,5.2052,0,0,'reserved');

  v_result:=public.process_canonical_limit_orders();
  SELECT balance_usdt INTO v_wallet_after FROM public.wallets WHERE user_id=v_user;
  IF (SELECT filled_amount FROM public.canonical_demo_orders WHERE id=v_canonical_order)<>0
     OR v_wallet_after<>50
     OR (v_result->>'skipped')::integer<1 THEN
    RAISE EXCEPTION 'Canonical worker spent USDT protected by the legacy reservation: result %, wallet %',v_result,v_wallet_after;
  END IF;

  DELETE FROM public.canonical_order_reservations WHERE order_id=v_canonical_order;
  DELETE FROM public.canonical_demo_orders WHERE id=v_canonical_order;
  DELETE FROM public.order_reservations WHERE order_id=v_legacy_order;
  DELETE FROM public.orders WHERE id=v_legacy_order;
  UPDATE public.wallets SET balance_usdt=v_wallet_before WHERE user_id=v_user;
END
$canonical_worker_cross_ledger$;

DO $canonical_limit_worker$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_result jsonb;
  v_buy uuid;
  v_sell uuid;
  v_fee numeric := public.get_demo_trading_fee_rate('USDT','maker');
  v_wallet_before numeric;
  v_wallet_after numeric;
  v_balance numeric;
  v_expected numeric;
  i integer;
BEGIN
  SELECT pair_id INTO v_pair
  FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  IF v_pair IS NULL THEN RAISE EXCEPTION 'AERO canonical pair fixture missing'; END IF;

  SELECT balance_usdt INTO v_wallet_before
  FROM public.wallets WHERE user_id=v_user;

  v_result:=public.place_canonical_limit_order(v_pair,'buy',4,1.30);
  v_buy:=(v_result->>'order_id')::uuid;
  FOR i IN 1..4 LOOP
    PERFORM public.process_canonical_limit_orders();
  END LOOP;

  IF (SELECT status FROM public.canonical_demo_orders WHERE id=v_buy)<>'filled'
     OR (SELECT filled_amount FROM public.canonical_demo_orders WHERE id=v_buy)<>4
     OR (SELECT count(*) FROM public.canonical_demo_trades WHERE order_id=v_buy)<>4 THEN
    RAISE EXCEPTION 'Canonical limit buy did not complete as four partial fills';
  END IF;

  v_expected:=4*round(1.00*1.25,8)+4*round(round(1.00*1.25,8)*v_fee,8);
  SELECT balance_usdt INTO v_wallet_after FROM public.wallets WHERE user_id=v_user;
  IF v_wallet_before-v_wallet_after<>v_expected THEN
    RAISE EXCEPTION 'Canonical buy wallet settlement mismatch: expected %, got %',v_expected,v_wallet_before-v_wallet_after;
  END IF;
  SELECT balance INTO v_balance FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aero';
  IF v_balance<>10 THEN RAISE EXCEPTION 'Canonical buy credited wrong base quantity: %',v_balance; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_order_reservations
    WHERE order_id=v_buy AND status='released'
      AND consumed_amount=v_expected
      AND released_amount=reserved_amount-consumed_amount
  ) THEN RAISE EXCEPTION 'Canonical buy reservation was not reconciled'; END IF;

  v_result:=public.place_canonical_limit_order(v_pair,'sell',4,1.20);
  v_sell:=(v_result->>'order_id')::uuid;
  FOR i IN 1..4 LOOP
    PERFORM public.process_canonical_limit_orders();
  END LOOP;

  IF (SELECT status FROM public.canonical_demo_orders WHERE id=v_sell)<>'filled'
     OR (SELECT count(*) FROM public.canonical_demo_trades WHERE order_id=v_sell)<>4 THEN
    RAISE EXCEPTION 'Canonical limit sell did not complete as four partial fills';
  END IF;
  SELECT balance INTO v_balance FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aero';
  IF v_balance<>6 THEN RAISE EXCEPTION 'Canonical sell debited wrong base quantity: %',v_balance; END IF;

  v_expected:=4*round(1.00*1.25,8)-4*round(round(1.00*1.25,8)*v_fee,8);
  SELECT balance_usdt INTO v_wallet_after FROM public.wallets WHERE user_id=v_user;
  IF v_wallet_after-(v_wallet_before-(
      4*round(1.00*1.25,8)+4*round(round(1.00*1.25,8)*v_fee,8)
    ))<>v_expected THEN
    RAISE EXCEPTION 'Canonical sell wallet settlement mismatch';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_order_reservations
    WHERE order_id=v_sell AND status='consumed'
      AND consumed_amount=4 AND released_amount=0
  ) THEN RAISE EXCEPTION 'Canonical sell reservation was not consumed'; END IF;

  -- Same display ticker must not cross-route the second AERO asset.
  IF (SELECT balance FROM public.canonical_asset_balances
      WHERE user_id=v_user AND coingecko_id='aerodrome-finance')<>8 THEN
    RAISE EXCEPTION 'AERO ticker collision changed Aerodrome balance';
  END IF;
END
$canonical_limit_worker$;


-- Canonical entrypoint cross-ledger regression: legacy USDT holds must
-- constrain both canonical Market and Limit buys, not only the worker.
DO $canonical_entry_cross_ledger$
DECLARE
  v_user uuid := '00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_legacy_order uuid;
  v_rejected boolean;
  v_wallet_before numeric;
  v_wallet_after numeric;
  v_canonical_orders_before integer;
BEGIN
  SELECT pair_id INTO v_pair
  FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  IF v_pair IS NULL THEN RAISE EXCEPTION 'AERO canonical pair fixture missing'; END IF;

  SELECT balance_usdt INTO v_wallet_before
  FROM public.wallets WHERE user_id=v_user;
  UPDATE public.wallets SET balance_usdt=50 WHERE user_id=v_user;

  INSERT INTO public.orders(
    user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount
  ) VALUES(v_user,'AEROUSDT','buy','limit',4,12,'pending',0,4)
  RETURNING id INTO v_legacy_order;
  INSERT INTO public.order_reservations(
    order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_legacy_order,v_user,'USDT',49.5,0,0,'reserved');

  SELECT count(*) INTO v_canonical_orders_before
  FROM public.canonical_demo_orders WHERE user_id=v_user;

  v_rejected:=false;
  BEGIN
    PERFORM public.place_canonical_market_order(v_pair,'buy',1);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'Insufficient available USDT balance' THEN RAISE; END IF;
    v_rejected:=true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Canonical Market buy ignored the legacy USDT reservation';
  END IF;

  v_rejected:=false;
  BEGIN
    PERFORM public.place_canonical_limit_order(v_pair,'buy',1,1.25);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'Insufficient available USDT balance' THEN RAISE; END IF;
    v_rejected:=true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Canonical Limit buy ignored the legacy USDT reservation';
  END IF;

  SELECT balance_usdt INTO v_wallet_after
  FROM public.wallets WHERE user_id=v_user;
  IF v_wallet_after<>50
     OR (SELECT count(*) FROM public.canonical_demo_orders WHERE user_id=v_user)
          <>v_canonical_orders_before THEN
    RAISE EXCEPTION 'Rejected canonical entry changed wallet or left an order row';
  END IF;

  DELETE FROM public.order_reservations WHERE order_id=v_legacy_order;
  DELETE FROM public.orders WHERE id=v_legacy_order;
  UPDATE public.wallets SET balance_usdt=v_wallet_before WHERE user_id=v_user;
END
$canonical_entry_cross_ledger$;
