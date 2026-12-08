#!/usr/bin/env bash
set -euo pipefail

PG_CONTAINER="${PG_CONTAINER:-pgnet-v0204}"
psql_pg() {
  docker exec -i "$PG_CONTAINER" psql -X -v ON_ERROR_STOP=1 -U postgres -d postgres "$@"
}
expect_denied() {
  local role="$1"
  local sql="$2"
  if psql_pg -q -c "SET ROLE $role" -c "$sql" >/tmp/pgnet-denied.out 2>&1; then
    echo "ERROR: $role unexpectedly succeeded: $sql" >&2
    cat /tmp/pgnet-denied.out >&2
    exit 1
  fi
  echo "PASS: $role denied: $sql"
}

# A local-only HTTP endpoint lets the actual pg_net background worker process
# a request without contacting any external service.
docker exec -d "$PG_CONTAINER" sh -lc "python3 -c \"from http.server import BaseHTTPRequestHandler,HTTPServer; H=type('H',(BaseHTTPRequestHandler,),{'do_GET':lambda s:(s.send_response(200),s.end_headers(),s.wfile.write(b'pg_net-v0204-ok')),'log_message':lambda *a:None}); HTTPServer(('127.0.0.1',8080),H).serve_forever()\""
for _ in $(seq 1 30); do
  if docker exec "$PG_CONTAINER" curl -fsS http://127.0.0.1:8080/health >/dev/null; then break; fi
  sleep 1
done
docker exec "$PG_CONTAINER" curl -fsS http://127.0.0.1:8080/health >/dev/null

# Start from the upstream 0.20.0 install SQL, then exercise the real 0.20.4
# extension upgrade path. The shared library and background worker are built
# from the exact upstream v0.20.4 tag.
psql_pg <<'SQL'
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE ROLE service_role NOLOGIN;
CREATE EXTENSION pg_net VERSION '0.20.0';
SELECT net.wait_until_running();

GRANT USAGE ON SCHEMA net TO anon, authenticated, service_role;
REVOKE ALL ON ALL TABLES IN SCHEMA net FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA net FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA net FROM PUBLIC, anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA net TO postgres;
GRANT ALL ON ALL SEQUENCES IN SCHEMA net TO postgres;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA net TO postgres;

DO $$
DECLARE role_name text;
BEGIN
  FOREACH role_name IN ARRAY ARRAY['anon','authenticated','service_role'] LOOP
    IF has_function_privilege(role_name, 'net.http_get(text,jsonb,jsonb,integer)', 'EXECUTE')
       OR has_function_privilege(role_name, 'net.wake()', 'EXECUTE')
       OR has_table_privilege(role_name, 'net.http_request_queue', 'SELECT')
       OR has_table_privilege(role_name, 'net._http_response', 'SELECT')
       OR has_sequence_privilege(role_name, 'net.http_request_queue_id_seq', 'USAGE') THEN
      RAISE EXCEPTION 'API role % retains direct pg_net privileges', role_name;
    END IF;
  END LOOP;
END $$;

ALTER EXTENSION pg_net UPDATE TO '0.20.4';

DO $$
BEGIN
  IF has_function_privilege('service_role', 'net.http_get(text,jsonb,jsonb,integer)', 'EXECUTE')
     OR has_table_privilege('service_role', 'net.http_request_queue', 'SELECT')
     OR has_table_privilege('service_role', 'net._http_response', 'SELECT')
     OR has_sequence_privilege('service_role', 'net.http_request_queue_id_seq', 'USAGE') THEN
    RAISE EXCEPTION 'pg_net extension update restored a direct service_role grant';
  END IF;
  IF NOT has_function_privilege('postgres', 'net.http_get(text,jsonb,jsonb,integer)', 'EXECUTE')
     OR NOT has_table_privilege('postgres', 'net.http_request_queue', 'SELECT')
     OR NOT has_table_privilege('postgres', 'net._http_response', 'SELECT')
     OR NOT has_sequence_privilege('postgres', 'net.http_request_queue_id_seq', 'USAGE') THEN
    RAISE EXCEPTION 'postgres worker role lacks required pg_net privileges';
  END IF;
END $$;

