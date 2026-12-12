#!/usr/bin/env bash
set -euo pipefail
: "${PGPASSWORD:?PGPASSWORD must be set}"
DB_HOST="${PGHOST:-localhost}"
DB_PORT="${PGPORT:-5432}"
DB_USER="${PGUSER:-postgres}"
DB_NAME="${PGDATABASE:-digiarz_canonical_pair_schema_test}"
export PGPASSWORD
claim() {
  psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 <<'SQL'
BEGIN;
WITH candidate AS (
  SELECT id FROM public.canonical_order_outbox
   WHERE event_key='canonical-market-order:two-session-race'
     AND status='pending' AND available_at <= now()
   ORDER BY available_at,created_at,id
   FOR UPDATE SKIP LOCKED
   LIMIT 1
)
UPDATE public.canonical_order_outbox q
   SET status='leased',attempts=q.attempts+1,
       lease_token=gen_random_uuid(),lease_until=now()+interval '30 seconds',
       updated_at=now()
  FROM candidate c
 WHERE q.id=c.id
RETURNING q.id;
SELECT pg_sleep(1);
COMMIT;
SQL
}
claim > /tmp/digiarz-outbox-claim-a.out 2>/tmp/digiarz-outbox-claim-a.err &
A=$!
claim > /tmp/digiarz-outbox-claim-b.out 2>/tmp/digiarz-outbox-claim-b.err &
B=$!
SA=0; SB=0
wait "$A" || SA=$?
wait "$B" || SB=$?
if [ "$SA" -ne 0 ] || [ "$SB" -ne 0 ]; then
  cat /tmp/digiarz-outbox-claim-a.err /tmp/digiarz-outbox-claim-b.err
  echo "Concurrent outbox claim failed (A=$SA B=$SB)"
  exit 1
fi
RESULT=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 \
  -c "SELECT count(*) || ':' || coalesce(sum(attempts),0) FROM public.canonical_order_outbox WHERE event_key='canonical-market-order:two-session-race' AND status='leased' AND lease_until > now();")
if [ "$RESULT" != "1:1" ]; then
  echo "Expected exactly one lease and one attempt, got $RESULT"
  cat /tmp/digiarz-outbox-claim-a.out /tmp/digiarz-outbox-claim-b.out
  exit 1
fi
echo "PASS: two concurrent sessions produced exactly one durable lease"
