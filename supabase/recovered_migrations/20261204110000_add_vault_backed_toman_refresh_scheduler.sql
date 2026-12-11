-- RECOVERED SOURCE SNAPSHOT 20261204110000 (add_vault_backed_toman_refresh_scheduler), captured 2026-12-04 from the approved Toman rollout branch.
-- DO NOT REPLAY: this is an evidence archive, not a Production migration replay instruction.
-- The Production ledger records version/name, not SQL bytes; exact deployed statement parity is unverified.
-- Dedicated five-minute Toman provider refresh scheduler.
-- Stores a random bearer token only in Supabase Vault; the database keeps only
-- its SHA-256 digest. Existing order-engine Cron jobs are not modified.

CREATE TABLE private.toman_refresh_scheduler_credentials (
  singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton),
  token_sha256 bytea NOT NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.clock_timestamp()
);
ALTER TABLE private.toman_refresh_scheduler_credentials ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE private.toman_refresh_scheduler_credentials FROM PUBLIC, anon, authenticated, service_role;

DO $credential$
DECLARE
  v_token text;
BEGIN
  IF EXISTS (SELECT 1 FROM vault.secrets WHERE name='digiarz_toman_refresh_token') THEN
    RAISE EXCEPTION 'Toman scheduler token already exists; refusing to rotate it implicitly';
  END IF;
  v_token := pg_catalog.encode(extensions.gen_random_bytes(32),'hex');
  PERFORM vault.create_secret(
    v_token,
    'digiarz_toman_refresh_token',
    'Private bearer token for the dedicated Toman market refresh Cron job'
  );
  INSERT INTO private.toman_refresh_scheduler_credentials(singleton,token_sha256)
  VALUES (true,extensions.digest(v_token,'sha256'));
END
$credential$;

CREATE OR REPLACE FUNCTION public.is_toman_refresh_scheduler_token_valid(p_token text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT coalesce(
    p_token IS NOT NULL
    AND pg_catalog.length(p_token) >= 64
    AND EXISTS (
      SELECT 1
      FROM private.toman_refresh_scheduler_credentials c
      WHERE c.singleton IS TRUE
        AND c.token_sha256 = extensions.digest(p_token,'sha256')
    ),
    false
  );
$function$;
ALTER FUNCTION public.is_toman_refresh_scheduler_token_valid(text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_toman_refresh_scheduler_token_valid(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.is_toman_refresh_scheduler_token_valid(text) TO service_role;
COMMENT ON FUNCTION public.is_toman_refresh_scheduler_token_valid(text)
IS 'Validates the dedicated Vault-backed Toman refresh scheduler bearer token; service_role only.';

DO $schedule$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM vault.secrets WHERE name='digiarz_toman_project_url')
     OR NOT EXISTS (SELECT 1 FROM vault.secrets WHERE name='digiarz_toman_anon_key')
     OR NOT EXISTS (SELECT 1 FROM vault.secrets WHERE name='digiarz_toman_refresh_token') THEN
    RAISE EXCEPTION 'Required Toman scheduler Vault secrets are missing';
  END IF;
  PERFORM cron.schedule(
    'digiarz-toman-provider-refresh',
    '*/5 * * * *',
    $cron$
      SELECT net.http_post(
        url := (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name='digiarz_toman_project_url')
               || '/functions/v1/refresh-toman-market-prices',
        headers := jsonb_build_object(
          'Content-Type','application/json',
          'apikey',(SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name='digiarz_toman_anon_key'),
          'Authorization','Bearer ' || (SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name='digiarz_toman_anon_key'),
          'x-digiarz-scheduler-token',(SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name='digiarz_toman_refresh_token')
        ),
        body := '{}'::jsonb,
        timeout_milliseconds := 120000
      );
    $cron$
  );
END
$schedule$;