CREATE FUNCTION public.pg_net_acl_test_enqueue(url text)
RETURNS bigint
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT net.http_get(url, '{}'::jsonb, '{}'::jsonb, 5000)
$$;
ALTER FUNCTION public.pg_net_acl_test_enqueue(text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.pg_net_acl_test_enqueue(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.pg_net_acl_test_enqueue(text) TO service_role;

CREATE FUNCTION public.pg_net_acl_test_response(request_id bigint)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_result net.http_response_result;
BEGIN
  v_result := net._http_collect_response(request_id, false);
  IF v_result.status::text <> 'SUCCESS' THEN
    RAISE EXCEPTION 'pg_net request did not succeed: %', v_result.message;
  END IF;
  RETURN (v_result.response).body;
END
$$;
ALTER FUNCTION public.pg_net_acl_test_response(bigint) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.pg_net_acl_test_response(bigint) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.pg_net_acl_test_response(bigint) TO service_role;
SQL

expect_denied service_role "SELECT net.http_get('http://127.0.0.1:8080/forbidden')"
expect_denied service_role "SELECT * FROM net.http_request_queue"
expect_denied service_role "SELECT * FROM net._http_response"

request_id="$(psql_pg -qAt -c "SET ROLE service_role" -c "SELECT public.pg_net_acl_test_enqueue('http://127.0.0.1:8080/health')")"
if [[ ! "$request_id" =~ ^[0-9]+$ ]]; then
  echo "ERROR: invalid request id from SECURITY DEFINER enqueue wrapper: $request_id" >&2
  exit 1
fi
response="$(psql_pg -qAt -c "SET ROLE service_role" -c "SET statement_timeout='20s'" -c "SELECT public.pg_net_acl_test_response($request_id)")"
if [[ "$response" != "pg_net-v0204-ok" ]]; then
  echo "ERROR: unexpected HTTP response body: $response" >&2
  exit 1
fi
echo "PASS: real pg_net v0.20.4 worker processed local HTTP request as postgres"
psql_pg -qAt -c "SELECT CASE WHEN EXISTS (SELECT 1 FROM pg_stat_activity WHERE application_name='pg_net 0.20.4' AND usename='postgres') THEN 'PASS: worker connection identity is postgres' ELSE 'ERROR: worker identity not observed' END" | grep -q '^PASS:'

# A fresh DROP/CREATE installation restores upstream PUBLIC grants. This
# proves one-time ACL revocation is not durable across extension reinstall.
psql_pg <<'SQL'
DROP FUNCTION public.pg_net_acl_test_enqueue(text);
DROP FUNCTION public.pg_net_acl_test_response(bigint);
DROP EXTENSION pg_net CASCADE;
CREATE EXTENSION pg_net VERSION '0.20.4';
DO $reinstall$
BEGIN
  IF NOT has_function_privilege('service_role', 'net.http_get(text,jsonb,jsonb,integer)', 'EXECUTE')
     OR NOT has_table_privilege('service_role', 'net.http_request_queue', 'SELECT')
     OR NOT has_table_privilege('service_role', 'net._http_response', 'SELECT')
     OR NOT has_sequence_privilege('service_role', 'net.http_request_queue_id_seq', 'USAGE') THEN
    RAISE EXCEPTION 'expected upstream PUBLIC grants were not restored on fresh reinstall';
  END IF;
END $reinstall$;
SQL

echo "PASS: fresh reinstall reproduced upstream PUBLIC grants before reconciliation"
docker cp supabase/drafts/pg_net_v0204_post_install_acl_reconcile.sql "$PG_CONTAINER:/tmp/pg_net_v0204_post_install_acl_reconcile.sql"
psql_pg -f /tmp/pg_net_v0204_post_install_acl_reconcile.sql

psql_pg -qAt -c "SELECT CASE WHEN has_function_privilege('service_role','net.http_get(text,jsonb,jsonb,integer)','EXECUTE') OR has_table_privilege('service_role','net.http_request_queue','SELECT') OR has_table_privilege('service_role','net._http_response','SELECT') OR has_sequence_privilege('service_role','net.http_request_queue_id_seq','USAGE') THEN 'ERROR: API access remains' ELSE 'PASS: service_role direct pg_net access denied after reinstall reconciliation' END" | grep -q '^PASS:'
psql_pg -qAt -c "SELECT CASE WHEN has_function_privilege('postgres','net.http_get(text,jsonb,jsonb,integer)','EXECUTE') AND has_table_privilege('postgres','net.http_request_queue','SELECT') AND has_table_privilege('postgres','net._http_response','SELECT') AND has_sequence_privilege('postgres','net.http_request_queue_id_seq','USAGE') THEN 'PASS: postgres worker privileges preserved after reconciliation' ELSE 'ERROR: postgres worker privileges missing' END" | grep -q '^PASS:'
psql_pg -f /tmp/pg_net_v0204_post_install_acl_reconcile.sql >/dev/null
echo "PASS: post-install ACL reconciliation is idempotent"

# Recreate the narrowly scoped response wrapper after DROP EXTENSION CASCADE;
# the prior wrapper was intentionally removed with the extension fixture.
psql_pg <<'SQL'
CREATE FUNCTION public.pg_net_acl_test_response(request_id bigint)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $response$
DECLARE
  v_result net.http_response_result;
BEGIN
  v_result := net._http_collect_response(request_id, false);
  IF v_result.status::text <> 'SUCCESS' THEN
    RAISE EXCEPTION 'pg_net request did not succeed: %', v_result.message;
  END IF;
  RETURN (v_result.response).body;
END
$response$;
ALTER FUNCTION public.pg_net_acl_test_response(bigint) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.pg_net_acl_test_response(bigint) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.pg_net_acl_test_response(bigint) TO service_role;
SQL

# IMPORTANT: enqueue in its own committed psql transaction. A request inserted
# inside a DO block is invisible to the background worker until that block
# commits, so polling in the same DO block would deadlock logically.
post_reinstall_request_id="$(psql_pg -qAt -c "SELECT net.http_get('http://127.0.0.1:8080/health', '{}'::jsonb, '{}'::jsonb, 5000)")"
if [[ ! "$post_reinstall_request_id" =~ ^[0-9]+$ ]]; then
  echo "ERROR: invalid post-reinstall request id: $post_reinstall_request_id" >&2
  exit 1
fi

post_reinstall_response=""
for _ in $(seq 1 100); do
  if post_reinstall_response="$(psql_pg -qAt -c "SELECT public.pg_net_acl_test_response($post_reinstall_request_id)" 2>/dev/null)"; then
    if [[ "$post_reinstall_response" == "pg_net-v0204-ok" ]]; then
      break
    fi
  fi
  sleep 0.1
done
if [[ "$post_reinstall_response" != "pg_net-v0204-ok" ]]; then
  echo "ERROR: real pg_net worker did not process request after reinstall and ACL reconciliation" >&2
  exit 1
fi
echo "PASS: real pg_net v0.20.4 worker processed local HTTP request after reinstall and ACL reconciliation"
