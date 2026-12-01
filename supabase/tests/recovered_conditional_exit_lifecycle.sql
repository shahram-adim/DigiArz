-- Source-faithful TP/SL conditional lifecycle and cancellation regression.
-- Runs only in disposable PostgreSQL 17.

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
VALUES ('33333333-3333-4333-8333-333333333333','conditional-test@example.invalid',true);
INSERT INTO public.wallets(user_id,balance_usdt,balance_irr)
VALUES ('33333333-3333-4333-8333-333333333333',10000,1000000000);
INSERT INTO public.asset_balances(user_id,asset,balance)
VALUES ('33333333-3333-4333-8333-333333333333','BTC',5);
INSERT INTO public.demo_trading_fees(quote_asset,maker_fee_rate,taker_fee_rate)
VALUES ('USDT',0.001,0.001);
INSERT INTO public.crypto_assets(coingecko_id) VALUES ('bitcoin');
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,quote_asset,is_enabled)
VALUES ('BTCUSDT','bitcoin','USDT',true);
INSERT INTO public.market_prices(symbol,price,source,updated_at)
VALUES ('BTCUSDT',110,'local-fixture',now());

SELECT set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',false);
SELECT set_config('request.jwt.claims','{"sub":"33333333-3333-4333-8333-333333333333","role":"authenticated"}',false);

CREATE TEMP TABLE tp_placed AS
SELECT public.place_conditional_exit_order('BTCUSDT','take_profit',2,100) AS result;

DO $$
DECLARE
  v_order_id uuid;
  v_cond public.conditional_orders%ROWTYPE;
  v_parent public.orders%ROWTYPE;
  v_res public.order_reservations%ROWTYPE;
  v_result jsonb;
  v_balance numeric;
  v_wallet numeric;
BEGIN
  v_order_id := (SELECT (result->>'order_id')::uuid FROM tp_placed);
  v_result := public.process_conditional_orders();
  IF COALESCE((v_result->>'processed')::integer,0)<>1 THEN
    RAISE EXCEPTION 'Expected TP/SL worker to execute take-profit order, got %',v_result;
  END IF;

  SELECT * INTO v_cond FROM public.conditional_orders WHERE order_id=v_order_id;
  SELECT * INTO v_parent FROM public.orders WHERE id=v_order_id;
  SELECT * INTO v_res FROM public.order_reservations WHERE order_id=v_order_id;
  SELECT balance INTO v_balance FROM public.asset_balances
  WHERE user_id=v_parent.user_id AND asset='BTC';
  SELECT balance_usdt INTO v_wallet FROM public.wallets WHERE user_id=v_parent.user_id;

  IF v_cond.status<>'filled' OR v_parent.status<>'filled'
     OR v_parent.filled_amount<>2 OR v_res.status<>'consumed'
     OR v_res.consumed_amount<>2 OR v_res.released_amount<>0
     OR v_balance<>3 OR v_wallet<>10219.78 THEN
    RAISE EXCEPTION 'TP/SL execution/accounting mismatch: conditional %, parent %, reservation %, BTC %, wallet %',
      row_to_json(v_cond),row_to_json(v_parent),row_to_json(v_res),v_balance,v_wallet;
  END IF;
END;
$$;

CREATE TEMP TABLE sl_placed AS
SELECT public.place_conditional_exit_order('BTCUSDT','stop_loss',1,80) AS result;
SELECT public.cancel_conditional_exit_order((result->>'order_id')::uuid) FROM sl_placed;

DO $$
DECLARE
  v_order_id uuid;
  v_cond public.conditional_orders%ROWTYPE;
  v_parent public.orders%ROWTYPE;
  v_res public.order_reservations%ROWTYPE;
BEGIN
  v_order_id := (SELECT (result->>'order_id')::uuid FROM sl_placed);
  SELECT * INTO v_cond FROM public.conditional_orders WHERE order_id=v_order_id;
  SELECT * INTO v_parent FROM public.orders WHERE id=v_order_id;
  SELECT * INTO v_res FROM public.order_reservations WHERE order_id=v_order_id;

  IF v_cond.status<>'cancelled' OR v_parent.status<>'cancelled'
     OR v_res.status<>'released' OR v_res.released_amount<>1
     OR v_res.consumed_amount<>0 THEN
    RAISE EXCEPTION 'TP/SL cancellation accounting mismatch: conditional %, parent %, reservation %',
      row_to_json(v_cond),row_to_json(v_parent),row_to_json(v_res);
  END IF;
  RAISE NOTICE 'PASS: source-faithful TP execution, reservation consumption, and pending Stop-Loss cancellation';
END;
$$;
