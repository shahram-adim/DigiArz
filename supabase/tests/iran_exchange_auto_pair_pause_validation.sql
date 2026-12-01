\set ON_ERROR_STOP on
DO $test$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM cron.job
    WHERE jobname='digiarz-auto-activate-verified-exchange-pairs'
      AND schedule='9-59/10 * * * *'
      AND command='SELECT private.auto_activate_verified_exchange_pairs();'
      AND active IS FALSE
  ) THEN
    RAISE EXCEPTION 'Exact automatic pair activation job was not paused';
  END IF;

  IF (SELECT count(*) FROM cron.job WHERE jobid IN (13,14,15,16,17) AND active IS TRUE) <> 5 THEN
    RAISE EXCEPTION 'Unrelated exchange, price, or process jobs were modified';
  END IF;

  IF (SELECT count(*) FROM public.demo_trading_pairs) <> 2
     OR (SELECT count(*) FROM public.demo_trading_pairs WHERE is_enabled IS TRUE) <> 2
     OR NOT EXISTS (SELECT 1 FROM public.demo_trading_pairs WHERE pair_symbol='BTCUSDT' AND base_coingecko_id='bitcoin')
     OR NOT EXISTS (SELECT 1 FROM public.demo_trading_pairs WHERE pair_symbol='ETHUSDT' AND base_coingecko_id='ethereum') THEN
    RAISE EXCEPTION 'Existing demo pairs were changed while pausing automatic admission';
  END IF;
END;
$test$;

SELECT 'automatic pair activation paused; existing demo pairs and all unrelated jobs preserved: PASS' AS result;
