#!/usr/bin/env bash
set -euo pipefail
: "${DB_NAME:?DB_NAME must name a disposable PostgreSQL database}"
PGHOST="${PGHOST:-localhost}"; PGPORT="${PGPORT:-5432}"; PGUSER="${PGUSER:-postgres}"
export PGHOST PGPORT PGUSER

psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$DB_NAME" -v ON_ERROR_STOP=1 <<'SQL'
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN; END IF;
END $roles$;
SQL
psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -f supabase/migrations/20261203121500_add_atomic_toman_refresh_lease.sql

a="$(mktemp)"; b="$(mktemp)"; trap 'rm -f "$a" "$b"' EXIT
token_a="11111111-1111-4111-8111-111111111111"
token_b="22222222-2222-4222-8222-222222222222"
PGAPPNAME=lease_racer_a psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$DB_NAME" -Atqc \
  "SELECT CASE WHEN public.try_acquire_toman_market_refresh_lease('$token_a',300) THEN 'true' ELSE 'false' END" >"$a" 2>&1 &
pid_a=$!
PGAPPNAME=lease_racer_b psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$DB_NAME" -Atqc \
  "SELECT CASE WHEN public.try_acquire_toman_market_refresh_lease('$token_b',300) THEN 'true' ELSE 'false' END" >"$b" 2>&1 &
pid_b=$!
wait "$pid_a"; wait "$pid_b"
result_a="$(tr -d '[:space:]' < "$a")"; result_b="$(tr -d '[:space:]' < "$b")"
if [[ "$result_a$result_b" != "truefalse" && "$result_a$result_b" != "falsetrue" ]]; then
  cat "$a" "$b"; echo "Concurrent lease race must produce exactly one owner."; exit 1
fi
if [[ "$result_a" == "true" ]]; then owner="$token_a"; stale="$token_b"; else owner="$token_b"; stale="$token_a"; fi

psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$DB_NAME" -v ON_ERROR_STOP=1 <<SQL
DO \$test\$
BEGIN
  IF public.try_acquire_toman_market_refresh_lease('$stale',300) THEN
    RAISE EXCEPTION 'second acquisition succeeded while lease active';
  END IF;
  IF public.release_toman_market_refresh_lease('$stale') THEN
    RAISE EXCEPTION 'wrong token released active lease';
  END IF;
  IF NOT public.release_toman_market_refresh_lease('$owner') THEN
    RAISE EXCEPTION 'owner could not release lease';
  END IF;
  IF NOT public.try_acquire_toman_market_refresh_lease('$stale',300) THEN
    RAISE EXCEPTION 'lease could not be reacquired after release';
  END IF;
  UPDATE public.toman_market_refresh_lease
    SET lease_until = pg_catalog.clock_timestamp() - interval '1 second'
    WHERE singleton = true;
  IF NOT public.try_acquire_toman_market_refresh_lease('$owner',300) THEN
    RAISE EXCEPTION 'expired lease could not be reclaimed';
  END IF;
  IF public.release_toman_market_refresh_lease('$stale') THEN
    RAISE EXCEPTION 'stale owner released a newer lease';
  END IF;
  IF NOT public.release_toman_market_refresh_lease('$owner') THEN
    RAISE EXCEPTION 'new owner could not release reclaimed lease';
  END IF;
  IF pg_catalog.has_table_privilege('anon','public.toman_market_refresh_lease','SELECT')
     OR pg_catalog.has_table_privilege('authenticated','public.toman_market_refresh_lease','SELECT')
     OR pg_catalog.has_table_privilege('service_role','public.toman_market_refresh_lease','SELECT') THEN
    RAISE EXCEPTION 'direct lease table access unexpectedly granted';
  END IF;
  IF pg_catalog.has_function_privilege('anon','public.try_acquire_toman_market_refresh_lease(uuid,integer)','EXECUTE')
     OR pg_catalog.has_function_privilege('authenticated','public.try_acquire_toman_market_refresh_lease(uuid,integer)','EXECUTE')
     OR NOT pg_catalog.has_function_privilege('service_role','public.try_acquire_toman_market_refresh_lease(uuid,integer)','EXECUTE') THEN
    RAISE EXCEPTION 'lease RPC ACL mismatch';
  END IF;
END
\$test\$;
SQL
echo "Toman distributed lease two-session race, ownership, expiry, stale-token release and ACL: PASS"
