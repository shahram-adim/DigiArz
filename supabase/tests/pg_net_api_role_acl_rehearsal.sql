-- Disposable PostgreSQL 17 fixture only. Never run against Supabase Production.
-- Exercises the proposed object-level pg_net ACL target inside a transaction and rolls back.
-- This fixture has inert pg_net stubs and does NOT model the real background worker.

BEGIN;

-- Keep schema USAGE untouched: Supabase's issue_pg_net_access event trigger manages it.
-- Remove API/PUBLIC access to queue/response internals and restore the postgres worker path.
REVOKE ALL PRIVILEGES ON TABLE net.http_request_queue, net._http_response
  FROM PUBLIC, anon, authenticated, service_role;
GRANT ALL PRIVILEGES ON TABLE net.http_request_queue, net._http_response TO postgres;

REVOKE ALL PRIVILEGES ON SEQUENCE net.http_request_queue_id_seq
  FROM PUBLIC, anon, authenticated, service_role;
GRANT ALL PRIVILEGES ON SEQUENCE net.http_request_queue_id_seq TO postgres;

-- Apply to every current routine in net, including enqueue/collect/helper/worker controls.
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA net
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA net TO postgres;

DO $verify$
DECLARE
  v_role text;
  v_table text;
  v_priv text;
  v_signature text;
BEGIN
  IF current_database() = 'postgres' THEN
    RAISE EXCEPTION 'Refusing to run pg_net ACL rehearsal in default postgres database';
  END IF;

  -- API roles retain schema discovery access only; no direct object access.
  FOREACH v_role IN ARRAY ARRAY['anon','authenticated','service_role'] LOOP
    IF NOT has_schema_privilege(v_role,'net','USAGE') THEN
      RAISE EXCEPTION 'Expected platform-managed net schema USAGE to remain for %',v_role;
    END IF;
    FOREACH v_table IN ARRAY ARRAY['net.http_request_queue','net._http_response'] LOOP
      FOREACH v_priv IN ARRAY ARRAY['SELECT','INSERT','UPDATE','DELETE','TRUNCATE','REFERENCES','TRIGGER'] LOOP
        IF has_table_privilege(v_role,v_table,v_priv) THEN
          RAISE EXCEPTION 'API role % still has % on %',v_role,v_priv,v_table;
        END IF;
      END LOOP;
    END LOOP;
    FOREACH v_priv IN ARRAY ARRAY['USAGE','SELECT','UPDATE'] LOOP
      IF has_sequence_privilege(v_role,'net.http_request_queue_id_seq',v_priv) THEN
        RAISE EXCEPTION 'API role % still has % on pg_net sequence',v_role,v_priv;
      END IF;
    END LOOP;
    FOREACH v_signature IN ARRAY ARRAY[
      'net.http_get(text,jsonb,jsonb,integer)',
      'net.http_post(text,jsonb,jsonb,jsonb,integer)',
      'net.http_delete(text,jsonb,jsonb,integer,jsonb)',
      'net.http_collect_response(bigint,boolean)'
    ] LOOP
      IF has_function_privilege(v_role,v_signature,'EXECUTE') THEN
        RAISE EXCEPTION 'API role % still has EXECUTE on %',v_role,v_signature;
      END IF;
    END LOOP;
  END LOOP;

  -- postgres must retain the privileges needed by the configured worker and Cron callers.
  IF NOT has_table_privilege('postgres','net.http_request_queue','SELECT')
     OR NOT has_table_privilege('postgres','net.http_request_queue','INSERT')
     OR NOT has_table_privilege('postgres','net.http_request_queue','DELETE')
     OR NOT has_table_privilege('postgres','net._http_response','INSERT')
     OR NOT has_table_privilege('postgres','net._http_response','DELETE') THEN
    RAISE EXCEPTION 'postgres lost required queue/response table privileges';
  END IF;
  IF NOT has_sequence_privilege('postgres','net.http_request_queue_id_seq','USAGE')
     OR NOT has_sequence_privilege('postgres','net.http_request_queue_id_seq','UPDATE') THEN
    RAISE EXCEPTION 'postgres lost required pg_net sequence privileges';
  END IF;
  IF NOT has_function_privilege('postgres','net.http_get(text,jsonb,jsonb,integer)','EXECUTE')
     OR NOT has_function_privilege('postgres','net.http_post(text,jsonb,jsonb,jsonb,integer)','EXECUTE')
     OR NOT has_function_privilege('postgres','net.http_delete(text,jsonb,jsonb,integer,jsonb)','EXECUTE')
     OR NOT has_function_privilege('postgres','net.http_collect_response(bigint,boolean)','EXECUTE') THEN
    RAISE EXCEPTION 'postgres lost pg_net application function EXECUTE';
  END IF;
END
$verify$;

ROLLBACK;
