-- DRAFT ONLY — do not apply to Production without explicit owner approval.
BEGIN;
-- Routes only Bit24, Kifpool and Tabdeal through the dedicated scheduled Edge Function.
-- Existing request/process cadence is preserved: jobs 13 and 14 are NOT rescheduled.
--
-- Required secrets (set manually; never commit values):
--   Supabase Edge Function secret: DIGIARZ_EXCHANGE_SYNC_CRON_SECRET
--   Supabase Vault secret:          digiarz_exchange_sync_cron_secret
--   Optional Bit24 Edge Function secret: BIT24_API_KEY
-- The same high-entropy cron secret must be configured in Edge Function secrets
-- and Vault. If Vault secret is absent, the cron command below sends no request.
-- If BIT24_API_KEY is absent, only Bit24 is skipped; Kifpool and Tabdeal continue.
--
-- This draft assumes supabase/config.toml sets verify_jwt=false ONLY for
-- sync-iran-exchange-assets; the function itself enforces either the custom
-- scheduler secret (restricted to these three providers) or super-admin RPC.
--
-- Stage A: stop the legacy SQL request function from queueing Tabdeal/Kifpool.
-- The other five existing request sources retain their current behavior.
CREATE OR REPLACE FUNCTION public.request_iran_exchange_asset_sync()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  n integer := 0;
  rid bigint;
BEGIN
  SELECT net.http_get(
    'https://apiv2.nobitex.ir/v2/options',
    '{}'::jsonb,
    '{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,
    15000
  ) INTO rid;
  INSERT INTO public.exchange_asset_sync_requests(request_id,exchange)
  VALUES(rid,'nobitex') ON CONFLICT DO NOTHING;
  n := n + 1;

  SELECT net.http_get(
    'https://api.wallex.ir/v1/markets',
    '{}'::jsonb,
    '{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,
    15000
  ) INTO rid;
  INSERT INTO public.exchange_asset_sync_requests(request_id,exchange)
  VALUES(rid,'wallex') ON CONFLICT DO NOTHING;
  n := n + 1;

  SELECT net.http_get(
    'https://api.ompfinex.com/v2/market',
    '{}'::jsonb,
    '{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,
    15000
  ) INTO rid;
  INSERT INTO public.exchange_asset_sync_requests(request_id,exchange)
  VALUES(rid,'ompfinex') ON CONFLICT DO NOTHING;
  n := n + 1;

  SELECT net.http_get(
    'https://api.exir.io/v2/ticker/all',
    '{}'::jsonb,
    '{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,
    15000
  ) INTO rid;
  INSERT INTO public.exchange_asset_sync_requests(request_id,exchange)
  VALUES(rid,'exir') ON CONFLICT DO NOTHING;
  n := n + 1;

  SELECT net.http_get(
    'https://api.abantether.ir/api/v2/manager/coins',
    '{}'::jsonb,
    '{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,
    15000
  ) INTO rid;
  INSERT INTO public.exchange_asset_sync_requests(request_id,exchange)
  VALUES(rid,'abantether') ON CONFLICT DO NOTHING;
  n := n + 1;

  RETURN n;
END;
$function$;

-- Stage B: pause the two legacy Bit24 SQL jobs. The dedicated Edge Function is
-- now the sole scheduled Bit24 reader; leaving jobs 15/16 active would create
-- duplicate observations and reintroduce active=true rows from the old parser.
DO $retire_bit24_jobs$
DECLARE
  v_request_job_id bigint;
  v_process_job_id bigint;
BEGIN
  SELECT jobid INTO STRICT v_request_job_id
  FROM cron.job
  WHERE jobname = 'digiarz-bit24-request'
    AND schedule = '*/30 * * * *'
    AND command = 'select public.request_bit24_exchange_sync();'
    AND active IS TRUE;

  SELECT jobid INTO STRICT v_process_job_id
  FROM cron.job
  WHERE jobname = 'digiarz-bit24-process'
    AND schedule = '16,46 * * * *'
    AND command = 'select public.process_bit24_exchange_sync();'
    AND active IS TRUE;

  UPDATE cron.job SET active = false WHERE jobid IN (v_request_job_id, v_process_job_id);
END;
$retire_bit24_jobs$;

