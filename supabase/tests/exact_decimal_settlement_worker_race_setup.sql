-- Disposable PostgreSQL 17 fixture for the candidate Limit worker advisory-lock race.
-- Deliberately one eligible BUY order; never use against Production.
\set ON_ERROR_STOP on
\ir exact_decimal_limit_worker_setup.sql
\ir ../drafts/2026-11-15_exact_decimal_process_limit_orders.sql

INSERT INTO public.profiles(id,is_active)
VALUES ('a1000000-0000-0000-0000-000000000001',true);
INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled)
VALUES ('BTCUSDT','USDT',true);
INSERT INTO public.market_prices(symbol,price,updated_at)
VALUES ('BTCUSDT',10,now());
INSERT INTO public.wallets(user_id,balance_usdt)
VALUES ('a1000000-0000-0000-0000-000000000001',100);
INSERT INTO public.orders(id,user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status)
VALUES ('b1000000-0000-0000-0000-000000000001','a1000000-0000-0000-0000-000000000001',
        'BTCUSDT','buy','limit',1,10,0,1,'pending');
INSERT INTO public.order_reservations(id,order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status)
VALUES ('c1000000-0000-0000-0000-000000000001','b1000000-0000-0000-0000-000000000001',
        'a1000000-0000-0000-0000-000000000001','USDT',10.02,0,0,'reserved');
