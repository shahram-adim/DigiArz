-- DRAFT-ONLY disposable integration test for canonical Stop-Limit buy support.
DO $canonical_stop_limit_buy$
DECLARE
  v_user uuid:='00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_before_asset numeric;
  v_after_asset numeric;
  v_before_wallet numeric;
  v_after_wallet numeric;
  v_result jsonb;
  v_parent uuid;
  v_stop uuid;
  v_child uuid;
  i integer;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  SELECT pair_id INTO v_pair FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  IF v_pair IS NULL THEN RAISE EXCEPTION 'AERO pair missing for buy Stop-Limit test'; END IF;

  SELECT balance INTO v_before_asset FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aero';
  SELECT balance_usdt INTO v_before_wallet FROM public.wallets WHERE user_id=v_user;

  -- Current fixture quote 1.25 is above the 1.20 buy trigger and below
  -- the 1.30 buy limit, so the child buy limit should fill in four slices.
  v_result:=public.place_canonical_stop_limit_order(v_pair,'buy',0.5,1.20,1.30);
  v_parent:=(v_result->>'order_id')::uuid;
  v_stop:=(v_result->>'stop_limit_id')::uuid;
  IF v_result->>'reserved_asset'<>'USDT'
     OR (v_result->>'reserved_amount')::numeric<=0 THEN
    RAISE EXCEPTION 'Buy Stop-Limit did not reserve quote currency';
  END IF;

  PERFORM public.process_canonical_stop_limit_orders();
  SELECT child_order_id INTO v_child FROM public.canonical_stop_limit_orders WHERE id=v_stop;
  IF v_child IS NULL
     OR (SELECT side FROM public.canonical_demo_orders WHERE id=v_child)<>'buy'
     OR (SELECT status FROM public.canonical_stop_limit_orders WHERE id=v_stop)<>'child_pending'
     OR (SELECT status FROM public.canonical_order_reservations WHERE order_id=v_parent)<>'released'
     OR NOT EXISTS (
       SELECT 1 FROM public.canonical_order_reservations
       WHERE order_id=v_child AND status='reserved' AND reserved_asset='USDT'
         AND reserved_coingecko_id IS NULL
     ) THEN
    RAISE EXCEPTION 'Buy Stop-Limit did not transfer USDT reservation to buy child';
  END IF;

  FOR i IN 1..4 LOOP
    PERFORM public.process_canonical_limit_orders();
  END LOOP;
  PERFORM public.process_canonical_stop_limit_orders();

  SELECT balance INTO v_after_asset FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aero';
  SELECT balance_usdt INTO v_after_wallet FROM public.wallets WHERE user_id=v_user;
  IF (SELECT status FROM public.canonical_demo_orders WHERE id=v_child)<>'filled'
     OR (SELECT status FROM public.canonical_stop_limit_orders WHERE id=v_stop)<>'filled'
     OR (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'filled'
     OR (SELECT status FROM public.canonical_order_reservations WHERE order_id=v_child)<>'released'
     OR v_after_asset-v_before_asset<>0.5
     OR v_after_wallet>=v_before_wallet THEN
    RAISE EXCEPTION 'Buy Stop-Limit child/parent settlement did not complete';
  END IF;

  -- Buy Stop-Limit must reject an invalid limit/trigger relationship.
  BEGIN
    PERFORM public.place_canonical_stop_limit_order(v_pair,'buy',0.1,1.30,1.20);
    RAISE EXCEPTION 'Invalid buy Stop-Limit relationship unexpectedly accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM='Invalid buy Stop-Limit relationship unexpectedly accepted' THEN RAISE; END IF;
  END;
END
$canonical_stop_limit_buy$;

-- A partially filled child that is cancelled must leave its parent with the
-- exact same filled/remaining quantities; otherwise the Stop-Limit history
-- falsely reports an unfilled cancelled order.
DO $canonical_stop_limit_partial_cancel$
DECLARE
  v_user uuid:='00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_result jsonb;
  v_parent uuid;
  v_stop uuid;
  v_child uuid;
  v_child_filled numeric;
  v_parent_filled numeric;
  v_parent_remaining numeric;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  SELECT pair_id INTO v_pair FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  IF v_pair IS NULL THEN RAISE EXCEPTION 'AERO pair missing for partial-cancel test'; END IF;

  v_result:=public.place_canonical_stop_limit_order(v_pair,'buy',0.5,1.20,1.30);
  v_parent:=(v_result->>'order_id')::uuid;
  v_stop:=(v_result->>'stop_limit_id')::uuid;

  PERFORM public.process_canonical_stop_limit_orders();
  SELECT child_order_id INTO v_child
  FROM public.canonical_stop_limit_orders WHERE id=v_stop;
  IF v_child IS NULL THEN RAISE EXCEPTION 'Stop-Limit did not create its child order'; END IF;

  PERFORM public.process_canonical_limit_orders();
  SELECT filled_amount INTO v_child_filled
  FROM public.canonical_demo_orders WHERE id=v_child;
  IF v_child_filled IS NULL OR v_child_filled<=0 OR v_child_filled>=0.5 THEN
    RAISE EXCEPTION 'Expected a partial child fill before cancellation, got %',v_child_filled;
  END IF;

  PERFORM public.cancel_canonical_limit_order(v_child);
  PERFORM public.process_canonical_stop_limit_orders();

  SELECT filled_amount,remaining_amount
  INTO v_parent_filled,v_parent_remaining
  FROM public.canonical_demo_orders WHERE id=v_parent;
  IF (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'cancelled'
     OR (SELECT status FROM public.canonical_stop_limit_orders WHERE id=v_stop)<>'cancelled'
     OR v_parent_filled<>v_child_filled
     OR v_parent_remaining<>0.5-v_child_filled THEN
    RAISE EXCEPTION
      'Stop-Limit parent did not preserve child partial fill: child %, parent %, remaining %',
      v_child_filled,v_parent_filled,v_parent_remaining;
  END IF;
END
$canonical_stop_limit_partial_cancel$;

-- Explicitly cancelling the Stop-Limit parent while its child is partially
-- filled must also retain the child fill on the parent history row.
DO $canonical_stop_limit_parent_cancel$
DECLARE
  v_user uuid:='00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_result jsonb;
  v_parent uuid;
  v_stop uuid;
  v_child uuid;
  v_child_filled numeric;
  v_parent_filled numeric;
  v_parent_remaining numeric;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  SELECT pair_id INTO v_pair FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  IF v_pair IS NULL THEN RAISE EXCEPTION 'AERO pair missing for parent-cancel test'; END IF;

  v_result:=public.place_canonical_stop_limit_order(v_pair,'buy',0.5,1.20,1.30);
  v_parent:=(v_result->>'order_id')::uuid;
  v_stop:=(v_result->>'stop_limit_id')::uuid;

  PERFORM public.process_canonical_stop_limit_orders();
  SELECT child_order_id INTO v_child
  FROM public.canonical_stop_limit_orders WHERE id=v_stop;
  IF v_child IS NULL THEN RAISE EXCEPTION 'Stop-Limit did not create its child order'; END IF;

  PERFORM public.process_canonical_limit_orders();
  SELECT filled_amount INTO v_child_filled
  FROM public.canonical_demo_orders WHERE id=v_child;
  IF v_child_filled IS NULL OR v_child_filled<=0 OR v_child_filled>=0.5 THEN
    RAISE EXCEPTION 'Expected a partial child fill before parent cancellation, got %',v_child_filled;
  END IF;

  PERFORM public.cancel_canonical_stop_limit_order(v_parent);
  SELECT filled_amount,remaining_amount
  INTO v_parent_filled,v_parent_remaining
  FROM public.canonical_demo_orders WHERE id=v_parent;
  IF (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'cancelled'
     OR (SELECT status FROM public.canonical_stop_limit_orders WHERE id=v_stop)<>'cancelled'
     OR v_parent_filled<>v_child_filled
     OR v_parent_remaining<>0.5-v_child_filled THEN
    RAISE EXCEPTION
      'Explicit Stop-Limit parent cancellation lost child partial fill: child %, parent %, remaining %',
      v_child_filled,v_parent_filled,v_parent_remaining;
  END IF;
END
$canonical_stop_limit_parent_cancel$;


-- Buy Stop-Limit entry must honor USDT already reserved by the legacy engine.
DO $canonical_stop_limit_legacy_hold$
DECLARE
  v_user uuid:='00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_legacy_order uuid;
  v_result jsonb;
  v_rejected boolean:=false;
  v_wallet_before numeric;
  v_wallet_after numeric;
  v_orders_before integer;
  v_stops_before integer;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  SELECT pair_id INTO v_pair FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  IF v_pair IS NULL THEN RAISE EXCEPTION 'AERO pair missing for legacy-hold Stop-Limit test'; END IF;

  SELECT balance_usdt INTO v_wallet_before FROM public.wallets WHERE user_id=v_user;
  UPDATE public.wallets SET balance_usdt=50 WHERE user_id=v_user;

  INSERT INTO public.orders(
    user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount
  ) VALUES(v_user,'AEROUSDT','buy','limit',4,12,'pending',0,4)
  RETURNING id INTO v_legacy_order;
  INSERT INTO public.order_reservations(
    order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status
  ) VALUES(v_legacy_order,v_user,'USDT',49.5,0,0,'reserved');

  SELECT count(*) INTO v_orders_before FROM public.canonical_demo_orders WHERE user_id=v_user;
  SELECT count(*) INTO v_stops_before FROM public.canonical_stop_limit_orders WHERE user_id=v_user;

  BEGIN
    v_result:=public.place_canonical_stop_limit_order(v_pair,'buy',0.5,1.20,1.30);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'Insufficient available USDT balance' THEN RAISE; END IF;
    v_rejected:=true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Buy Stop-Limit ignored the legacy USDT reservation';
  END IF;

  SELECT balance_usdt INTO v_wallet_after FROM public.wallets WHERE user_id=v_user;
  IF v_wallet_after<>50
     OR (SELECT count(*) FROM public.canonical_demo_orders WHERE user_id=v_user)<>v_orders_before
     OR (SELECT count(*) FROM public.canonical_stop_limit_orders WHERE user_id=v_user)<>v_stops_before THEN
    RAISE EXCEPTION 'Rejected Stop-Limit entry changed wallet or left order rows';
  END IF;

  DELETE FROM public.order_reservations WHERE order_id=v_legacy_order;
  DELETE FROM public.orders WHERE id=v_legacy_order;
  UPDATE public.wallets SET balance_usdt=v_wallet_before WHERE user_id=v_user;
END
$canonical_stop_limit_legacy_hold$;
