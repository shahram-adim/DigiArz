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
  local a_sql b_sql
  a_sql="INSERT INTO day13_idempotency_race.requests(user_id,idempotency_key,canonical_request) VALUES ('$owner','$key','$payload_a'::jsonb) ON CONFLICT DO NOTHING RETURNING order_id;"
  b_sql="INSERT INTO day13_idempotency_race.requests(user_id,idempotency_key,canonical_request) VALUES ('$owner','$key','$payload_b'::jsonb) ON CONFLICT DO NOTHING RETURNING order_id;"
  psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -At -v ON_ERROR_STOP=1 -c "$a_sql" > /tmp/digiarz-idem-a.out 2>/tmp/digiarz-idem-a.err &
  local pid_a=$!
  psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -At -v ON_ERROR_STOP=1 -c "$b_sql" > /tmp/digiarz-idem-b.out 2>/tmp/digiarz-idem-b.err &
  local pid_b=$!
  local status_a=0 status_b=0
  wait "$pid_a" || status_a=$?
  wait "$pid_b" || status_b=$?
  if [[ "$status_a" -ne 0 || "$status_b" -ne 0 ]]; then
    echo "Concurrent psql sessions failed (A=$status_a, B=$status_b)."
    cat /tmp/digiarz-idem-a.err /tmp/digiarz-idem-b.err
    return 1
  fi
  local inserted_a inserted_b a b id_a id_b
  inserted_a="$(cat /tmp/digiarz-idem-a.out)"
  inserted_b="$(cat /tmp/digiarz-idem-b.out)"
  if [[ -n "$inserted_a" ]]; then
    a="created|$inserted_a"
  else
    a="$(psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -At -v ON_ERROR_STOP=1 -c "SELECT CASE WHEN canonical_request='$payload_a'::jsonb THEN 'replay|' ELSE 'conflict|' END||order_id FROM day13_idempotency_race.requests WHERE user_id='$owner' AND idempotency_key='$key';")"
  fi
  if [[ -n "$inserted_b" ]]; then
    b="created|$inserted_b"
  else
    b="$(psql -h "$PGHOST" -U "$PGUSER" -d "$DB_NAME" -At -v ON_ERROR_STOP=1 -c "SELECT CASE WHEN canonical_request='$payload_b'::jsonb THEN 'replay|' ELSE 'conflict|' END||order_id FROM day13_idempotency_race.requests WHERE user_id='$owner' AND idempotency_key='$key';")"
  fi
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
