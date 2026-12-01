-- Proof for the proposed TP/SL-only conditional worker guard.
-- Disposable PostgreSQL 17 only; the proposed function override is test-only.
-- The test also asserts that ordinary TP execution remains enabled.

CREATE SCHEMA auth;
CREATE SCHEMA private;

\i supabase/tests/fixtures/recovered_order_lifecycle_schema_2026-12-01.sql
\i supabase/tests/fixtures/recovered_order_lifecycle_functions_2026-12-01.sql
\i supabase/tests/fixtures/recovered_order_lifecycle_helpers_2026-12-01.sql
\i supabase/drafts/2026-12-01_conditional_worker_stop_limit_admission_guard.sql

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
VALUES ('55555555-5555-4555-8555-555555555555','worker-guard@example.invalid',true);
INSERT INTO public.wallets(user_id,balance_usdt,balance_irr)
VALUES ('55555555-5555-4555-8555-555555555555',10000,1000000000);
INSERT INTO public.asset_balances(user_id,asset,balance)
VALUES ('55555555-5555-4555-8555-555555555555','BTC',5);
INSERT INTO public.demo_trading_fees(quote_asset,maker_fee_rate,taker_fee_rate)
VALUES ('USDT',0.001,0.001);
INSERT INTO public.crypto_assets(coingecko_id) VALUES ('bitcoin');
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,quote_asset,is_enabled)
VALUES ('BTCUSDT','bitcoin','USDT',true);
INSERT INTO public.market_prices(symbol,price,source,updated_at)
VALUES ('BTCUSDT',110,'local-fixture',now());

SELECT set_config('request.jwt.claim.sub','55555555-5555-4555-8555-555555555555',false);
SELECT set_config('request.jwt.claims','{"sub":"55555555-5555-4555-8555-555555555555","role":"authenticated"}',false);

CREATE TEMP TABLE stop_placed AS
SELECT public.place_stop_limit_order('BTCUSDT','sell',1,100,95) AS result;
CREATE TEMP TABLE tp_placed AS
SELECT public.place_conditional_exit_order('BTCUSDT','take_profit',1,100) AS result;

-- The generic worker should execute TP only, leaving Stop-Limit untouched.
SELECT public.process_conditional_orders();

DO $$
DECLARE
  v_stop_id uuid := (SELECT (result->>'order_id')::uuid FROM stop_placed);
  v_tp_id uuid := (SELECT (result->>'order_id')::uuid FROM tp_placed);
  v_stop public.conditional_orders%ROWTYPE;
  v_tp public.conditional_orders%ROWTYPE;
  v_stop_parent public.orders%ROWTYPE;
  v_stop_res public.order_reservations%ROWTYPE;
  v_balance numeric;
BEGIN
  SELECT * INTO v_stop FROM public.conditional_orders WHERE order_id=v_stop_id;
  SELECT * INTO v_tp FROM public.conditional_orders WHERE order_id=v_tp_id;
  SELECT * INTO v_stop_parent FROM public.orders WHERE id=v_stop_id;
  SELECT * INTO v_stop_res FROM public.order_reservations WHERE order_id=v_stop_id;
  SELECT balance INTO v_balance FROM public.asset_balances
  WHERE user_id=v_stop.user_id AND asset='BTC';

  IF v_tp.status<>'filled' OR v_stop.status<>'pending'
     OR v_stop_parent.status<>'pending' OR v_stop_res.status<>'reserved'
     OR v_balance<>4 THEN
    RAISE EXCEPTION 'TP/SL-only guard failed: TP %, Stop-Limit %, parent %, reservation %, BTC %',
      row_to_json(v_tp),row_to_json(v_stop),row_to_json(v_stop_parent),
      row_to_json(v_stop_res),v_balance;
  END IF;
END;
$$;

-- Dedicated worker must still honor the Stop-Limit stop threshold.
SELECT public.process_stop_limit_orders();

DO $$
DECLARE
  v_stop_id uuid := (SELECT (result->>'order_id')::uuid FROM stop_placed);
  v_stop public.conditional_orders%ROWTYPE;
BEGIN
  SELECT * INTO v_stop FROM public.conditional_orders WHERE order_id=v_stop_id;
  IF v_stop.status<>'pending' OR v_stop.execution_order_id IS NOT NULL THEN
    RAISE EXCEPTION 'Stop-Limit should remain pending while sell market 110 is above stop 100: %',
      row_to_json(v_stop);
  END IF;
END;
$$;

UPDATE public.market_prices SET price=97,updated_at=now() WHERE symbol='BTCUSDT';
SELECT public.process_stop_limit_orders();

DO $$
DECLARE
  v_stop_id uuid := (SELECT (result->>'order_id')::uuid FROM stop_placed);
  v_stop public.conditional_orders%ROWTYPE;
  v_parent public.orders%ROWTYPE;
  v_child public.orders%ROWTYPE;
  v_parent_res public.order_reservations%ROWTYPE;
  v_child_res public.order_reservations%ROWTYPE;
BEGIN
  SELECT * INTO v_stop FROM public.conditional_orders WHERE order_id=v_stop_id;
  SELECT * INTO v_parent FROM public.orders WHERE id=v_stop_id;
  SELECT * INTO v_child FROM public.orders WHERE id=v_stop.execution_order_id;
  SELECT * INTO v_parent_res FROM public.order_reservations WHERE order_id=v_stop_id;
  SELECT * INTO v_child_res FROM public.order_reservations WHERE order_id=v_stop.execution_order_id;

  IF v_stop.status<>'triggered' OR v_stop.execution_order_id IS NULL
     OR v_parent.status<>'triggered' OR v_child.order_type<>'limit'
     OR v_child.status<>'pending'
     OR v_parent_res.status<>'released'
     OR v_child_res.status<>'reserved' OR v_child_res.reserved_amount<>1 THEN
    RAISE EXCEPTION 'Dedicated Stop-Limit worker did not create a valid child Limit: stop %, parent %, child %, parent reservation %, child reservation %',
      row_to_json(v_stop),row_to_json(v_parent),row_to_json(v_child),
      row_to_json(v_parent_res),row_to_json(v_child_res);
  END IF;

  RAISE NOTICE 'PASS: proposed TP/SL-only guard leaves Stop-Limit to dedicated worker while TP still executes; dedicated worker triggers only at stop threshold';
END;
$$;
