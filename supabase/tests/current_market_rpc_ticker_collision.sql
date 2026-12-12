-- Disposable integration test against the exact current main-branch Market RPC.
-- This is intentionally a red-flag regression: it proves the legacy symbol-only
-- API cannot distinguish two canonical assets that share ticker AERO.
-- Never run against Production. No canonical asset or Production row is changed.
BEGIN;

ALTER TABLE public.wallets ALTER COLUMN balance_usdt SET DEFAULT 200;

INSERT INTO public.profiles(id,is_active)
VALUES ('11111111-1111-4111-8111-111111111111',true);

INSERT INTO public.demo_trading_pairs(pair_symbol,quote_asset,is_enabled)
VALUES ('AEROUSDT','USDT',true);

INSERT INTO public.market_prices(symbol,price,updated_at)
VALUES ('AEROUSDT',1,now());

SELECT set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);

DO $test$
DECLARE
  v_first jsonb;
  v_second jsonb;
  v_balance numeric;
  v_rows integer;
BEGIN
  -- Two distinct canonical assets in the source inventory:
  -- "aero" and "aerodrome-finance" both have ticker AERO.
  -- The current RPC accepts only p_symbol, so both calls are indistinguishable.
  v_first := public.execute_demo_trade('AEROUSDT','buy',1,1);
  v_second := public.execute_demo_trade('AEROUSDT','buy',2,1);

  SELECT count(*),sum(balance)
    INTO v_rows,v_balance
  FROM public.asset_balances
  WHERE user_id='11111111-1111-4111-8111-111111111111'
    AND asset='AERO';

  IF v_first->>'success' <> 'true' OR v_second->>'success' <> 'true' THEN
    RAISE EXCEPTION 'Expected both legacy Market calls to execute: %, %',v_first,v_second;
  END IF;
  IF v_rows <> 1 OR v_balance <> 3 THEN
    RAISE EXCEPTION 'Expected ticker-keyed balance collision (one AERO row totaling 3), got rows %, balance %',v_rows,v_balance;
  END IF;
  IF (SELECT count(*) FROM public.trades
      WHERE user_id='11111111-1111-4111-8111-111111111111'
        AND symbol='AEROUSDT') <> 2 THEN
    RAISE EXCEPTION 'Expected both canonical identities to collapse into legacy AEROUSDT trades';
  END IF;

  RAISE NOTICE 'CONFIRMED: current source Market RPC merges distinct same-ticker canonical assets into one AERO balance and trade symbol; pair_id/coingecko_id is required before activation.';
END
$test$;

ROLLBACK;
