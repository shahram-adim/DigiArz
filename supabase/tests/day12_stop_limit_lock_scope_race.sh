#!/usr/bin/env bash
set -euo pipefail
: "${DB_NAME:?DB_NAME is required}"
export PGPASSWORD="${PGPASSWORD:-postgres}"
for lock_child in 0 1; do
  psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "UPDATE public.day12_child_orders SET status='open' WHERE id=1;" >/dev/null
  if [ "$lock_child" = "1" ]; then
    lock_clause=",ch"
    expected="blocked"
  else
    lock_clause=""
    expected="updated"
  fi
  PGAPPNAME="day12_lock_scope_blocker_$lock_child" psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
    -c "BEGIN; SELECT c.id FROM public.day12_conditional_orders c JOIN public.day12_parent_orders p ON p.id=c.parent_id JOIN public.day12_child_orders ch ON ch.id=c.child_id FOR UPDATE OF c,p${lock_clause} SKIP LOCKED; SELECT pg_sleep(7); COMMIT;" \
    >"/tmp/day12-lock-blocker-$lock_child.log" 2>&1 &
  blocker_pid=$!
  ready=0
  for attempt in $(seq 1 40); do
    active=$(psql -h localhost -U postgres -d "$DB_NAME" -At -c "SELECT count(*) FROM pg_stat_activity WHERE application_name='day12_lock_scope_blocker_$lock_child' AND state='active' AND query LIKE '%pg_sleep(7)%';")
    if [ "$active" = "1" ]; then ready=1; break; fi
    sleep 0.2
  done
  if [ "$ready" != "1" ]; then
    cat "/tmp/day12-lock-blocker-$lock_child.log"
    kill "$blocker_pid" 2>/dev/null || true
    echo "Blocker did not acquire the expected row locks."
    exit 1
  fi
  if [ "$lock_child" = "1" ]; then
    if PGOPTIONS='-c lock_timeout=1200ms' psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
      -c "UPDATE public.day12_child_orders SET status='cancelled' WHERE id=1;" >"/tmp/day12-lock-updater-$lock_child.log" 2>&1; then
      wait "$blocker_pid"
      echo "Expected child update to block when child is included in FOR UPDATE OF."
      exit 1
    fi
    if ! grep -Eiq 'lock timeout|canceling statement due to lock timeout' "/tmp/day12-lock-updater-$lock_child.log"; then
      cat "/tmp/day12-lock-updater-$lock_child.log"
      wait "$blocker_pid"
      echo "Child updater failed for an unexpected reason."
      exit 1
    fi
    echo "PASS: including child row blocks concurrent child update."
  else
    PGOPTIONS='-c lock_timeout=1200ms' psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
      -c "UPDATE public.day12_child_orders SET status='cancelled' WHERE id=1;" >/dev/null
    echo "PASS: excluding child row permits concurrent child update."
  fi
  wait "$blocker_pid"
  status=$(psql -h localhost -U postgres -d "$DB_NAME" -At -c "SELECT status FROM public.day12_child_orders WHERE id=1;")
  if [ "$lock_child" = "0" ]; then
    [ "$status" = "cancelled" ] || { echo "Expected child update to commit without child lock; got: $status"; exit 1; }
  else
    [ "$status" = "open" ] || { echo "Expected blocked child update to leave row open; got: $status"; exit 1; }
  fi
done
