-- Disposable source-faithful regression for the current ticker-only Limit RPC.
-- Demonstrates that two distinct canonical assets sharing ticker AERO cannot
-- be independently addressed: place_limit_order accepts only AEROUSDT and
-- both reservations are charged against the same legacy AERO balance.
-- CI only; never run against Production.
BEGIN;

ALTER TABLE public.wallets ALTER COLUMN balance_usdt SET DEFAULT 200;
INSERT INTO public.profiles(id,is_active)
VALUES ('22222222-2222-4222-8222-222222222222',true);
INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled)
VALUES ('AEROUSDT','USDT',true);
INSERT INTO public.wallets(user_id,balance_usdt)
VALUES ('22222222-2222-4222-8222-222222222222',1000);
INSERT INTO public.asset_balances(user_id,asset,balance)
VALUES ('22222222-2222-4222-8222-222222222222','AERO',10);
SELECT set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);

DO $test$
DECLARE
  v_first jsonb;
  v_second jsonb;
  v_count integer;
  v_reserved numeric;
BEGIN
  -- These calls could represent either of the two AERO canonical IDs in the
  -- 56-asset inventory. The current RPC has no parameter for that identity.
  v_first := public.place_limit_order('AEROUSDT','sell',2,1);
  v_second := public.place_limit_order('AEROUSDT','sell',3,1);

  IF v_first->>'success' <> 'true' OR v_second->>'success' <> 'true' THEN
    RAISE EXCEPTION 'Expected both ticker-only Limit calls to execute: %, %',v_first,v_second;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.asset_balances
  WHERE user_id='22222222-2222-4222-8222-222222222222' AND asset='AERO';
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'Expected one legacy AERO balance namespace, got %',v_count;
  END IF;

  SELECT count(*),sum(reserved_amount) INTO v_count,v_reserved
  FROM public.order_reservations
  WHERE user_id='22222222-2222-4222-8222-222222222222'
    AND asset='AERO' AND status='reserved';
  IF v_count <> 2 OR v_reserved <> 5 THEN
    RAISE EXCEPTION 'Expected two reservations merged into legacy AERO namespace; rows %, reserved %',v_count,v_reserved;
  END IF;

  IF (SELECT count(*) FROM public.orders
      WHERE user_id='22222222-2222-4222-8222-222222222222'
        AND symbol='AEROUSDT' AND order_type='limit') <> 2 THEN
    RAISE EXCEPTION 'Expected two indistinguishable ticker-only Limit orders';
  END IF;

  -- Run the actual current worker against the same ticker-only market quote.
  INSERT INTO public.market_prices(symbol,price,updated_at)
  VALUES ('AEROUSDT',1,now());
  PERFORM public.process_limit_orders();

  IF (SELECT count(*) FROM public.orders
      WHERE user_id='22222222-2222-4222-8222-222222222222'
        AND order_type='limit' AND filled_amount > 0) <> 2 THEN
    RAISE EXCEPTION 'Expected both same-ticker orders to be processed by the legacy worker';
  END IF;
  IF (SELECT count(*) FROM public.trades
      WHERE user_id='22222222-2222-4222-8222-222222222222'
        AND symbol='AEROUSDT') <> 2 THEN
    RAISE EXCEPTION 'Expected both fills to be recorded under indistinguishable AEROUSDT';
  END IF;
  IF (SELECT balance FROM public.asset_balances
      WHERE user_id='22222222-2222-4222-8222-222222222222'
        AND asset='AERO') <> 8.75 THEN
    RAISE EXCEPTION 'Expected worker to debit both fills from the single legacy AERO balance';
  END IF;

  RAISE NOTICE 'CONFIRMED: current place_limit_order and process_limit_orders cannot distinguish canonical assets sharing AERO; reservations, fills and balance debits share one legacy asset namespace.';
END
$test$;

ROLLBACK;
