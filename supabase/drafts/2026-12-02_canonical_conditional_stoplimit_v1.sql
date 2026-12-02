-- DRAFT ONLY — NOT A MIGRATION — DO NOT APPLY TO PRODUCTION.
-- Canonical pair_id TP/SL and sell Stop-Limit lifecycle v1.
-- This file is intentionally isolated from ticker-keyed production workers.
-- v1 supports sell exits only; buy-side conditional/stop-limit is not enabled.
-- Requires canonical schema, market/limit RPCs and canonical limit worker.

BEGIN;

CREATE OR REPLACE FUNCTION public.place_canonical_conditional_exit(
  p_pair_id uuid,
  p_order_kind text,
  p_amount numeric,
  p_trigger_price numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_kind text := pg_catalog.lower(pg_catalog.btrim(p_order_kind));
  v_pair public.canonical_demo_pairs%ROWTYPE;
  v_balance numeric;
  v_reserved numeric := 0;
  v_order_id uuid;
  v_conditional_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF p_pair_id IS NULL OR v_kind NOT IN ('take_profit','stop_loss')
     OR p_amount IS NULL OR p_amount<=0 OR p_amount>1000000
     OR p_trigger_price IS NULL OR p_trigger_price<=0 THEN
    RAISE EXCEPTION 'Invalid canonical conditional order parameters';
  END IF;

  SELECT * INTO v_pair FROM public.canonical_demo_pairs
  WHERE pair_id=p_pair_id AND is_enabled IS TRUE FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Canonical trading pair is not enabled'; END IF;

  SELECT b.balance INTO v_balance
  FROM public.canonical_asset_balances b
  WHERE b.user_id=v_uid AND b.coingecko_id=v_pair.base_coingecko_id
  FOR UPDATE;
  IF NOT FOUND THEN v_balance:=0; END IF;

  SELECT COALESCE(sum(r.reserved_amount-r.consumed_amount-r.released_amount),0)
  INTO v_reserved
  FROM public.canonical_order_reservations r
  WHERE r.user_id=v_uid AND r.reserved_asset='BASE'
    AND r.reserved_coingecko_id=v_pair.base_coingecko_id
    AND r.status='reserved';
  IF v_balance-v_reserved<p_amount THEN
    RAISE EXCEPTION 'Insufficient available canonical asset balance';
  END IF;

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES (
    v_uid,p_pair_id,v_pair.base_coingecko_id,v_pair.display_symbol,'sell',
    'conditional',p_amount,p_trigger_price,0,p_amount,'pending'
  ) RETURNING id INTO v_order_id;

  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
    reserved_coingecko_id,reserved_amount,status
  ) VALUES (
    v_order_id,v_uid,p_pair_id,v_pair.base_coingecko_id,'BASE',
    v_pair.base_coingecko_id,p_amount,'reserved'
  );

  INSERT INTO public.canonical_conditional_orders(
    order_id,user_id,pair_id,base_coingecko_id,order_kind,trigger_price,amount
  ) VALUES (
    v_order_id,v_uid,p_pair_id,v_pair.base_coingecko_id,v_kind,p_trigger_price,p_amount
  ) RETURNING id INTO v_conditional_id;

  RETURN jsonb_build_object(
    'success',true,'conditional_order_id',v_conditional_id,'order_id',v_order_id,
    'pair_id',p_pair_id,'symbol',v_pair.display_symbol,'side','sell',
    'order_kind',v_kind,'trigger_price',p_trigger_price,'amount',p_amount,
    'reserved_asset_id',v_pair.base_coingecko_id,'status','pending'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.process_canonical_conditional_orders()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_cond record;
  v_res public.canonical_order_reservations%ROWTYPE;
  v_market_price numeric;
  v_result jsonb;
  v_execution_order_id uuid;
  v_rows integer;
  v_processed integer:=0;
  v_rejected integer:=0;
  v_skipped integer:=0;
BEGIN
  IF NOT pg_catalog.pg_try_advisory_xact_lock(739201128) THEN
    RETURN jsonb_build_object('success',true,'message','Another canonical conditional cycle is running','processed',0);
  END IF;

  FOR v_cond IN
    SELECT c.id,c.order_id,c.user_id,c.pair_id,c.base_coingecko_id,
           c.order_kind,c.trigger_price,c.amount,o.status AS parent_status
    FROM public.canonical_conditional_orders c
    JOIN public.canonical_demo_orders o
      ON o.id=c.order_id AND o.user_id=c.user_id
     AND o.pair_id=c.pair_id AND o.base_coingecko_id=c.base_coingecko_id
    JOIN public.canonical_demo_pairs p
      ON p.pair_id=c.pair_id AND p.is_enabled IS TRUE
    JOIN public.profiles pr ON pr.id=c.user_id AND pr.is_active IS TRUE
    WHERE c.status='pending' AND o.status='pending' AND o.order_type='conditional'
    ORDER BY c.created_at,c.id
    FOR UPDATE OF o,c SKIP LOCKED
  LOOP
    SELECT q.price INTO v_market_price
    FROM public.canonical_market_quotes q
    WHERE q.pair_id=v_cond.pair_id AND q.provider='CoinGecko'
      AND q.observed_at>=now()-interval '1 minute' AND q.price>0
    FOR SHARE;
    IF NOT FOUND OR v_market_price IS NULL OR v_market_price<=0 THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    IF (v_cond.order_kind='take_profit' AND v_market_price<v_cond.trigger_price)
       OR (v_cond.order_kind='stop_loss' AND v_market_price>v_cond.trigger_price) THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    SELECT * INTO v_res FROM public.canonical_order_reservations r
    WHERE r.order_id=v_cond.order_id AND r.user_id=v_cond.user_id
      AND r.pair_id=v_cond.pair_id AND r.base_coingecko_id=v_cond.base_coingecko_id
    FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved' OR v_res.reserved_asset<>'BASE'
       OR v_res.reserved_coingecko_id<>v_cond.base_coingecko_id
       OR v_res.reserved_amount<v_cond.amount
       OR v_res.consumed_amount<0 OR v_res.released_amount<0
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
      UPDATE public.canonical_conditional_orders
      SET attempt_count=attempt_count+1,last_error='Canonical reservation validation failed',updated_at=now()
      WHERE id=v_cond.id;
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    BEGIN
      UPDATE public.canonical_order_reservations
      SET released_amount=reserved_amount-consumed_amount,status='released',updated_at=now()
      WHERE id=v_res.id AND status='reserved';

      PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_cond.user_id::text,true);
      PERFORM pg_catalog.set_config('request.jwt.claims',
        pg_catalog.jsonb_build_object('sub',v_cond.user_id::text,'role','authenticated')::text,true);
      v_result:=public.place_canonical_market_order(v_cond.pair_id,'sell',v_cond.amount);
      IF COALESCE((v_result->>'success')::boolean,false) IS NOT TRUE THEN
        RAISE EXCEPTION 'Canonical market engine did not confirm conditional exit';
      END IF;
      v_execution_order_id:=(v_result->>'order_id')::uuid;

      UPDATE public.canonical_order_reservations
      SET consumed_amount=reserved_amount,released_amount=0,status='consumed',updated_at=now()
      WHERE id=v_res.id AND status='released'
        AND consumed_amount=0 AND released_amount=reserved_amount;
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Canonical conditional reservation consumption failed'; END IF;

      UPDATE public.canonical_demo_orders
      SET status='filled',filled_amount=amount,remaining_amount=0,updated_at=now()
      WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Canonical conditional parent completion failed'; END IF;

      UPDATE public.canonical_conditional_orders
      SET status='filled',execution_order_id=v_execution_order_id,
          triggered_at=now(),executed_at=now(),last_error=NULL,updated_at=now()
      WHERE id=v_cond.id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Canonical conditional completion failed'; END IF;

      PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
      PERFORM pg_catalog.set_config('request.jwt.claims','',true);
      v_processed:=v_processed+1;
    EXCEPTION WHEN OTHERS THEN
      PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
      PERFORM pg_catalog.set_config('request.jwt.claims','',true);
      UPDATE public.canonical_conditional_orders
      SET attempt_count=attempt_count+1,last_error=pg_catalog.left(SQLERRM,500),updated_at=now()
      WHERE id=v_cond.id;
      SELECT * INTO v_res FROM public.canonical_order_reservations
      WHERE order_id=v_cond.order_id AND user_id=v_cond.user_id FOR UPDATE;
      IF FOUND AND (SELECT attempt_count FROM public.canonical_conditional_orders WHERE id=v_cond.id)>=10
         AND v_res.status='reserved'
         AND v_res.consumed_amount>=0 AND v_res.consumed_amount+v_res.released_amount<=v_res.reserved_amount THEN
        UPDATE public.canonical_order_reservations
        SET released_amount=reserved_amount-consumed_amount,status='released',updated_at=now()
        WHERE id=v_res.id;
        UPDATE public.canonical_demo_orders
        SET status='rejected',remaining_amount=amount-filled_amount,updated_at=now()
        WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='pending';
        UPDATE public.canonical_conditional_orders
        SET status='rejected',updated_at=now()
        WHERE id=v_cond.id AND status='pending';
        v_rejected:=v_rejected+1;
      ELSE
        v_skipped:=v_skipped+1;
      END IF;
    END;
  END LOOP;

  RETURN jsonb_build_object('success',true,'processed',v_processed,'rejected',v_rejected,'skipped',v_skipped);
