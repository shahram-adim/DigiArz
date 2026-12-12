# Order scheduler runtime follow-up — 2026-12-12

## Fresh Production observations (read-only)

- `cron.job`: 15 active scheduled jobs.
- `cron.max_running_jobs=32`; `cron.launch_active_jobs=on`; `cron.use_background_workers=off`; `max_worker_processes=6`.
- Across all cron jobs in the last 24 hours: 8,640 runs, 8,640 succeeded, 0 failed. Average successful run duration 441.4 ms; p95 1,734 ms; maximum 48,053 ms. Peak observed overlapping runs: 8 (below configured `cron.max_running_jobs=32`).
- The three order-engine jobs each ran 1,440/1,440 successfully in the last 24 hours, with no failures. Their average durations: Conditional 35.6 ms, Limit 38.6 ms, Stop-Limit 40.1 ms. Their p95 durations were ~81–83 ms; maximum observed duration per job was 1.01–1.39 seconds.
- Latest logs observed during the audit show `cron job <id> starting` followed by `completed: 1 row` for the order workers. A 24-hour Unified Logs search found no timeout/error/failure messages matching the selected PostgreSQL log filters.

## Interpretation and limits

- The current execution data does not show the three order workers approaching their one-minute cadence; their measured p95 and maximum durations are far below 60 seconds.
- The overall cron fleet had one run lasting about 48 seconds, so a separate long-running scheduled task is worth identifying if startup/queue pressure recurs. This single maximum does not establish that it caused the historical failures.
- The synchronized `job startup timeout` failures on 2026-12-10 10:45 UTC remain historical evidence. The available Unified Logs query window is limited to the last 24 hours, so the underlying platform event at that timestamp could not be inspected. Root cause remains unconfirmed.
- Current data shows peak observed concurrency 8 against configured maximum 32; it does not prove no external resource pressure or transient platform scheduler issue.

## Disposition

- No schedule, job, worker, function, setting, grant, migration, Auth, or Production data was changed.
- No manual worker execution or order-engine invocation was performed.
- Keep all three order jobs at their existing one-minute schedule. Continue read-only monitoring; do not tune `max_worker_processes`, `cron.max_running_jobs`, or worker execution without explicit approval and a demonstrated root cause.
- The previous Test/Production difference remains: Test has no pg_cron schema/extension or registered jobs; no attempt was made to install or configure them.