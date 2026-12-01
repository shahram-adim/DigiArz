-- DRAFT ONLY — requires explicit owner approval before Production use.
-- Preserve existing virtual pairs; stop automatic creation/activation of new ones.
-- This changes only the scheduler flag for the exact known job. It does not
-- disable order processing, price refresh, exchange discovery, or any pair.
BEGIN;

DO $pause_auto_pair_activation$
DECLARE
  v_job_id bigint;
BEGIN
  SELECT jobid INTO STRICT v_job_id
  FROM cron.job
  WHERE jobname = 'digiarz-auto-activate-verified-exchange-pairs'
    AND schedule = '9-59/10 * * * *'
    AND command = 'SELECT private.auto_activate_verified_exchange_pairs();'
    AND active IS TRUE;

  UPDATE cron.job
  SET active = false
  WHERE jobid = v_job_id
    AND active IS TRUE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Expected automatic demo-pair activation job was not paused';
  END IF;
END;
$pause_auto_pair_activation$;

COMMIT;

-- Read-only verification (run separately):
-- SELECT jobid,jobname,schedule,active,command
-- FROM cron.job
-- WHERE jobname='digiarz-auto-activate-verified-exchange-pairs';
-- SELECT count(*) AS existing_pairs,
--        count(*) FILTER (WHERE is_enabled) AS enabled_pairs
-- FROM public.demo_trading_pairs;

-- Manual rollback requires explicit owner approval:
-- UPDATE cron.job
-- SET active = true
-- WHERE jobname = 'digiarz-auto-activate-verified-exchange-pairs'
--   AND schedule = '9-59/10 * * * *'
--   AND command = 'SELECT private.auto_activate_verified_exchange_pairs();'
--   AND active IS FALSE;
-- Do not modify, delete, or disable any existing demo_trading_pairs row.
