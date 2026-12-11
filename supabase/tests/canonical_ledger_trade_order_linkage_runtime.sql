\set ON_ERROR_STOP on
BEGIN;
DO $$
DECLARE
  v_user uuid := 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11';
  v_pair uuid := 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee01';
  v_base text := 'canonical-sell-race-asset';
  v_order_a uuid := gen_random_uuid();
  v_order_b uuid := gen_random_uuid();
  v_trade uuid := gen_random_uuid();
  v_wrong_side_trade uuid := gen_random_uuid();
  v_rejected boolean := false;
BEGIN
  INSERT INTO public.canonical_demo_orders
    (id,user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
     amount,price,filled_amount,remaining_amount,status,idempotency_key,request_payload)
  VALUES
    (v_order_a,v_user,v_pair,v_base,'CSRAUSDT','buy','market',1,10,1,0,'filled',
     'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee21','{"fixture":"ledger-link-a"}'),
    (v_order_b,v_user,v_pair,v_base,'CSRAUSDT','buy','market',1,10,1,0,'filled',
     'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee22','{"fixture":"ledger-link-b"}');

  INSERT INTO public.canonical_demo_trades
    (id,order_id,user_id,pair_id,base_coingecko_id,side,amount,price,fee,quote_amount,idempotency_key)
  VALUES
    (v_trade,v_order_a,v_user,v_pair,v_base,'buy',1,10,0,10,'fixture-trade-ledger-link');

  -- A trade cannot claim the opposite side from its parent order.
  v_rejected := false;
  BEGIN
    INSERT INTO public.canonical_demo_trades
      (id,order_id,user_id,pair_id,base_coingecko_id,side,amount,price,fee,quote_amount,idempotency_key)
    VALUES
      (v_wrong_side_trade,v_order_a,v_user,v_pair,v_base,'sell',1,10,0,10,'fixture-wrong-parent-side');
  EXCEPTION WHEN foreign_key_violation THEN
    v_rejected := true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Trade with side different from its parent order was accepted';
  END IF;

  BEGIN
    INSERT INTO public.canonical_demo_ledger_entries
      (user_id,order_id,trade_id,asset_key,entry_type,amount,idempotency_key)
    VALUES
      (v_user,v_order_b,v_trade,v_base,'trade',1,'fixture-mismatched-trade-order');
  EXCEPTION WHEN foreign_key_violation THEN
    v_rejected := true;
  END;

  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Mismatched trade/order ledger posting was accepted';
  END IF;

  INSERT INTO public.canonical_demo_ledger_entries
    (user_id,order_id,trade_id,asset_key,entry_type,amount,idempotency_key)
  VALUES
    (v_user,v_order_a,v_trade,v_base,'trade',1,'fixture-matched-trade-order');

  v_rejected := false;
  BEGIN
    INSERT INTO public.canonical_demo_ledger_entries
      (user_id,order_id,trade_id,asset_key,entry_type,amount,idempotency_key)
    VALUES
      (v_user,NULL,v_trade,v_base,'trade',1,'fixture-null-order-trade');
  EXCEPTION WHEN check_violation THEN
    v_rejected := true;
  END;

  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Trade-linked ledger posting without order_id was accepted';
  END IF;

  -- Trade and fee ledger entries must always identify the exact fill.
  v_rejected := false;
  BEGIN
    INSERT INTO public.canonical_demo_ledger_entries
      (user_id,order_id,trade_id,asset_key,entry_type,amount,idempotency_key)
    VALUES
      (v_user,v_order_a,NULL,'USDT','trade',-10,'fixture-orphan-trade-entry');
  EXCEPTION WHEN check_violation THEN
    v_rejected := true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Trade ledger posting without trade_id was accepted';
  END IF;

  v_rejected := false;
  BEGIN
    INSERT INTO public.canonical_demo_ledger_entries
      (user_id,order_id,trade_id,asset_key,entry_type,amount,idempotency_key)
    VALUES
      (v_user,v_order_a,NULL,'USDT','fee',-0.1,'fixture-orphan-fee-entry');
  EXCEPTION WHEN check_violation THEN
    v_rejected := true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'Fee ledger posting without trade_id was accepted';
  END IF;
END $$;
ROLLBACK;
SELECT 'canonical ledger trade/order mismatch and parent-side rejection: PASS' AS result;
