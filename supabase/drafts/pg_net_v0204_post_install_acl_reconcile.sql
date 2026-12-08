-- SELF-MANAGED POSTGRESQL EXPERIMENT ONLY — NOT FOR SUPABASE.
-- Supabase KB states pg_net objects are owned by supabase_admin and per-project
-- object-grant changes are unsupported. This script must not be run on Supabase.
-- Disposable PostgreSQL rehearsal only; not a Production migration or hook.

BEGIN;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_net') THEN
    RAISE EXCEPTION 'pg_net is not installed in the current database';
  END IF;
  IF current_user <> 'postgres' THEN
    RAISE EXCEPTION 'run the reconciliation as postgres; current_user=%', current_user;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'supabase_admin')
     AND EXISTS (
       SELECT 1 FROM pg_namespace n
       WHERE n.nspname = 'net' AND n.nspowner = 'supabase_admin'::regrole
     ) THEN
    RAISE EXCEPTION 'refusing to alter Supabase-managed pg_net ACLs: objects are platform-owned and per-project grant changes are unsupported';
  END IF;
END
$$;

REVOKE ALL ON ALL FUNCTIONS IN SCHEMA net
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL TABLES IN SCHEMA net
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA net
  FROM PUBLIC, anon, authenticated, service_role;

-- pg_net background worker is configured as postgres; scheduled callers
-- also execute as postgres. Preserve that execution path explicitly.
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA net TO postgres;
GRANT ALL ON ALL TABLES IN SCHEMA net TO postgres;
GRANT ALL ON ALL SEQUENCES IN SCHEMA net TO postgres;

DO $$
DECLARE
  role_name text;
BEGIN
  FOREACH role_name IN ARRAY ARRAY['anon','authenticated','service_role'] LOOP
    IF has_schema_privilege(role_name, 'net', 'USAGE') IS NOT TRUE THEN
      RAISE EXCEPTION 'platform-managed net schema USAGE unexpectedly absent for %', role_name;
    END IF;
    IF EXISTS (
      SELECT 1
      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'net'
        AND has_function_privilege(role_name, p.oid, 'EXECUTE')
    ) THEN
      RAISE EXCEPTION 'API role % retains EXECUTE on a net routine', role_name;
    END IF;
    IF EXISTS (
      SELECT 1
      FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'net' AND c.relkind IN ('r','p','v','m','f')
        AND (has_table_privilege(role_name, c.oid, 'SELECT')
          OR has_table_privilege(role_name, c.oid, 'INSERT')
          OR has_table_privilege(role_name, c.oid, 'UPDATE')
          OR has_table_privilege(role_name, c.oid, 'DELETE'))
    ) THEN
      RAISE EXCEPTION 'API role % retains direct table privileges in net', role_name;
    END IF;
    IF EXISTS (
      SELECT 1
      FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'net' AND c.relkind = 'S'
        AND (has_sequence_privilege(role_name, c.oid, 'USAGE')
          OR has_sequence_privilege(role_name, c.oid, 'SELECT')
          OR has_sequence_privilege(role_name, c.oid, 'UPDATE'))
    ) THEN
      RAISE EXCEPTION 'API role % retains direct sequence privileges in net', role_name;
    END IF;
  END LOOP;
  IF NOT has_function_privilege('postgres', 'net.http_get(text,jsonb,jsonb,integer)', 'EXECUTE')
     OR NOT has_table_privilege('postgres', 'net.http_request_queue', 'SELECT')
     OR NOT has_table_privilege('postgres', 'net._http_response', 'SELECT')
     OR NOT has_sequence_privilege('postgres', 'net.http_request_queue_id_seq', 'USAGE') THEN
    RAISE EXCEPTION 'postgres worker/Cron privileges are incomplete after reconciliation';
  END IF;
END
$$;

COMMIT;
