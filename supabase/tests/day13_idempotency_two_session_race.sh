#!/usr/bin/env bash
set -euo pipefail
: "${DB_NAME:=digiarz_day13_idempotency_race_test}"
: "${PGHOST:=localhost}"
: "${PGUSER:=postgres}"
: "${PGPASSWORD:=postgres}"
export PGPASSWORD
psql -h "$PGHOST" -U "$PGUSER" -d postgres -v ON_ERROR_STOP=1 -c "CREATE DATABASE $DB_NAME;"
psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -v ON_ERROR_STOP=1 -f supabase/tests/day13_idempotency_two_session_race_setup.sql

race() {
  local key="$1" payload_a="$2" payload_b="$3" expected="$4"
  local owner="11111111-1111-4111-8111-111111111111"
  local query_a query_b
  query_a="WITH claimed AS (INSERT INTO day13_idempotency_race.requests(user_id,idempotency_key,canonical_request) VALUES ('$owner','$key','$payload_a'::jsonb) ON CONFLICT DO NOTHING RETURNING order_id) SELECT 'created|'||order_id FROM claimed UNION ALL SELECT CASE WHEN canonical_request='$payload_a'::jsonb THEN 'replay|' ELSE 'conflict|' END||order_id FROM day13_idempotency_race.requests WHERE user_id='$owner' AND idempotency_key='$key' AND NOT EXISTS (SELECT 1 FROM claimed);"
  query_b="WITH claimed AS (INSERT INTO day13_idempotency_race.requests(user_id,idempotency_key,canonical_request) VALUES ('$owner','$key','$payload_b'::jsonb) ON CONFLICT DO NOTHING RETURNING order_id) SELECT 'created|'||order_id FROM claimed UNION ALL SELECT CASE WHEN canonical_request='$payload_b'::jsonb THEN 'replay|' ELSE 'conflict|' END||order_id FROM day13_idempotency_race.requests WHERE user_id='$owner' AND idempotency_key='$key' AND NOT EXISTS (SELECT 1 FROM claimed);"
  psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -At -v ON_ERROR_STOP=1 -c "$query_a" > /tmp/digiarz-idem-a.out &
  local pid_a=$!
  psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -At -v ON_ERROR_STOP=1 -c "$query_b" > /tmp/digiarz-idem-b.out &
  local pid_b=$!
  wait "$pid_a"
  wait "$pid_b"
  local a b id_a id_b
  a="$(cat /tmp/digiarz-idem-a.out)"
  b="$(cat /tmp/digiarz-idem-b.out)"
  id_a="${a#*|}"
  id_b="${b#*|}"
  test -n "$id_a" && test "$id_a" = "$id_b"
  case "$expected" in
    identical)
      [[ "$a" == created\|* && "$b" == replay\|* || "$b" == created\|* && "$a" == replay\|* ]]
      ;;
    conflicting)
      [[ "$a" == created\|* && "$b" == conflict\|* || "$b" == created\|* && "$a" == conflict\|* ]]
      ;;
  esac
  local count
  count="$(psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -At -c "SELECT count(*) FROM day13_idempotency_race.requests WHERE user_id='$owner' AND idempotency_key='$key';")"
  test "$count" = "1"
  echo "PASS $expected race: $a / $b"
}
race "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa" '{"pair":"BTC-USDT","qty":"1.00","side":"buy"}' '{"pair":"BTC-USDT","qty":"1.00","side":"buy"}' identical
race "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb" '{"pair":"BTC-USDT","qty":"1.00","side":"buy"}' '{"pair":"ETH-USDT","qty":"1.00","side":"buy"}' conflicting
