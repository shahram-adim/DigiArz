-- Regression probe for cross-worker Stop-Limit execution.
-- This intentionally proves the recovered source behavior in a disposable PostgreSQL 17 DB.
-- A sell Stop-Limit (stop=100, limit=95) at market=110 must NOT trigger in its
-- dedicated worker, but the generic TP/SL worker currently selects it and market-sells.

CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
$$ SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid $$;

\i supabase/tests/fixtures/recovered_order_lifecycle_schema_2026-12-01.sql
\i supabase/tests/fixtures/recovered_order_lifecycle_functions_2026-12-01.sql
\i supabase/tests/fixtures/recovered_order_lifecycle_helpers_2026-12-01.sql

CREATE TRIGGER guard_active_account_orders
BEFORE INSERT ON public.orders
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
CREATE TRIGGER guard_active_account_trades
BEFORE INSERT ON public.trades
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
CREATE TRIGGER guard_active_account_transactions
BEFORE INSERT ON public.transactions
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();

INSERT INTO public.profiles(id,email,is_active)
VALUES ('22222222-2222-4222-8222-222222222222','stop-limit-probe@example.invalid',true);
INSERT INTO public.wallets(user_id,balance_usdt,balance_irr)
VALUES ('22222222-2222-4222-8222-222222222222',10000,1000000000);
INSERT INTO public.asset_balances(user_id,asset,balance)
VALUES ('22222222-2222-4222-8222-222222222222','BTC',5);
INSERT INTO public.demo_trading_fees(quote_asset,maker_fee_rate,taker_fee_rate)
VALUES ('USDT',0.001,0.001);
INSERT INTO public.crypto_assets(coingecko_id) VALUES ('bitcoin');
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,quote_asset,is_enabled)
VALUES ('BTCUSDT','bitcoin','USDT',true);
INSERT INTO public.market_prices(symbol,price,source,updated_at)
VALUES ('BTCUSDT',110,'local-fixture',now());

SELECT set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',false);
SELECT set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',false);

CREATE TEMP TABLE placed AS
SELECT public.place_stop_limit_order('BTCUSDT','sell',1,100,95) AS result;

DO $$
DECLARE
  v_order_id uuid;
  v_cond public.conditional_orders%ROWTYPE;
  v_parent public.orders%ROWTYPE;
  v_result jsonb;
  v_balance numeric;
  v_trade_price numeric;
BEGIN
  v_order_id := (SELECT (result->>'order_id')::uuid FROM placed);
  SELECT * INTO v_cond FROM public.conditional_orders WHERE order_id=v_order_id;
  SELECT * INTO v_parent FROM public.orders WHERE id=v_order_id;

  IF v_cond.order_kind<>'stop_limit' OR v_cond.status<>'pending'
     OR v_cond.trigger_price<>100 OR v_cond.limit_price<>95
     OR v_parent.status<>'pending' THEN
    RAISE EXCEPTION 'Stop-Limit setup failed: %, %',row_to_json(v_cond),row_to_json(v_parent);
  END IF;

  -- Dedicated Stop-Limit worker should skip this sell order because 110 > stop 100.
  v_result := public.process_stop_limit_orders();
  IF COALESCE((v_result->>'triggered')::integer,0)<>0 THEN
    RAISE EXCEPTION 'Dedicated Stop-Limit worker unexpectedly triggered above stop: %',v_result;
  END IF;

  -- The generic conditional worker has no order_kind filter and no Stop-Limit
  -- trigger/limit gate, so it erroneously executes this order as a market sell.
  v_result := public.process_conditional_orders();
  IF COALESCE((v_result->>'processed')::integer,0)<>1 THEN
    RAISE EXCEPTION 'Expected generic worker to reproduce cross-worker execution, got %',v_result;
  END IF;

  SELECT * INTO v_cond FROM public.conditional_orders WHERE order_id=v_order_id;
  SELECT * INTO v_parent FROM public.orders WHERE id=v_order_id;
  SELECT balance INTO v_balance FROM public.asset_balances
  WHERE user_id=v_parent.user_id AND asset='BTC';
  SELECT price INTO v_trade_price FROM public.trades
  WHERE order_id=v_cond.execution_order_id;

  IF v_cond.status<>'filled' OR v_parent.status<>'filled'
     OR v_parent.filled_amount<>1 OR v_trade_price<>110
     OR v_balance<>4 THEN
    RAISE EXCEPTION 'Cross-worker Stop-Limit execution not reproduced: conditional %, parent %, balance %, trade price %',
      row_to_json(v_cond),row_to_json(v_parent),v_balance,v_trade_price;
  END IF;

  RAISE NOTICE 'PASS: reproduced hazard — generic TP/SL worker market-executes pending Stop-Limit at 110 although sell stop=100 and limit=95; dedicated worker correctly skipped it';
END;
$$;
