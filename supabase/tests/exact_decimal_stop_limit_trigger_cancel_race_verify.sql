DO $verify$
DECLARE
  v_cond public.conditional_orders%ROWTYPE;
  v_parent public.orders%ROWTYPE;
  v_child public.orders%ROWTYPE;
BEGIN
  -- Worker-first: one child is created after the worker owns the parent locks;
  -- cancellation waits, then cancels the child and both parent states.
  SELECT * INTO v_parent FROM public.orders
  WHERE id='81000000-0000-0000-0000-000000000011';
  SELECT * INTO v_cond FROM public.conditional_orders
  WHERE order_id='81000000-0000-0000-0000-000000000011';
  IF v_parent.status<>'cancelled' OR v_parent.filled_amount<>0 OR v_parent.remaining_amount<>1 THEN
    RAISE EXCEPTION 'Worker-first parent state mismatch: %, %, %',
      v_parent.status,v_parent.filled_amount,v_parent.remaining_amount;
  END IF;
  IF v_cond.status<>'cancelled' OR v_cond.execution_order_id IS NULL OR v_cond.attempt_count<>0 THEN
    RAISE EXCEPTION 'Worker-first conditional state mismatch: %, %, %',
      v_cond.status,v_cond.execution_order_id,v_cond.attempt_count;
  END IF;

  SELECT * INTO v_child FROM public.orders WHERE id=v_cond.execution_order_id;
  IF NOT FOUND OR v_child.order_type<>'limit' OR v_child.status<>'cancelled'
     OR v_child.filled_amount<>0 OR v_child.remaining_amount<>1 THEN
    RAISE EXCEPTION 'Worker-first child state mismatch';
  END IF;
  IF (SELECT count(*) FROM public.orders
      WHERE user_id='81000000-0000-0000-0000-000000000001' AND order_type='limit')<>1 THEN
    RAISE EXCEPTION 'Worker-first created zero or duplicate child Limit orders';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.order_reservations
    WHERE order_id='81000000-0000-0000-0000-000000000011'
      AND status='released' AND reserved_amount=10.5105
      AND consumed_amount=0 AND released_amount=10.5105
  ) THEN
    RAISE EXCEPTION 'Worker-first parent reservation was not released exactly once';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.order_reservations
    WHERE order_id=v_child.id AND status='released'
      AND reserved_amount=10.5105 AND consumed_amount=0 AND released_amount=10.5105
  ) THEN
    RAISE EXCEPTION 'Worker-first child reservation was not released exactly once';
  END IF;
  IF (SELECT balance_usdt FROM public.wallets
      WHERE user_id='81000000-0000-0000-0000-000000000001')<>100 THEN
    RAISE EXCEPTION 'Worker-first changed virtual wallet without a fill';
  END IF;
  IF EXISTS (SELECT 1 FROM public.trades WHERE user_id='81000000-0000-0000-0000-000000000001')
     OR EXISTS (SELECT 1 FROM public.transactions WHERE user_id='81000000-0000-0000-0000-000000000001') THEN
    RAISE EXCEPTION 'Worker-first race created a trade or settlement transaction without a fill';
  END IF;

  -- Cancel-first: worker skips locked rows and never creates a child afterward.
  SELECT * INTO v_parent FROM public.orders
  WHERE id='82000000-0000-0000-0000-000000000012';
  SELECT * INTO v_cond FROM public.conditional_orders
  WHERE order_id='82000000-0000-0000-0000-000000000012';
  IF v_parent.status<>'cancelled' OR v_parent.filled_amount<>0 OR v_parent.remaining_amount<>1 THEN
    RAISE EXCEPTION 'Cancel-first parent state mismatch';
  END IF;
  IF v_cond.status<>'cancelled' OR v_cond.execution_order_id IS NOT NULL OR v_cond.attempt_count<>0 THEN
    RAISE EXCEPTION 'Cancel-first conditional state mismatch';
  END IF;
  IF (SELECT count(*) FROM public.orders
      WHERE user_id='82000000-0000-0000-0000-000000000002' AND order_type='limit')<>0 THEN
    RAISE EXCEPTION 'Cancel-first unexpectedly created a child Limit order';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.order_reservations
    WHERE order_id='82000000-0000-0000-0000-000000000012'
      AND status='released' AND reserved_amount=10.5105
      AND consumed_amount=0 AND released_amount=10.5105
  ) THEN
    RAISE EXCEPTION 'Cancel-first parent reservation was not released exactly once';
  END IF;
  IF (SELECT balance_usdt FROM public.wallets
      WHERE user_id='82000000-0000-0000-0000-000000000002')<>100 THEN
    RAISE EXCEPTION 'Cancel-first changed virtual wallet without a fill';
  END IF;
  IF EXISTS (SELECT 1 FROM public.trades WHERE user_id='82000000-0000-0000-0000-000000000002')
     OR EXISTS (SELECT 1 FROM public.transactions WHERE user_id='82000000-0000-0000-0000-000000000002') THEN
    RAISE EXCEPTION 'Cancel-first race created a trade or settlement transaction';
  END IF;
END
$verify$;

DROP TRIGGER digiarz_pause_stop_limit_child_insert ON public.orders;
DROP FUNCTION public.digiarz_pause_stop_limit_child_insert();

SELECT 'two-session pending Stop-Limit trigger/cancellation race: PASS' AS result;
