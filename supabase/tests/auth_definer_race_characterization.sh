#!/usr/bin/env bash
set -euo pipefail
: "${DB_NAME:?DB_NAME is required}"
export PGPASSWORD="${PGPASSWORD:-postgres}"
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -f supabase/tests/auth_definer_race_characterization_setup.sql

# 1) Reproduce the live deactivation race: intake reads active without locking profile.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "TRUNCATE race_orders RESTART IDENTITY; UPDATE race_profiles SET is_active=true WHERE user_id=1;" >/dev/null
PGAPPNAME=deactivate_race_intake psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; SELECT is_active FROM race_profiles WHERE user_id=1; SELECT pg_sleep(4); INSERT INTO race_orders(user_id,status) VALUES(1,'pending'); COMMIT;" >/tmp/deactivate-intake.log &
p1=$!
sleep 0.6
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; UPDATE race_profiles SET is_active=false WHERE user_id=1; UPDATE race_orders SET status='cancelled' WHERE user_id=1 AND status='pending'; COMMIT;" >/dev/null
wait "$p1"
leaked=$(psql -h localhost -U postgres -d "$DB_NAME" -At -c "SELECT count(*) FROM race_orders o JOIN race_profiles p USING(user_id) WHERE NOT p.is_active AND o.status='pending';")
[ "$leaked" = "1" ] || { echo "Expected to reproduce post-deactivation intake race; pending=$leaked"; exit 1; }
echo "CONFIRMED GAP: unlocked active-account check can allow a new pending order after deactivation commits."

# Candidate serialization: intake locks profile FOR SHARE; deactivation UPDATE waits, then cancels the just-committed order.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "TRUNCATE race_orders RESTART IDENTITY; UPDATE race_profiles SET is_active=true WHERE user_id=1;" >/dev/null
PGAPPNAME=deactivate_safe_intake psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; SELECT is_active FROM race_profiles WHERE user_id=1 FOR SHARE; SELECT pg_sleep(3); INSERT INTO race_orders(user_id,status) VALUES(1,'pending'); COMMIT;" >/tmp/deactivate-safe-intake.log &
p1=$!
sleep 0.5
PGAPPNAME=deactivate_safe_writer psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; UPDATE race_profiles SET is_active=false WHERE user_id=1; UPDATE race_orders SET status='cancelled' WHERE user_id=1 AND status='pending'; COMMIT;" >/tmp/deactivate-safe-writer.log &
p2=$!
wait "$p1"; wait "$p2"
safe_pending=$(psql -h localhost -U postgres -d "$DB_NAME" -At -c "SELECT count(*) FROM race_orders o JOIN race_profiles p USING(user_id) WHERE NOT p.is_active AND o.status='pending';")
[ "$safe_pending" = "0" ] || { echo "Candidate serialization failed; pending=$safe_pending"; exit 1; }
echo "PASS: profile-row serialization prevents an order remaining pending after deactivation."

# 2) Conditional trigger vs cancellation: both serialize on the same conditional row.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "UPDATE race_conditionals SET status='pending'; UPDATE race_orders SET status='pending' WHERE id=1;" >/dev/null
PGAPPNAME=conditional_trigger_winner psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; SELECT id FROM race_conditionals WHERE id=1 FOR UPDATE; SELECT id FROM race_orders WHERE id=1 FOR UPDATE; SELECT pg_sleep(3); UPDATE race_conditionals SET status='triggered' WHERE id=1 AND status='pending'; UPDATE race_orders SET status='triggered' WHERE id=1 AND status='pending'; COMMIT;" >/tmp/conditional-trigger.log &
p1=$!
sleep 0.5
PGAPPNAME=conditional_cancel_waiter psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; SELECT status FROM race_conditionals WHERE id=1 FOR UPDATE; UPDATE race_conditionals SET status='cancelled' WHERE id=1 AND status='pending'; UPDATE race_orders SET status='cancelled' WHERE id=1 AND status='pending'; COMMIT;" >/tmp/conditional-cancel.log &
p2=$!
wait "$p1"; wait "$p2"
state=$(psql -h localhost -U postgres -d "$DB_NAME" -At -c "SELECT c.status||':'||o.status FROM race_conditionals c JOIN race_orders o ON o.id=c.order_id WHERE c.id=1;")
[ "$state" = "triggered:triggered" ] || { echo "Trigger/cancel serialization produced unexpected state: $state"; exit 1; }
echo "PASS: trigger and cancellation serialize on conditional/parent rows; exactly one terminal transition wins."

# 3) Global refresh throttle: second caller waits for control row, then observes the committed 30s window.
psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "UPDATE race_refresh_control SET last_requested_at=NULL WHERE id=true;" >/dev/null
PGAPPNAME=refresh_first psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; SELECT id FROM race_refresh_control WHERE id=true FOR UPDATE; SELECT pg_sleep(3); UPDATE race_refresh_control SET last_requested_at=clock_timestamp() WHERE id=true; COMMIT;" >/tmp/refresh-first.log &
p1=$!
sleep 0.5
PGAPPNAME=refresh_second psql -h localhost -U postgres -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "BEGIN; SELECT id FROM race_refresh_control WHERE id=true FOR UPDATE; DO \$throttle\$ BEGIN IF (SELECT last_requested_at > clock_timestamp()-interval '30 seconds' FROM race_refresh_control WHERE id=true) THEN RAISE NOTICE 'THROTTLED'; ELSE RAISE EXCEPTION 'Second refresh was not throttled'; END IF; END \$throttle\$; COMMIT;" >/tmp/refresh-second.log 2>&1 &
p2=$!
wait "$p1"; wait "$p2"
grep -q THROTTLED /tmp/refresh-second.log
echo "PASS: concurrent refresh requests serialize and the second request observes the shared 30-second cooldown."
