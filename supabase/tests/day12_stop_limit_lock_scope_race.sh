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


# A locked child must not prevent a worker from claiming an independent sibling.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "UPDATE public.day12_child_orders SET status='open' WHERE id IN (1,2,3);" >/dev/null
PGAPPNAME="day12_sibling_blocker" psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -c "BEGIN; SELECT id FROM public.day12_child_orders WHERE id=1 FOR UPDATE; SELECT pg_sleep(5); COMMIT;" \
  > /tmp/day12-sibling-blocker.log 2>&1 &
sibling_pid=$!
ready=0
for attempt in $(seq 1 40); do
  active=$(psql -h localhost -U postgres -d "$DB_NAME" -At -c "SELECT count(*) FROM pg_stat_activity WHERE application_name='day12_sibling_blocker' AND state='active' AND query LIKE '%pg_sleep(5)%';")
  if [ "$active" = "1" ]; then ready=1; break; fi
  sleep 0.2
done
if [ "$ready" != "1" ]; then
  cat /tmp/day12-sibling-blocker.log
  kill "$sibling_pid" 2>/dev/null || true
  echo "Sibling blocker did not acquire its lock."
  exit 1
fi
picked=$(psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "BEGIN; SELECT ch.id FROM public.day12_conditional_orders c JOIN public.day12_parent_orders p ON p.id=c.parent_id JOIN public.day12_child_orders ch ON ch.id=c.child_id WHERE ch.status='open' ORDER BY ch.id FOR UPDATE OF c,p,ch SKIP LOCKED LIMIT 1; COMMIT;")
[ "$picked" = "2" ] || { wait "$sibling_pid"; echo "Expected worker to skip locked child 1 and claim sibling 2; got: $picked"; exit 1; }
echo "PASS: SKIP LOCKED worker progresses to independent sibling 2 while child 1 is locked."
wait "$sibling_pid"
# Once the earlier lock is released, the previously skipped child remains eligible.
picked_after_release=$(psql -h localhost -U postgres -d "$DB_NAME" -qAt -v ON_ERROR_STOP=1 -c "BEGIN; SELECT ch.id FROM public.day12_conditional_orders c JOIN public.day12_parent_orders p ON p.id=c.parent_id JOIN public.day12_child_orders ch ON ch.id=c.child_id WHERE ch.status='open' ORDER BY ch.id FOR UPDATE OF c,p,ch SKIP LOCKED LIMIT 1; COMMIT;")
[ "$picked_after_release" = "1" ] || { echo "Expected previously skipped child 1 to remain eligible; got: $picked_after_release"; exit 1; }
echo "PASS: previously skipped child 1 remains eligible after lock release (no permanent skip)."
