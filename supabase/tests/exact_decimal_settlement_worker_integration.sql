-- End-to-end candidate worker settlement test. DISPOSABLE PostgreSQL 17 CI ONLY.
-- Executes the draft worker against isolated fixture tables. This is not a
-- production-schema parity proof, migration, rollout approval, or live worker change.
\set ON_ERROR_STOP on
\ir exact_decimal_limit_worker_setup.sql
\ir ../drafts/2026-11-15_exact_decimal_process_limit_orders.sql

INSERT INTO public.profiles(id,is_active) VALUES
 ('a1000000-0000-0000-0000-000000000001',true),
 ('a2000000-0000-0000-0000-000000000002',true),
 ('a3000000-0000-0000-0000-000000000003',true),
 ('a4000000-0000-0000-0000-000000000004',true);
INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled) VALUES
 ('BTCUSDT','USDT',true),('ETHUSDT','USDT',true);
INSERT INTO public.market_prices(symbol,price,updated_at) VALUES
 ('BTCUSDT',10.123456789,now()),('ETHUSDT',0.1,now());
INSERT INTO public.wallets(user_id,balance_usdt) VALUES
 ('a1000000-0000-0000-0000-000000000001',100),
 ('a2000000-0000-0000-0000-000000000002',0),
 ('a3000000-0000-0000-0000-000000000003',100),
 ('a4000000-0000-0000-0000-000000000004',100);
INSERT INTO public.asset_balances(user_id,asset,balance) VALUES
 ('a2000000-0000-0000-0000-000000000002','BTC',1),
 ('a4000000-0000-0000-0000-000000000004','ETH',0);

INSERT INTO public.orders(id,user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status) VALUES
 ('b1000000-0000-0000-0000-000000000001','a1000000-0000-0000-0000-000000000001','BTCUSDT','buy','limit',1,10.123456789,0,1,'pending'),
 ('b2000000-0000-0000-0000-000000000002','a2000000-0000-0000-0000-000000000002','BTCUSDT','sell','limit',1,10,0,1,'pending'),
 -- The first BUY partial fill needs 2.53339506; this reservation is deliberately too small.
 ('b3000000-0000-0000-0000-000000000003','a3000000-0000-0000-0000-000000000003','BTCUSDT','buy','limit',1,10.123456789,0,1,'pending'),
 -- Positive base quantity whose quote gross rounds to zero must never fill.
 ('b4000000-0000-0000-0000-000000000004','a4000000-0000-0000-0000-000000000004','ETHUSDT','buy','limit',0.000000001,0.1,0,0.000000001,'pending');

INSERT INTO public.order_reservations(id,order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status) VALUES
 ('c1000000-0000-0000-0000-000000000001','b1000000-0000-0000-0000-000000000001','a1000000-0000-0000-0000-000000000001','USDT',10.133581,0,0,'reserved'),
 ('c2000000-0000-0000-0000-000000000002','b2000000-0000-0000-0000-000000000002','a2000000-0000-0000-0000-000000000002','BTC',1,0,0,'reserved'),
 ('c3000000-0000-0000-0000-000000000003','b3000000-0000-0000-0000-000000000003','a3000000-0000-0000-0000-000000000003','USDT',2.5,0,0,'reserved'),
 ('c4000000-0000-0000-0000-000000000004','b4000000-0000-0000-0000-000000000004','a4000000-0000-0000-0000-000000000004','USDT',1,0,0,'reserved');

-- Four worker cycles should complete both normal orders in four 25% fills.
SELECT public.process_limit_orders();
SELECT public.process_limit_orders();
SELECT public.process_limit_orders();
SELECT public.process_limit_orders();

DO $assert$
DECLARE v_buy_wallet numeric; v_sell_wallet numeric; v_buy_ledger numeric; v_sell_ledger numeric;
BEGIN
 IF (SELECT status FROM public.orders WHERE id='b1000000-0000-0000-0000-000000000001') <> 'filled'
 OR (SELECT status FROM public.orders WHERE id='b2000000-0000-0000-0000-000000000002') <> 'filled' THEN
   RAISE EXCEPTION 'candidate worker did not complete BUY and SELL in four cycles';
 END IF;
 IF (SELECT count(*) FROM public.trades WHERE order_id IN
   ('b1000000-0000-0000-0000-000000000001','b2000000-0000-0000-0000-000000000002')) <> 8 THEN
   RAISE EXCEPTION 'expected four partial fills per normal order';
 END IF;
 SELECT 100-balance_usdt INTO v_buy_wallet FROM public.wallets
 WHERE user_id='a1000000-0000-0000-0000-000000000001';
 SELECT balance_usdt INTO v_sell_wallet FROM public.wallets
 WHERE user_id='a2000000-0000-0000-0000-000000000002';
 SELECT COALESCE(sum(amount),0) INTO v_buy_ledger FROM public.transactions
 WHERE user_id='a1000000-0000-0000-0000-000000000001';
 SELECT COALESCE(sum(amount),0) INTO v_sell_ledger FROM public.transactions
 WHERE user_id='a2000000-0000-0000-0000-000000000002';
 IF v_buy_wallet <> 10.13358024 OR v_buy_ledger <> v_buy_wallet THEN
   RAISE EXCEPTION 'BUY wallet/ledger mismatch: wallet %, ledger %',v_buy_wallet,v_buy_ledger;
 END IF;
 IF v_sell_wallet <> 10.11333336 OR v_sell_ledger <> v_sell_wallet THEN
   RAISE EXCEPTION 'SELL wallet/ledger mismatch: wallet %, ledger %',v_sell_wallet,v_sell_ledger;
 END IF;
 IF (SELECT balance FROM public.asset_balances WHERE user_id='a1000000-0000-0000-0000-000000000001' AND asset='BTC') <> 1
 OR (SELECT balance FROM public.asset_balances WHERE user_id='a2000000-0000-0000-0000-000000000002' AND asset='BTC') <> 0 THEN
   RAISE EXCEPTION 'base asset balances mismatch after BUY/SELL';
 END IF;
 IF (SELECT consumed_amount FROM public.order_reservations WHERE order_id='b1000000-0000-0000-0000-000000000001') <> 10.13358024
 OR (SELECT consumed_amount FROM public.order_reservations WHERE order_id='b2000000-0000-0000-0000-000000000002') <> 1 THEN
   RAISE EXCEPTION 'reservation consumption mismatch';
 END IF;
 -- Insufficient reservation and zero-quote tiny fill are safely skipped.
 IF (SELECT filled_amount FROM public.orders WHERE id='b3000000-0000-0000-0000-000000000003') <> 0
 OR (SELECT filled_amount FROM public.orders WHERE id='b4000000-0000-0000-0000-000000000004') <> 0
 OR EXISTS (SELECT 1 FROM public.trades WHERE order_id IN
   ('b3000000-0000-0000-0000-000000000003','b4000000-0000-0000-0000-000000000004')) THEN
   RAISE EXCEPTION 'insufficient-reserve or zero-quote order unexpectedly filled';
 END IF;
 RAISE NOTICE 'DRAFT WORKER BUY/SELL 4-fill settlement, wallet/ledger/reservation, insufficient reserve and zero-quote guard: PASS';
END
$assert$;
