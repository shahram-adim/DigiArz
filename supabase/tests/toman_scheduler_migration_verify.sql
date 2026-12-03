DO $verify$
DECLARE v_token text; v_hash bytea;
BEGIN
  SELECT decrypted_secret INTO v_token FROM vault.decrypted_secrets WHERE name='digiarz_toman_refresh_token';
  IF v_token IS NULL OR length(v_token)<64 THEN RAISE EXCEPTION 'Vault scheduler token missing or too short'; END IF;
  IF NOT public.is_toman_refresh_scheduler_token_valid(v_token) THEN RAISE EXCEPTION 'Valid scheduler token rejected'; END IF;
  IF public.is_toman_refresh_scheduler_token_valid(v_token||'x') THEN RAISE EXCEPTION 'Invalid scheduler token accepted'; END IF;
  IF public.is_toman_refresh_scheduler_token_valid(NULL) THEN RAISE EXCEPTION 'NULL scheduler token accepted'; END IF;
  IF (SELECT count(*) FROM vault.secrets WHERE name='digiarz_toman_refresh_token') <> 1 THEN RAISE EXCEPTION 'Expected exactly one Vault token'; END IF;
  IF (SELECT count(*) FROM cron.job WHERE jobname='digiarz-toman-provider-refresh' AND schedule='*/5 * * * *' AND active) <> 1 THEN
    RAISE EXCEPTION 'Dedicated Toman Cron job was not scheduled';
  END IF;
  IF (SELECT count(*) FROM cron.job WHERE jobid IN (8,12) AND command IN ('SELECT 8','SELECT 12') AND active) <> 2 THEN
    RAISE EXCEPTION 'Existing order-engine Cron jobs changed';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE oid='public.is_toman_refresh_scheduler_token_valid(text)'::regprocedure) THEN
    RAISE EXCEPTION 'Scheduler validation RPC missing';
  END IF;
END
$verify$;
