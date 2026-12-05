-- DRAFT ONLY — disposable PostgreSQL integration test.
-- Requires canonical_demo_trading_v1_schema.sql and canonical_limit_worker_v1.sql.
-- Verifies TP/SL sell execution, Stop-Limit reservation transfer, child fills,
-- parent reconciliation, and cancellation without ticker-based identity.

SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);

DO $canonical_conditional_stoplimit$
DECLARE
  v_user uuid:='00000000-0000-0000-0000-000000000001';
  v_pair uuid;
  v_before numeric;
  v_after numeric;
  v_result jsonb;
  v_parent uuid;
  v_cond_id uuid;
  v_stop_id uuid;
  v_child uuid;
  i integer;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  SELECT pair_id INTO v_pair FROM public.canonical_demo_pairs
  WHERE base_coingecko_id='aero' AND is_enabled IS TRUE;
  IF v_pair IS NULL THEN RAISE EXCEPTION 'AERO canonical pair fixture missing'; END IF;

  SELECT balance INTO v_before FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aero';

  -- Take-profit sell: current fixture quote is 1.25, trigger is 1.20.
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  v_result:=public.place_canonical_conditional_exit(v_pair,'take_profit',0.5,1.20);
  v_parent:=(v_result->>'order_id')::uuid;
  v_cond_id:=(v_result->>'conditional_order_id')::uuid;
  PERFORM public.process_canonical_conditional_orders();

  IF (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'filled'
     OR (SELECT status FROM public.canonical_conditional_orders WHERE id=v_cond_id)<>'filled'
     OR (SELECT execution_order_id FROM public.canonical_conditional_orders WHERE id=v_cond_id) IS NULL
     OR NOT EXISTS (
       SELECT 1 FROM public.canonical_order_reservations
       WHERE order_id=v_parent AND status='consumed'
         AND consumed_amount=0.5 AND released_amount=0
     ) THEN
    RAISE EXCEPTION 'Canonical take-profit exit lifecycle did not complete';
  END IF;

  -- Stop-loss sell: quote 1.25 is below trigger 1.30.
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  v_result:=public.place_canonical_conditional_exit(v_pair,'stop_loss',0.5,1.30);
  v_parent:=(v_result->>'order_id')::uuid;
  v_cond_id:=(v_result->>'conditional_order_id')::uuid;
  PERFORM public.process_canonical_conditional_orders();
  IF (SELECT status FROM public.canonical_conditional_orders WHERE id=v_cond_id)<>'filled'
     OR (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'filled' THEN
    RAISE EXCEPTION 'Canonical stop-loss exit lifecycle did not complete';
  END IF;

  -- Stop-Limit sell transfers its reserved base quantity to a child limit.
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  v_result:=public.place_canonical_stop_limit_sell(v_pair,1,1.30,1.20);
  v_parent:=(v_result->>'order_id')::uuid;
  v_stop_id:=(v_result->>'stop_limit_id')::uuid;
  PERFORM public.process_canonical_stop_limit_orders();
  SELECT child_order_id INTO v_child FROM public.canonical_stop_limit_orders WHERE id=v_stop_id;

  IF v_child IS NULL
     OR (SELECT status FROM public.canonical_stop_limit_orders WHERE id=v_stop_id)<>'child_pending'
     OR (SELECT status FROM public.canonical_order_reservations WHERE order_id=v_parent)<>'released'
     OR NOT EXISTS (
       SELECT 1 FROM public.canonical_order_reservations
       WHERE order_id=v_child AND status='reserved'
         AND reserved_asset='BASE' AND reserved_coingecko_id='aero'
     ) THEN
    RAISE EXCEPTION 'Canonical Stop-Limit did not transfer reservation to child';
  END IF;

  FOR i IN 1..4 LOOP
    PERFORM public.process_canonical_limit_orders();
  END LOOP;
  PERFORM public.process_canonical_stop_limit_orders();

  IF (SELECT status FROM public.canonical_demo_orders WHERE id=v_child)<>'filled'
     OR (SELECT status FROM public.canonical_stop_limit_orders WHERE id=v_stop_id)<>'filled'
     OR (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'filled'
     OR NOT EXISTS (
       SELECT 1 FROM public.canonical_order_reservations
       WHERE order_id=v_child AND status='consumed'
         AND consumed_amount=1 AND released_amount=0
     ) THEN
    RAISE EXCEPTION 'Canonical Stop-Limit child/parent completion did not reconcile';
  END IF;

  -- Cancellation after trigger must cancel the child and release its reservation.
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  v_result:=public.place_canonical_stop_limit_sell(v_pair,0.5,1.30,1.20);
  v_parent:=(v_result->>'order_id')::uuid;
  v_stop_id:=(v_result->>'stop_limit_id')::uuid;
  PERFORM public.process_canonical_stop_limit_orders();
  SELECT child_order_id INTO v_child FROM public.canonical_stop_limit_orders WHERE id=v_stop_id;
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  PERFORM public.cancel_canonical_stop_limit_order(v_parent);

  IF (SELECT status FROM public.canonical_stop_limit_orders WHERE id=v_stop_id)<>'cancelled'
     OR (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'cancelled'
     OR (SELECT status FROM public.canonical_demo_orders WHERE id=v_child)<>'cancelled'
     OR (SELECT status FROM public.canonical_order_reservations WHERE order_id=v_child)<>'released' THEN
    RAISE EXCEPTION 'Canonical Stop-Limit cancellation did not release child reservation';
  END IF;

  -- Conditional cancellation before trigger releases the full BASE reservation.
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  v_result:=public.place_canonical_conditional_exit(v_pair,'take_profit',0.25,2.00);
  v_parent:=(v_result->>'order_id')::uuid;
  v_cond_id:=(v_result->>'conditional_order_id')::uuid;
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  PERFORM public.cancel_canonical_conditional_order(v_parent);
  IF (SELECT status FROM public.canonical_conditional_orders WHERE id=v_cond_id)<>'cancelled'
     OR (SELECT status FROM public.canonical_demo_orders WHERE id=v_parent)<>'cancelled'
     OR NOT EXISTS (
       SELECT 1 FROM public.canonical_order_reservations
       WHERE order_id=v_parent AND status='released'
         AND consumed_amount=0 AND released_amount=0.25
     ) THEN
    RAISE EXCEPTION 'Canonical conditional cancellation did not release its reservation';
  END IF;

  SELECT balance INTO v_after FROM public.canonical_asset_balances
  WHERE user_id=v_user AND coingecko_id='aero';
  IF v_before-v_after<>2 THEN
    RAISE EXCEPTION 'Canonical conditional/Stop-Limit settlement quantity mismatch: expected 2, got %',v_before-v_after;
  END IF;
END
$canonical_conditional_stoplimit$;
