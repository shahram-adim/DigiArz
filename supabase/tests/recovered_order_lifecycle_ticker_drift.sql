-- Source-faithful synthetic ticker-drift regression.
-- Runs only in a disposable PostgreSQL 17 database. No Production connection.
-- Demonstrates that the recovered order lifecycle uses ticker-derived base assets,
-- even if the pair's canonical catalog identity is reassigned after placement.

CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
$$ SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid $$;

\\i supabase/tests/fixtures/recovered_order_lifecycle_schema_2026-12-01.sql
\\i supabase/tests/fixtures/recovered_order_lifecycle_functions_2026-12-01.sql
\\i supabase/tests/fixtures/recovered_order_lifecycle_helpers_2026-12-01.sql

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
VALUES ('11111111-1111-4111-8111-111111111111','lifecycle-test@example.invalid',true);
INSERT INTO public.wallets(user_id,balance_usdt,balance_irr)
VALUES ('11111111-1111-4111-8111-111111111111',10000,1000000000);
INSERT INTO public.demo_trading_fees(quote_asset,maker_fee_rate,taker_fee_rate)
VALUES ('USDT',0.001,0.001);
INSERT INTO public.crypto_assets(coingecko_id)
VALUES ('bitcoin'),('wrapped-bitcoin');
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,quote_asset,is_enabled)
VALUES ('BTCUSDT','bitcoin','USDT',true);
INSERT INTO public.market_prices(symbol,price,source,updated_at)
VALUES ('BTCUSDT',90,'local-fixture',now());

SELECT set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',false);
SELECT set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',false);

CREATE TEMP TABLE lifecycle_result AS
SELECT public.place_limit_order('BTCUSDT','buy',4,100) AS result;

DO $$
DECLARE
  v_order_id uuid;
  v_order public.orders%ROWTYPE;
  v_res public.order_reservations%ROWTYPE;
  v_result jsonb;
  v_btc numeric;
BEGIN
  v_order_id := (SELECT (result->>'order_id')::uuid FROM lifecycle_result);
  SELECT * INTO v_order FROM public.orders WHERE id=v_order_id;
  SELECT * INTO v_res FROM public.order_reservations WHERE order_id=v_order_id;

  IF v_order.symbol<>'BTCUSDT' OR v_order.status<>'pending'
     OR v_res.asset<>'USDT' OR v_res.reserved_amount<>400.4 THEN
    RAISE EXCEPTION 'Limit placement/reservation setup mismatch: order %, reservation %',row_to_json(v_order),row_to_json(v_res);
  END IF;

  -- Simulate catalog identity reassignment while retaining the same ticker.
  UPDATE public.demo_trading_pairs
  SET base_coingecko_id='wrapped-bitcoin',updated_at=now()
  WHERE pair_symbol='BTCUSDT';

  v_result := public.process_limit_orders();
  IF COALESCE((v_result->>'processed')::integer,0)<>1
     OR COALESCE((v_result->>'partially_filled')::integer,0)<>1 THEN
    RAISE EXCEPTION 'Expected one partial fill after canonical identity drift, got %',v_result;
  END IF;

  SELECT * INTO v_order FROM public.orders WHERE id=v_order_id;
  SELECT * INTO v_res FROM public.order_reservations WHERE order_id=v_order_id;
  SELECT balance INTO v_btc FROM public.asset_balances
  WHERE user_id=v_order.user_id AND asset='BTC';

  IF v_order.status<>'partially_filled' OR v_order.filled_amount<>1
     OR v_order.remaining_amount<>3 OR v_res.asset<>'USDT'
     OR v_res.consumed_amount<>90.09 OR v_btc<>1 THEN
    RAISE EXCEPTION 'Ticker-derived execution mismatch: order %, reservation %, BTC balance %',
      row_to_json(v_order),row_to_json(v_res),v_btc;
  END IF;

  -- Cancellation must preserve the already consumed amount and release the rest.
  PERFORM public.cancel_limit_order(v_order_id);
  SELECT * INTO v_order FROM public.orders WHERE id=v_order_id;
  SELECT * INTO v_res FROM public.order_reservations WHERE order_id=v_order_id;

  IF v_order.status<>'cancelled' OR v_order.filled_amount<>1
     OR v_order.remaining_amount<>3 OR v_res.status<>'released'
     OR v_res.consumed_amount<>90.09 OR v_res.released_amount<>310.31
     OR v_res.consumed_amount+v_res.released_amount<>v_res.reserved_amount THEN
    RAISE EXCEPTION 'Cancellation accounting mismatch: order %, reservation %',
      row_to_json(v_order),row_to_json(v_res);
  END IF;

  RAISE NOTICE 'PASS: source-faithful Limit placement -> canonical pair reassignment -> ticker-based partial fill -> reservation accounting -> cancellation';
END;
$$;
