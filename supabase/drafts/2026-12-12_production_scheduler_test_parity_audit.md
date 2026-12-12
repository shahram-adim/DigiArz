# Production scheduler and Test-environment parity audit — 2026-12-12

## Production scheduler — read-only evidence

Production has `pg_cron` installed and `cron.job` / `cron.job_run_details` available. Three order-engine jobs are registered, active, and owned by postgres:

| Job | Schedule | Command |
|---|---|---|
| `digiarz-limit-orders` | `* * * * *` | `SELECT public.process_limit_orders();` |
| `digiarz-conditional-orders` | `* * * * *` | `SELECT public.process_conditional_orders();` |
| `digiarz-stop-limit-orders` | `* * * * *` | `SELECT public.process_stop_limit_orders();` |

All three corresponding functions are SECURITY DEFINER, owned by postgres, and executable by service_role in Production; anon and authenticated cannot execute them. In Test, the same functions exist and are postgres-owned SECURITY DEFINER, but EXECUTE is false for anon, authenticated, and service_role.

## Recent run evidence

At audit time the latest recorded run for each job was 2026-12-12 19:39:00 UTC and succeeded. Each job had 1,440/1,440 successful runs in the last 24 hours. In the last seven days each had 10,079 successes and one failure; the three failures occurred simultaneously at 2026-12-10 10:45:00 UTC and all reported `job startup timeout`. Historical totals at audit time: Limit 43,849 runs / 2,436 failures; Conditional 41,924 / 2,447 failures; Stop-Limit 41,806 / 2,434 failures. The grouped failure history shows these failures were `job startup timeout`, from 2026-11-17 through 2026-12-10. Recent runs after that timestamp were succeeding. This points to a transient scheduler/job-startup capacity issue rather than a demonstrated SQL exception in the worker functions; it does not prove root cause.

## Test-environment parity

Test has no `cron` schema, no `pg_cron` extension, and no cron job/run-detail relations. Supabase Edge Function inventory also returned 8 active functions in Production and none in Test. These are significant environment differences; Test cannot reproduce Production scheduler cadence or Edge Function integration as currently provisioned. No new project, branch, or paid resource was created.

## Safety and disposition

- No cron job was changed, paused, rescheduled, or invoked manually.
- No worker function was called; only catalogs and historical run metadata were read.
- No grants, migrations, schema, Auth, worker, or order-engine changes were made.
- Do not try to make Test match Production by installing pg_cron or deploying Edge Functions without an explicit cost and environment approval. The Test project is a recovery/test isolation environment and may intentionally omit these services.
- Continue monitoring the three Production jobs. Their current 24-hour execution record is clean; the historical synchronized startup timeouts remain an operational issue to monitor, not a reason to modify cadence.