-- Retire already queued legacy Bit24 responses. Keep response bodies and
-- historical rows for audit; do not let the legacy parser refresh them.
UPDATE public.bit24_exchange_sync_requests
SET processed_at = COALESCE(processed_at, now()),
    error_message = COALESCE(error_message, 'Retired: provider moved to dedicated scheduled Edge Function')
WHERE processed_at IS NULL;

UPDATE public.exchange_asset_observations
SET is_active = false
WHERE exchange = 'bit24'
  AND source_url = 'https://pro.bit24.cash/api/v3/markets'
  AND is_active IS DISTINCT FROM false;

-- Retire already queued legacy Tabdeal/Kifpool responses before
-- normalizing their historical observations. Response bodies remain untouched.
UPDATE public.exchange_asset_sync_requests
SET processed_at = COALESCE(processed_at, now()),
    error_message = COALESCE(error_message, 'Retired: provider moved to dedicated scheduled Edge Function')
WHERE exchange IN ('tabdeal','kifpool')
  AND processed_at IS NULL;

-- Legacy Kifpool headerCoins is a coin catalog, not a Spot market feed.
-- Keep its evidence but ensure it cannot imply an IRT market or active trading.
UPDATE public.exchange_asset_observations
SET quote_symbol = NULL,
    is_active = false
WHERE exchange = 'kifpool'
  AND (quote_symbol IS NOT NULL OR is_active IS DISTINCT FROM false);

-- Legacy Tabdeal dynamic-info rows are retained for audit, but excluded from
-- active discovery. The exchangeInfo adapter writes the current canonical rows.
UPDATE public.exchange_asset_observations
SET is_active = false
WHERE exchange = 'tabdeal'
  AND source_url = 'https://api-web.tabdeal.org/r/plots/currencies/dynamic-info/'
  AND is_active IS DISTINCT FROM false;

-- Stage C: schedule the restricted Edge Function every 10 minutes.
-- This is a NEW job. Jobs 13/14/17 and all trading/price jobs remain untouched;
-- only legacy Bit24 ingestion jobs 15/16 are paused after exact identity checks.
DO $schedule$
DECLARE
  v_secret_exists boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM vault.decrypted_secrets
    WHERE name = 'digiarz_exchange_sync_cron_secret'
      AND length(decrypted_secret) >= 32
  ) INTO v_secret_exists;

  IF NOT v_secret_exists THEN
    RAISE NOTICE 'Scheduler secret missing: job may be created, but it will skip invocation until Vault secret is configured';
  END IF;

  IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'digiarz-iran-exchange-three-provider') THEN
    RAISE EXCEPTION 'Cron job already exists; inspect it and do not create a duplicate';
  END IF;

  PERFORM cron.schedule(
    'digiarz-iran-exchange-three-provider',
    '*/10 * * * *',
    $command$
      SELECT net.http_post(
        'https://gfoaubfilhttnwjykaox.supabase.co/functions/v1/sync-iran-exchange-assets',
        '{}'::jsonb,
        '{}'::jsonb,
        jsonb_build_object(
          'Content-Type', 'application/json',
          'x-digiarz-cron-secret',
          (SELECT decrypted_secret
           FROM vault.decrypted_secrets
           WHERE name = 'digiarz_exchange_sync_cron_secret'
             AND length(decrypted_secret) >= 32
           LIMIT 1)
        ),
        15000
      )
      WHERE EXISTS (
        SELECT 1 FROM vault.decrypted_secrets
        WHERE name = 'digiarz_exchange_sync_cron_secret'
          AND length(decrypted_secret) >= 32
      );
    $command$
  );
END;
$schedule$;

-- Post-apply read-only verification (run separately):
-- SELECT jobid, jobname, schedule, active, command
-- FROM cron.job
-- WHERE jobname = 'digiarz-iran-exchange-three-provider'
--    OR jobid IN (13,14,17)
-- ORDER BY jobid;
--
-- Rollback is intentionally manual and requires owner approval:
-- 1) unschedule only the new job by jobname after verifying its jobid;
-- 2) restore the prior request_iran_exchange_asset_sync() definition;
-- 3) reactivate jobs 15/16 only after confirming the legacy Bit24 parser is
--    intentionally restored and the Edge scheduler is stopped;
-- 4) do not reactivate legacy Bit24/Kifpool/Tabdeal observations automatically.

COMMIT;
