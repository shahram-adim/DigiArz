-- Executes the captured 2026-11-26 Production Limit worker body only in disposable PostgreSQL 17 CI.
-- This deliberately uses 8-place settlement values; it is NOT the 18-place candidate test.
INSERT INTO public.profiles(id,is_active) VALUES
 ('91000000-0000-0000-0000-000000000001',true),
 ('92000000-0000-0000-0000-000000000002',true);
INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled)
 VALUES ('BTCUSDT','USDT',true);
INSERT INTO public.market_prices(symbol,price,updated_at)
 VALUES ('BTCUSDT',10,now());
INSERT INTO public.wallets(user_id,balance_usdt) VALUES
 ('91000000-0000-0000-0000-000000000001',1000),
 ('92000000-0000-0000-0000-000000000002',0);
INSERT INTO public.asset_balances(user_id,asset,balance) VALUES
 ('91000000-0000-0000-0000-000000000001','BTC',0),
 ('92000000-0000-0000-0000-000000000002','BTC',2);
INSERT INTO public.orders(id,user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status) VALUES
 ('a9100000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001','BTCUSDT','buy','limit',1,10,0,1,'pending'),
 ('b9200000-0000-0000-0000-000000000002','92000000-0000-0000-0000-000000000002','BTCUSDT','sell','limit',1,10,0,1,'pending');
INSERT INTO public.order_reservations(id,order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status) VALUES
 ('a9100000-0000-0000-0000-000000000011','a9100000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001','USDT',10.01,0,0,'reserved'),
 ('b9200000-0000-0000-0000-000000000022','b9200000-0000-0000-0000-000000000002','92000000-0000-0000-0000-000000000002','BTC',1,0,0,'reserved');

SELECT public.process_limit_orders();
SELECT public.process_limit_orders();
SELECT public.process_limit_orders();
SELECT public.process_limit_orders();

DO $assert$
BEGIN
 IF (SELECT status FROM public.orders WHERE id='a9100000-0000-0000-0000-000000000001') <> 'filled'
 OR (SELECT status FROM public.orders WHERE id='b9200000-0000-0000-0000-000000000002') <> 'filled' THEN
  RAISE EXCEPTION 'captured worker did not complete both 25-percent fills in four cycles';
 END IF;
 IF (SELECT balance_usdt FROM public.wallets WHERE user_id='91000000-0000-0000-0000-000000000001') <> 989.99
 OR (SELECT balance FROM public.asset_balances WHERE user_id='91000000-0000-0000-0000-000000000001' AND asset='BTC') <> 1 THEN
  RAISE EXCEPTION 'captured worker buy-side wallet/base accounting mismatch';
 END IF;
 IF (SELECT balance_usdt FROM public.wallets WHERE user_id='92000000-0000-0000-0000-000000000002') <> 9.99
 OR (SELECT balance FROM public.asset_balances WHERE user_id='92000000-0000-0000-0000-000000000002' AND asset='BTC') <> 1 THEN
  RAISE EXCEPTION 'captured worker sell-side wallet/base accounting mismatch';
 END IF;
 IF (SELECT consumed_amount FROM public.order_reservations WHERE order_id='a9100000-0000-0000-0000-000000000001') <> 10.01
 OR (SELECT consumed_amount FROM public.order_reservations WHERE order_id='b9200000-0000-0000-0000-000000000002') <> 1 THEN
  RAISE EXCEPTION 'captured worker reservation consumption mismatch';
 END IF;
 IF (SELECT count(*) FROM public.trades WHERE order_id IN ('a9100000-0000-0000-0000-000000000001','b9200000-0000-0000-0000-000000000002')) <> 8
 OR (SELECT sum(amount) FROM public.transactions WHERE user_id='91000000-0000-0000-0000-000000000001') <> 10.01
 OR (SELECT sum(amount) FROM public.transactions WHERE user_id='92000000-0000-0000-0000-000000000002') <> 9.99 THEN
  RAISE EXCEPTION 'captured worker trade/transaction ledger mismatch';
 END IF;
END
$assert$;
SELECT 'captured Production Limit worker 8-place buy/sell accounting: PASS' AS result;


-- Precision-boundary characterization against the captured Production worker.
-- This intentionally asserts the observed mismatch; PASS reproduces the defect
-- and does NOT approve accounting or the captured function for rollout.
INSERT INTO public.profiles(id,is_active)
VALUES ('93000000-0000-0000-0000-000000000003',true);
UPDATE public.market_prices
SET price=10.123456789, updated_at=now()
WHERE symbol='BTCUSDT';
INSERT INTO public.wallets(user_id,balance_usdt)
VALUES ('93000000-0000-0000-0000-000000000003',100);
INSERT INTO public.orders(id,user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status) VALUES
 ('c9300000-0000-0000-0000-000000000003','93000000-0000-0000-0000-000000000003','BTCUSDT','buy','limit',1,11,0,1,'pending');
INSERT INTO public.order_reservations(id,order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status) VALUES
 ('c9300000-0000-0000-0000-000000000033','c9300000-0000-0000-0000-000000000003','93000000-0000-0000-0000-000000000003','USDT',10.133580245789,0,0,'reserved');

SELECT public.process_limit_orders();
SELECT public.process_limit_orders();
SELECT public.process_limit_orders();
SELECT public.process_limit_orders();

DO $precision_boundary$
DECLARE
 v_consumed numeric;
 v_ledger numeric;
 v_wallet_delta numeric;
 v_gap numeric;
BEGIN
 SELECT consumed_amount INTO v_consumed
 FROM public.order_reservations
 WHERE order_id='c9300000-0000-0000-0000-000000000003';
 SELECT COALESCE(sum(amount),0) INTO v_ledger
 FROM public.transactions
 WHERE user_id='93000000-0000-0000-0000-000000000003';
 SELECT 100-balance_usdt INTO v_wallet_delta
 FROM public.wallets
 WHERE user_id='93000000-0000-0000-0000-000000000003';
 v_gap := v_consumed-v_ledger;

 IF (SELECT status FROM public.orders WHERE id='c9300000-0000-0000-0000-000000000003') <> 'filled'
    OR (SELECT count(*) FROM public.trades WHERE order_id='c9300000-0000-0000-0000-000000000003') <> 4 THEN
   RAISE EXCEPTION 'captured worker precision-boundary order did not complete four fills';
 END IF;
 IF v_consumed <> 10.133580245789
    OR v_ledger <> 10.13358024
    OR v_wallet_delta <> 10.13358024
    OR v_gap <> 0.000000005789 THEN
   RAISE EXCEPTION 'unexpected captured-worker precision boundary: consumed %, ledger %, wallet delta %, gap %',
     v_consumed,v_ledger,v_wallet_delta,v_gap;
 END IF;
 RAISE NOTICE 'DIAGNOSTIC ONLY: captured worker reservation %, wallet debit %, ledger %, unreconciled gap %',
   v_consumed,v_wallet_delta,v_ledger,v_gap;
END
$precision_boundary$;
SELECT 'captured Production worker precision-boundary discrepancy reproduced; accounting remains BLOCKED' AS result;
