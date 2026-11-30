\set ON_ERROR_STOP on
DO $$
DECLARE v_body text; v_cmd text; v_schedule text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.exchange_asset_sync_requests WHERE request_id=9001 AND processed_at IS NOT NULL AND error_message LIKE 'Retired:%') THEN
    RAISE EXCEPTION 'Queued legacy Tabdeal request was not retired';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.exchange_asset_sync_requests WHERE request_id=9002 AND processed_at IS NOT NULL AND error_message LIKE 'Retired:%') THEN
    RAISE EXCEPTION 'Queued legacy Kifpool request was not retired';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.exchange_asset_sync_requests WHERE request_id=9003 AND processed_at IS NULL) THEN
    RAISE EXCEPTION 'Unrelated provider request was modified';
  END IF;
  IF EXISTS (SELECT 1 FROM public.exchange_asset_observations WHERE exchange='kifpool' AND (quote_symbol IS NOT NULL OR is_active IS DISTINCT FROM false)) THEN
    RAISE EXCEPTION 'Kifpool catalog rows were not quarantined';
  END IF;
  IF EXISTS (SELECT 1 FROM public.exchange_asset_observations WHERE exchange='tabdeal' AND source_url='https://api-web.tabdeal.org/r/plots/currencies/dynamic-info/' AND is_active IS DISTINCT FROM false) THEN
    RAISE EXCEPTION 'Legacy Tabdeal dynamic-info rows were not deactivated';
  END IF;
  SELECT pg_get_functiondef('public.request_iran_exchange_asset_sync()'::regprocedure) INTO v_body;
  IF v_body ILIKE '%kifpool%' OR v_body ILIKE '%tabdeal%' OR v_body ILIKE '%dynamic-info%' THEN
    RAISE EXCEPTION 'Legacy request function still queues a retired provider';
  END IF;
  IF NOT (v_body ILIKE '%nobitex%' AND v_body ILIKE '%wallex%' AND v_body ILIKE '%ompfinex%' AND v_body ILIKE '%exir%' AND v_body ILIKE '%abantether%') THEN
    RAISE EXCEPTION 'An unrelated legacy request provider was lost';
  END IF;
  IF (SELECT schedule FROM cron.job WHERE jobid=13) <> '*/10 * * * *'
     OR (SELECT schedule FROM cron.job WHERE jobid=14) <> '1,31 * * * *'
     OR (SELECT schedule FROM cron.job WHERE jobid=17) <> '5,15,25,35,45,55 * * * *' THEN
    RAISE EXCEPTION 'Existing cron cadence changed';
  END IF;
  SELECT command INTO v_cmd FROM cron.job WHERE jobname='digiarz-iran-exchange-three-provider';
  IF v_cmd IS NULL OR v_cmd NOT ILIKE '%x-digiarz-cron-secret%' OR v_cmd NOT ILIKE '%sync-iran-exchange-assets%' OR v_cmd NOT ILIKE '%vault.decrypted_secrets%' THEN
    RAISE EXCEPTION 'New scheduler command is missing endpoint or Vault auth';
  END IF;
  IF (SELECT count(*) FROM cron.job WHERE jobname='digiarz-iran-exchange-three-provider') <> 1 THEN
    RAISE EXCEPTION 'Expected exactly one dedicated scheduler job';
  END IF;
END;
$$;