END;
$function$;

CREATE OR REPLACE FUNCTION public.place_canonical_stop_limit_sell(
  p_pair_id uuid,
  p_amount numeric,
  p_trigger_price numeric,
  p_limit_price numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid:=auth.uid();
  v_pair public.canonical_demo_pairs%ROWTYPE;
  v_balance numeric;
  v_reserved numeric:=0;
  v_parent_id uuid;
  v_stop_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF p_pair_id IS NULL OR p_amount IS NULL OR p_amount<=0 OR p_amount>1000000
     OR p_trigger_price IS NULL OR p_trigger_price<=0
     OR p_limit_price IS NULL OR p_limit_price<=0 THEN
    RAISE EXCEPTION 'Invalid canonical Stop-Limit parameters';
  END IF;

  SELECT * INTO v_pair FROM public.canonical_demo_pairs
  WHERE pair_id=p_pair_id AND is_enabled IS TRUE FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Canonical trading pair is not enabled'; END IF;

  SELECT b.balance INTO v_balance FROM public.canonical_asset_balances b
  WHERE b.user_id=v_uid AND b.coingecko_id=v_pair.base_coingecko_id FOR UPDATE;
  IF NOT FOUND THEN v_balance:=0; END IF;

  SELECT COALESCE(sum(r.reserved_amount-r.consumed_amount-r.released_amount),0)
  INTO v_reserved FROM public.canonical_order_reservations r
  WHERE r.user_id=v_uid AND r.reserved_asset='BASE'
    AND r.reserved_coingecko_id=v_pair.base_coingecko_id AND r.status='reserved';
  IF v_balance-v_reserved<p_amount THEN RAISE EXCEPTION 'Insufficient available canonical asset balance'; END IF;

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES (
    v_uid,p_pair_id,v_pair.base_coingecko_id,v_pair.display_symbol,'sell',
    'stop_limit',p_amount,p_limit_price,0,p_amount,'pending'
  ) RETURNING id INTO v_parent_id;

  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
    reserved_coingecko_id,reserved_amount,status
  ) VALUES (
    v_parent_id,v_uid,p_pair_id,v_pair.base_coingecko_id,'BASE',
    v_pair.base_coingecko_id,p_amount,'reserved'
  );

  INSERT INTO public.canonical_stop_limit_orders(
    parent_order_id,user_id,pair_id,base_coingecko_id,
    trigger_price,limit_price,amount
  ) VALUES (
    v_parent_id,v_uid,p_pair_id,v_pair.base_coingecko_id,
    p_trigger_price,p_limit_price,p_amount
  ) RETURNING id INTO v_stop_id;

  RETURN jsonb_build_object(
    'success',true,'stop_limit_id',v_stop_id,'order_id',v_parent_id,
    'pair_id',p_pair_id,'symbol',v_pair.display_symbol,'side','sell',
    'trigger_price',p_trigger_price,'limit_price',p_limit_price,
    'amount',p_amount,'status','pending'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.process_canonical_stop_limit_orders()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_stop record;
  v_res public.canonical_order_reservations%ROWTYPE;
  v_price numeric;
  v_child_id uuid;
  v_rows integer;
  v_triggered integer:=0;
  v_completed integer:=0;
  v_skipped integer:=0;
BEGIN
  IF NOT pg_catalog.pg_try_advisory_xact_lock(739201129) THEN
    RETURN jsonb_build_object('success',true,'message','Another canonical Stop-Limit cycle is running','triggered',0);
  END IF;

  FOR v_stop IN
    SELECT s.id,s.parent_order_id,s.user_id,s.pair_id,s.base_coingecko_id,
           s.trigger_price,s.limit_price,s.amount,s.child_order_id,s.status,
           o.status AS parent_status
    FROM public.canonical_stop_limit_orders s
    JOIN public.canonical_demo_orders o
      ON o.id=s.parent_order_id AND o.user_id=s.user_id
     AND o.pair_id=s.pair_id AND o.base_coingecko_id=s.base_coingecko_id
    JOIN public.canonical_demo_pairs p ON p.pair_id=s.pair_id AND p.is_enabled IS TRUE
    JOIN public.profiles pr ON pr.id=s.user_id AND pr.is_active IS TRUE
    WHERE s.status IN ('pending','child_pending')
    ORDER BY s.created_at,s.id
    FOR UPDATE OF o,s SKIP LOCKED
  LOOP
    IF v_stop.status='child_pending' THEN
      IF EXISTS (
        SELECT 1 FROM public.canonical_demo_orders c
        WHERE c.id=v_stop.child_order_id AND c.user_id=v_stop.user_id
          AND c.status='filled' AND c.remaining_amount=0
      ) THEN
        UPDATE public.canonical_stop_limit_orders
        SET status='filled',updated_at=now()
        WHERE id=v_stop.id AND status='child_pending';
        UPDATE public.canonical_demo_orders
        SET status='filled',filled_amount=amount,remaining_amount=0,updated_at=now()
        WHERE id=v_stop.parent_order_id AND user_id=v_stop.user_id
          AND status IN ('pending','triggered');
        v_completed:=v_completed+1;
      ELSIF EXISTS (
        SELECT 1 FROM public.canonical_demo_orders c
        WHERE c.id=v_stop.child_order_id AND c.user_id=v_stop.user_id
          AND c.status='cancelled'
      ) THEN
        UPDATE public.canonical_stop_limit_orders
        SET status='cancelled',last_error='Child limit order cancelled',updated_at=now()
        WHERE id=v_stop.id AND status='child_pending';
        UPDATE public.canonical_demo_orders
        SET status='cancelled',remaining_amount=amount-filled_amount,updated_at=now()
        WHERE id=v_stop.parent_order_id AND user_id=v_stop.user_id
          AND status IN ('pending','triggered');
      END IF;
      CONTINUE;
    END IF;

    SELECT q.price INTO v_price FROM public.canonical_market_quotes q
    WHERE q.pair_id=v_stop.pair_id AND q.provider='CoinGecko'
      AND q.observed_at>=now()-interval '1 minute' AND q.price>0
    FOR SHARE;
    IF NOT FOUND OR v_price>v_stop.trigger_price THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    SELECT * INTO v_res FROM public.canonical_order_reservations r
    WHERE r.order_id=v_stop.parent_order_id AND r.user_id=v_stop.user_id
      AND r.pair_id=v_stop.pair_id AND r.base_coingecko_id=v_stop.base_coingecko_id
    FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved' OR v_res.reserved_asset<>'BASE'
       OR v_res.reserved_coingecko_id<>v_stop.base_coingecko_id
       OR v_res.reserved_amount<v_stop.amount
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
      UPDATE public.canonical_stop_limit_orders
      SET attempt_count=attempt_count+1,last_error='Canonical Stop-Limit reservation validation failed',updated_at=now()
      WHERE id=v_stop.id;
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    BEGIN
      INSERT INTO public.canonical_demo_orders(
        user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
        amount,price,filled_amount,remaining_amount,status
      ) VALUES (
        v_stop.user_id,v_stop.pair_id,v_stop.base_coingecko_id,
        (SELECT display_symbol FROM public.canonical_demo_pairs WHERE pair_id=v_stop.pair_id),
        'sell','limit',v_stop.amount,v_stop.limit_price,0,v_stop.amount,'pending'
      ) RETURNING id INTO v_child_id;

      INSERT INTO public.canonical_order_reservations(
        order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
        reserved_coingecko_id,reserved_amount,status
      ) VALUES (
        v_child_id,v_stop.user_id,v_stop.pair_id,v_stop.base_coingecko_id,
        'BASE',v_stop.base_coingecko_id,v_stop.amount,'reserved'
      );

      UPDATE public.canonical_order_reservations
      SET released_amount=reserved_amount-consumed_amount,status='released',updated_at=now()
      WHERE id=v_res.id AND status='reserved';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit parent reservation transfer failed'; END IF;

      UPDATE public.canonical_stop_limit_orders
      SET status='child_pending',child_order_id=v_child_id,triggered_at=now(),
          last_error=NULL,updated_at=now()
      WHERE id=v_stop.id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit child link failed'; END IF;

      UPDATE public.canonical_demo_orders
      SET status='triggered',updated_at=now()
      WHERE id=v_stop.parent_order_id AND user_id=v_stop.user_id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit parent transition failed'; END IF;
      v_triggered:=v_triggered+1;
    EXCEPTION WHEN OTHERS THEN
      UPDATE public.canonical_stop_limit_orders
      SET attempt_count=attempt_count+1,last_error=pg_catalog.left(SQLERRM,500),updated_at=now()
      WHERE id=v_stop.id;
      v_skipped:=v_skipped+1;
    END;
  END LOOP;

  RETURN jsonb_build_object('success',true,'triggered',v_triggered,'completed',v_completed,'skipped',v_skipped);
END;
$function$;

CREATE OR REPLACE FUNCTION public.cancel_canonical_conditional_order(p_order_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid:=auth.uid();
  v_order public.canonical_demo_orders%ROWTYPE;
  v_res public.canonical_order_reservations%ROWTYPE;
  v_rows integer;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  SELECT * INTO v_order FROM public.canonical_demo_orders
  WHERE id=p_order_id AND user_id=v_uid AND order_type='conditional' AND status='pending'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Pending canonical conditional order not found'; END IF;
  SELECT * INTO v_res FROM public.canonical_order_reservations
  WHERE order_id=v_order.id AND user_id=v_uid FOR UPDATE;
  IF NOT FOUND OR v_res.status<>'reserved' OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
    RAISE EXCEPTION 'Canonical conditional reservation invalid';
  END IF;
  UPDATE public.canonical_order_reservations
  SET released_amount=reserved_amount-consumed_amount,status='released',updated_at=now()
  WHERE id=v_res.id AND status='reserved';
  GET DIAGNOSTICS v_rows=ROW_COUNT;
  IF v_rows<>1 THEN RAISE EXCEPTION 'Conditional reservation release failed'; END IF;
  UPDATE public.canonical_conditional_orders SET status='cancelled',updated_at=now()
  WHERE order_id=v_order.id AND user_id=v_uid AND status='pending';
  UPDATE public.canonical_demo_orders SET status='cancelled',remaining_amount=amount-filled_amount,updated_at=now()
  WHERE id=v_order.id AND user_id=v_uid AND status='pending';
  RETURN jsonb_build_object('success',true,'order_id',v_order.id,'status','cancelled');
END;
$function$;

CREATE OR REPLACE FUNCTION public.cancel_canonical_stop_limit_order(p_order_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid:=auth.uid();
  v_stop public.canonical_stop_limit_orders%ROWTYPE;
  v_parent public.canonical_demo_orders%ROWTYPE;
  v_res public.canonical_order_reservations%ROWTYPE;
  v_child_filled numeric;
  v_rows integer;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  SELECT * INTO v_parent FROM public.canonical_demo_orders
  WHERE id=p_order_id AND user_id=v_uid AND order_type='stop_limit'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Canonical Stop-Limit order not found'; END IF;
  SELECT * INTO v_stop FROM public.canonical_stop_limit_orders
  WHERE parent_order_id=v_parent.id AND user_id=v_uid FOR UPDATE;
  IF NOT FOUND OR v_stop.status NOT IN ('pending','child_pending') THEN
    RAISE EXCEPTION 'Canonical Stop-Limit order is not cancellable';
  END IF;

  IF v_stop.status='child_pending' THEN
    PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_uid::text,true);
    PERFORM pg_catalog.set_config('request.jwt.claims',
      pg_catalog.jsonb_build_object('sub',v_uid::text,'role','authenticated')::text,true);
    PERFORM public.cancel_canonical_limit_order(v_stop.child_order_id);
    SELECT filled_amount INTO v_child_filled
    FROM public.canonical_demo_orders
    WHERE id=v_stop.child_order_id AND user_id=v_uid;
    PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
    PERFORM pg_catalog.set_config('request.jwt.claims','',true);
  ELSE
    SELECT * INTO v_res FROM public.canonical_order_reservations
    WHERE order_id=v_parent.id AND user_id=v_uid FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved'
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
      RAISE EXCEPTION 'Canonical Stop-Limit reservation invalid';
    END IF;
    UPDATE public.canonical_order_reservations
    SET released_amount=reserved_amount-consumed_amount,status='released',updated_at=now()
    WHERE id=v_res.id AND status='reserved';
  END IF;

  UPDATE public.canonical_stop_limit_orders SET status='cancelled',updated_at=now()
  WHERE id=v_stop.id AND status IN ('pending','child_pending');
  UPDATE public.canonical_demo_orders
  SET filled_amount=LEAST(GREATEST(COALESCE(v_child_filled,v_parent.filled_amount),0),amount),
      remaining_amount=GREATEST(
        amount-LEAST(GREATEST(COALESCE(v_child_filled,v_parent.filled_amount),0),amount),0
      ),
      status='cancelled',updated_at=now()
  WHERE id=v_parent.id AND user_id=v_uid AND status IN ('pending','triggered');
  RETURN jsonb_build_object('success',true,'order_id',v_parent.id,'status','cancelled');
END;
$function$;

REVOKE ALL ON FUNCTION public.place_canonical_conditional_exit(uuid,text,numeric,numeric) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.process_canonical_conditional_orders() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.place_canonical_stop_limit_sell(uuid,numeric,numeric,numeric) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.process_canonical_stop_limit_orders() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.cancel_canonical_conditional_order(uuid) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.cancel_canonical_stop_limit_order(uuid) FROM PUBLIC,anon;

GRANT EXECUTE ON FUNCTION public.place_canonical_conditional_exit(uuid,text,numeric,numeric) TO authenticated,service_role;
GRANT EXECUTE ON FUNCTION public.process_canonical_conditional_orders() TO service_role;
GRANT EXECUTE ON FUNCTION public.place_canonical_stop_limit_sell(uuid,numeric,numeric,numeric) TO authenticated,service_role;
GRANT EXECUTE ON FUNCTION public.process_canonical_stop_limit_orders() TO service_role;
GRANT EXECUTE ON FUNCTION public.cancel_canonical_conditional_order(uuid) TO authenticated,service_role;
GRANT EXECUTE ON FUNCTION public.cancel_canonical_stop_limit_order(uuid) TO authenticated,service_role;

COMMIT;
