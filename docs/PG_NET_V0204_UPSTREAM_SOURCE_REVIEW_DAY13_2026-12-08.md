# pg_net v0.20.4 Upstream Source Review — 2026-12-08

## Source identity

Reviewed the upstream `supabase/pg_net` tag `v0.20.4` (tag commit `698fb055f666366a78c112b0578b0a5652ddbcfa`).

Primary sources:
- Install SQL: https://github.com/supabase/pg_net/blob/v0.20.4/sql/pg_net.sql
- Worker implementation: https://github.com/supabase/pg_net/blob/v0.20.4/src/worker.c
- Upstream privilege tests: https://github.com/supabase/pg_net/blob/v0.20.4/test/test_privileges.py
- Upstream repository/tag: https://github.com/supabase/pg_net/tree/v0.20.4

## Confirmed upstream behavior

1. The worker establishes its database connection using the configured `pg_net.database_name` and `pg_net.username` values (`BackgroundWorkerInitializeConnection(guc_database_name, guc_username, 0)`). DigiArz's live setting was previously observed as `pg_net.username = postgres`.
2. The worker reads and consumes rows from `net.http_request_queue`, stores results in `net._http_response`, and deletes expired response rows. Its configured database role therefore needs the corresponding table access and queue sequence access.
3. The v0.20.4 install SQL explicitly grants `USAGE` on schema `net` to PUBLIC and grants all privileges on all tables and sequences in `net` to PUBLIC.
4. The upstream SQL defines `net.http_get`, `net.http_post`, and `net.http_delete` as invoker-context PL/pgSQL functions (no SECURITY DEFINER clause). They insert into the queue and call `net.wake()`. PostgreSQL's default function EXECUTE privilege for newly created functions is PUBLIC unless explicitly changed.
5. The upstream privilege tests deliberately verify that a pre-existing non-superuser role and a newly created role can call `net.http_get`, collect a response, and call `net.worker_restart()` under the stock upstream grants.

## Security interpretation for DigiArz

- Stock pg_net deliberately supports direct use by ordinary database roles. Removing API-role access is therefore a behavior change relative to upstream defaults, not a harmless cleanup.
- DigiArz's intended architecture can potentially preserve application functionality through tightly authorized SECURITY DEFINER wrappers owned by `postgres`, while denying direct API-role access to pg_net internals. This must be proven against every exposed wrapper, trigger, Edge Function, maintenance path, and scheduled job.
- The configured background worker and Cron execution role must retain the minimum required privileges. Do not remove schema USAGE managed by Supabase's `issue_pg_net_access` event-trigger path as a shortcut.
- The upstream upgrade/install SQL restores PUBLIC grants on pg_net tables and sequences. Any proposed hardening must include a supported, durable post-upgrade control or platform-level setting; a one-time ACL change is not a durable fix.
- The upstream privilege tests use a live worker and actual HTTP test server. DigiArz's current synthetic fixture contains inert stubs and does not install pg_net, start its worker, or issue HTTP. The passing ACL rehearsal validates only the intended PostgreSQL privilege matrix, not runtime equivalence or upgrade persistence.

## Verification status

- GitHub Actions `pg_net API-role ACL rehearsal`, run #1: SUCCESS on disposable PostgreSQL 17.
- The rehearsal's SQL changes are inside a transaction and end with ROLLBACK.
- No Production grants, tables, functions, extension settings, event triggers, Cron jobs, Worker settings, Auth, or order-engine objects were changed.
- Exact Decimal run #4306 and Stop-Limit run #260 were still in progress at the time of this review; do not infer their result from the separate successful ACL workflow.

## Required next gate

Before any Production ACL change:
1. Prove the complete caller graph and effective execution identity of every pg_net call.
2. Prove SECURITY DEFINER wrapper ownership, fixed search_path, authorization, and tenant/user isolation.
3. Rehearse a source-faithful pg_net v0.20.4 runtime and extension upgrade/reinstall behavior with an actual worker and local HTTP test endpoint.
4. Determine a Supabase-supported durable policy that survives extension upgrade. If no supported durable mechanism exists, keep the blocker and do not apply the proposed ACL change.
5. Obtain explicit owner approval for any Production privilege change.

This review is evidence and design only; it is not permission to change Production.
