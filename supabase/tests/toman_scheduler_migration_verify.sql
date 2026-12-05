DO $verify$
DECLARE
  v_token text;
  v_rpc oid := 'public.is_toman_refresh_scheduler_token_valid(text)'::regprocedure;
  v_table oid := 'private.toman_refresh_scheduler_credentials'::regclass;
  v_function record;
  v_table_rls boolean;
  v_token_hash bytea;
  v_cron_command text;
BEGIN
  SELECT decrypted_secret INTO v_token
  FROM vault.decrypted_secrets
  WHERE name='digiarz_toman_refresh_token';
  IF v_token IS NULL OR length(v_token)<64 THEN
    RAISE EXCEPTION 'Vault scheduler token missing or too short';
  END IF;
  IF NOT public.is_toman_refresh_scheduler_token_valid(v_token) THEN
    RAISE EXCEPTION 'Valid scheduler token rejected';
  END IF;
  IF public.is_toman_refresh_scheduler_token_valid(v_token||'x') THEN
    RAISE EXCEPTION 'Invalid scheduler token accepted';
  END IF;
  IF public.is_toman_refresh_scheduler_token_valid(NULL) THEN
    RAISE EXCEPTION 'NULL scheduler token accepted';
  END IF;
  IF (SELECT count(*) FROM vault.secrets WHERE name='digiarz_toman_refresh_token') <> 1 THEN
    RAISE EXCEPTION 'Expected exactly one Vault token';
  END IF;

  SELECT token_sha256 INTO v_token_hash
  FROM private.toman_refresh_scheduler_credentials
  WHERE singleton IS TRUE;
  IF v_token_hash IS NULL OR octet_length(v_token_hash) <> 32
     OR v_token_hash <> extensions.digest(v_token,'sha256') THEN
    RAISE EXCEPTION 'Database must store only the matching SHA-256 token digest';
  END IF;

  SELECT p.prosecdef,p.proconfig,p.proacl,p.proowner
  INTO v_function
  FROM pg_catalog.pg_proc p WHERE p.oid=v_rpc;
  IF v_function.prosecdef IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Scheduler validator must remain SECURITY DEFINER';
  END IF;
  IF NOT coalesce(v_function.proconfig @> ARRAY['search_path=""'],false) THEN
    RAISE EXCEPTION 'Scheduler validator must pin an empty search_path';
  END IF;
  IF has_function_privilege('anon',v_rpc,'EXECUTE')
     OR has_function_privilege('authenticated',v_rpc,'EXECUTE')
     OR NOT has_function_privilege('service_role',v_rpc,'EXECUTE') THEN
    RAISE EXCEPTION 'Scheduler validator EXECUTE ACL is too broad or service_role is missing';
  END IF;
  IF EXISTS (
    SELECT 1 FROM aclexplode(coalesce(v_function.proacl,acldefault('f',v_function.proowner))) a
    WHERE a.grantee=0 AND a.privilege_type='EXECUTE'
  ) THEN
    RAISE EXCEPTION 'PUBLIC must not execute scheduler validator';
  END IF;

  SELECT c.relrowsecurity INTO v_table_rls
  FROM pg_catalog.pg_class c WHERE c.oid=v_table;
  IF v_table_rls IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Scheduler credentials table must have RLS enabled';
  END IF;
  IF has_table_privilege('anon',v_table,'SELECT')
     OR has_table_privilege('anon',v_table,'INSERT')
     OR has_table_privilege('authenticated',v_table,'SELECT')
     OR has_table_privilege('authenticated',v_table,'INSERT')
     OR has_table_privilege('service_role',v_table,'SELECT')
     OR has_table_privilege('service_role',v_table,'INSERT') THEN
    RAISE EXCEPTION 'Scheduler credentials table must not grant direct table access';
  END IF;

  IF (SELECT count(*) FROM cron.job
      WHERE jobname='digiarz-toman-provider-refresh'
        AND schedule='*/5 * * * *' AND active) <> 1 THEN
    RAISE EXCEPTION 'Dedicated Toman Cron job was not scheduled exactly once';
  END IF;
  SELECT command INTO v_cron_command FROM cron.job
  WHERE jobname='digiarz-toman-provider-refresh' AND active;
  IF v_cron_command IS NULL OR position(v_token in v_cron_command)>0
     OR position('vault.decrypted_secrets' in v_cron_command)=0 THEN
    RAISE EXCEPTION 'Cron must read its bearer token from Vault and must not embed plaintext token';
  END IF;
  IF (SELECT count(*) FROM cron.job
      WHERE jobid IN (8,12) AND command IN ('SELECT 8','SELECT 12') AND active) <> 2 THEN
    RAISE EXCEPTION 'Existing order-engine Cron jobs changed';
  END IF;
END
$verify$;
