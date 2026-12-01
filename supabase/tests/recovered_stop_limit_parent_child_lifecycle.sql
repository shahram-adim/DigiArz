-- Source-faithful Stop-Limit parent/child lifecycle regression.
-- Runs only in disposable PostgreSQL 17; never connects to Production.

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
VALUES ('44444444-4444-4444-8444-444444444444','stop-limit-lifecycle@example.invalid',true);
INSERT INTO public.wallets(user_id,balance_usdt,balance_irr)
VALUES ('44444444-4444-4444-8444-444444444444',10000,1000000000);
INSERT INTO public.asset_balances(user_id,asset,balance)
VALUES ('44444444-4444-4444-8444-444444444444','BTC',5);
INSERT INTO public.demo_trading_fees(quote_asset,maker_fee_rate,taker_fee_rate)
VALUES ('USDT',0.001,0.001);
INSERT INTO public.crypto_assets(coingecko_id) VALUES ('bitcoin');
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,quote_asset,is_enabled)
VALUES ('BTCUSDT','bitcoin','USDT',true);
INSERT INTO public.market_prices(symbol,price,source,updated_at)
VALUES ('BTCUSDT',97,'local-fixture',now());

SELECT set_config('request.jwt.claim.sub','44444444-4444-4444-8444-444444444444',false);
SELECT set_config('request.jwt.claims','{"sub":"44444444-4444-4444-8444-444444444444","role":"authenticated"}',false);

DO $$
DECLARE
  v_placed jsonb;
  v_result jsonb;
  v_parent_id uuid;
  v_child_id uuid;
  v_cond public.conditional_orders%ROWTYPE;
  v_parent public.orders%ROWTYPE;
  v_child public.orders%ROWTYPE;
  v_parent_res public.order_reservations%ROWTYPE;
  v_child_res public.order_reservations%ROWTYPE;
BEGIN
  v_placed := public.place_stop_limit_order('BTCUSDT','sell',2,100,95);
  v_parent_id := (v_placed->>'order_id')::uuid;

  v_result := public.process_stop_limit_orders();
  IF COALESCE((v_result->>'triggered')::integer,0)<>1 THEN
    RAISE EXCEPTION 'Expected Stop-Limit trigger at market 97 <= stop 100, got %',v_result;
  END IF;

  SELECT * INTO v_cond FROM public.conditional_orders WHERE order_id=v_parent_id;
  v_child_id := v_cond.execution_order_id;
  IF v_child_id IS NULL OR v_cond.status<>'triggered' THEN
    RAISE EXCEPTION 'Stop-Limit child order was not created: %',row_to_json(v_cond);
  END IF;

  v_result := public.process_limit_orders();
  IF COALESCE((v_result->>'processed')::integer,0)<>1
     OR COALESCE((v_result->>'partially_filled')::integer,0)<>1 THEN
    RAISE EXCEPTION 'Expected child Limit partial fill, got %',v_result;
  END IF;

  PERFORM public.process_stop_limit_orders();
  SELECT * INTO v_parent FROM public.orders WHERE id=v_parent_id;
  SELECT * INTO v_child FROM public.orders WHERE id=v_child_id;
  IF v_parent.status<>'triggered' OR v_parent.filled_amount<>0.5
     OR v_parent.remaining_amount<>1.5 OR v_child.status<>'partially_filled' THEN
    RAISE EXCEPTION 'Parent/child sync mismatch before cancellation: parent %, child %',
      row_to_json(v_parent),row_to_json(v_child);
  END IF;

  PERFORM public.cancel_stop_limit_order(v_parent_id);
  SELECT * INTO v_cond FROM public.conditional_orders WHERE order_id=v_parent_id;
  SELECT * INTO v_parent FROM public.orders WHERE id=v_parent_id;
  SELECT * INTO v_child FROM public.orders WHERE id=v_child_id;
  SELECT * INTO v_parent_res FROM public.order_reservations WHERE order_id=v_parent_id;
  SELECT * INTO v_child_res FROM public.order_reservations WHERE order_id=v_child_id;

  IF v_cond.status<>'cancelled' OR v_parent.status<>'cancelled'
     OR v_child.status<>'cancelled' OR v_parent.filled_amount<>0.5
     OR v_parent.remaining_amount<>1.5
     OR v_parent_res.status<>'released' OR v_parent_res.released_amount<>2
     OR v_child_res.status<>'released' OR v_child_res.consumed_amount<>0.5
     OR v_child_res.released_amount<>1.5
     OR v_child_res.consumed_amount+v_child_res.released_amount<>v_child_res.reserved_amount THEN
    RAISE EXCEPTION 'Stop-Limit cancellation/accounting mismatch: cond %, parent %, child %, parent reservation %, child reservation %',
      row_to_json(v_cond),row_to_json(v_parent),row_to_json(v_child),
      row_to_json(v_parent_res),row_to_json(v_child_res);
  END IF;

  RAISE NOTICE 'PASS: Stop-Limit parent -> trigger -> child Limit -> partial fill -> parent sync -> cancellation with exact reservation accounting';
END;
$$;
