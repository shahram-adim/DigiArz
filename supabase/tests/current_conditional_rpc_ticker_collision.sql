-- Disposable source-faithful regression for the current ticker-only TP/SL worker.
-- Two distinct canonical assets that both map to AERO cannot be separated by
-- conditional_orders.symbol or execute_demo_trade(p_symbol); both exits debit
-- the same legacy AERO balance. CI only; never run against Production.
BEGIN;

INSERT INTO public.profiles(id,is_active)
VALUES ('33333333-3333-4333-8333-333333333333',true);
INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled)
VALUES ('AEROUSDT','USDT',true);
INSERT INTO public.wallets(user_id,balance_usdt)
VALUES ('33333333-3333-4333-8333-333333333333',1000);
INSERT INTO public.asset_balances(user_id,asset,balance)
VALUES ('33333333-3333-4333-8333-333333333333','AERO',10);
INSERT INTO public.market_prices(symbol,price,updated_at)
VALUES ('AEROUSDT',2,now());

-- These two parent orders stand for separate canonical asset IDs with the
-- same ticker. The legacy schema records only AEROUSDT and AERO.
INSERT INTO public.orders
  (id,user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status)
VALUES
 ('33333333-3333-4333-8333-333333333341','33333333-3333-4333-8333-333333333333','AEROUSDT','sell','conditional',1,2,0,1,'pending'),
 ('33333333-3333-4333-8333-333333333342','33333333-3333-4333-8333-333333333333','AEROUSDT','sell','conditional',1,2,0,1,'pending');

INSERT INTO public.order_reservations
  (order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status)
VALUES
 ('33333333-3333-4333-8333-333333333341','33333333-3333-4333-8333-333333333333','AERO',1,0,0,'reserved'),
 ('33333333-3333-4333-8333-333333333342','33333333-3333-4333-8333-333333333333','AERO',1,0,0,'reserved');

INSERT INTO public.conditional_orders
  (id,order_id,user_id,symbol,side,order_kind,trigger_price,amount,status)
VALUES
 ('33333333-3333-4333-8333-333333333351','33333333-3333-4333-8333-333333333341','33333333-3333-4333-8333-333333333333','AEROUSDT','sell','take_profit',1,1,'pending'),
 ('33333333-3333-4333-8333-333333333352','33333333-3333-4333-8333-333333333342','33333333-3333-4333-8333-333333333333','AEROUSDT','sell','take_profit',1,1,'pending');

SELECT public.process_conditional_orders();

DO $test$
DECLARE v_balance numeric; v_filled integer; v_trades integer; v_consumed integer;
BEGIN
  SELECT balance INTO v_balance FROM public.asset_balances
  WHERE user_id='33333333-3333-4333-8333-333333333333' AND asset='AERO';
  SELECT count(*) INTO v_filled FROM public.conditional_orders
  WHERE user_id='33333333-3333-4333-8333-333333333333' AND status='filled';
  SELECT count(*) INTO v_trades FROM public.trades
  WHERE user_id='33333333-3333-4333-8333-333333333333' AND symbol='AEROUSDT' AND side='sell';
  SELECT count(*) INTO v_consumed FROM public.order_reservations
  WHERE user_id='33333333-3333-4333-8333-333333333333' AND asset='AERO' AND status='consumed';

  IF v_balance <> 8 OR v_filled <> 2 OR v_trades <> 2 OR v_consumed <> 2 THEN
    RAISE EXCEPTION 'Expected both ticker-only TP/SL exits to consume shared AERO balance; balance %, filled %, trades %, reservations %',
      v_balance,v_filled,v_trades,v_consumed;
  END IF;
  RAISE NOTICE 'CONFIRMED: current process_conditional_orders and execute_demo_trade cannot distinguish canonical assets sharing AERO; both TP/SL exits debit one legacy AERO balance.';
END
$test$;

ROLLBACK;
