# pg_net v0.20.4 post-install ACL reconciliation runbook

## Status and safety

Draft-only design and disposable PostgreSQL rehearsal. This is not a Production migration, not an automatic PostgreSQL event trigger, and not approval to change Supabase Production. Do not modify Supabase-managed event trigger `issue_pg_net_access`, revoke `USAGE ON SCHEMA net`, change worker/Cron configuration, or run this against Production without explicit owner approval and platform compatibility review.

## Why a one-time revoke is insufficient

The source-faithful pg_net v0.20.4 rehearsal established two distinct behaviors:

- The upstream extension update chain from 0.20.0 to 0.20.4 preserved object-level revocations applied after the initial install.
- A fresh DROP/CREATE reinstall re-ran upstream install SQL and restored PUBLIC grants on pg_net routines, tables, and sequences.

Therefore, a one-time ACL change is not durable across reinstall. The Supabase-managed event trigger preserves schema USAGE for API roles; it does not establish a durable deny policy for every pg_net object ACL.

## Reconciliation artifact

`supabase/drafts/pg_net_v0204_post_install_acl_reconcile.sql` is an explicit, transaction-wrapped post-install reconciliation script. It:

1. Requires execution as `postgres` and verifies pg_net is installed.
2. Leaves Supabase-managed `USAGE ON SCHEMA net` untouched.
3. Revokes direct PUBLIC/anon/authenticated/service_role privileges on all current pg_net routines, tables, and sequences.
4. Restores explicit access to `postgres`, the verified pg_net worker identity and scheduled application caller.
5. Checks every current net routine/table/sequence for residual direct API-role privileges and checks required postgres worker privileges.

It is intended to be run after an approved extension CREATE, UPDATE, or REINSTALL, followed by catalog verification. The artifact does not run itself. A future extension operation that bypasses the runbook can reintroduce upstream grants.

## Required operational control before Production consideration

A durable operational process must be owned by the platform/DBA and must ensure that every extension lifecycle operation is followed by reconciliation before API traffic resumes. At minimum:

- Restrict who can perform pg_net extension lifecycle operations.
- Require the reconciliation script as a mandatory post-install/post-upgrade step in the approved maintenance procedure.
- Verify catalog ACLs after reconciliation and before reopening normal traffic.
- Monitor for unexpected PUBLIC/API-role grants on all net routines, tables, and sequences; alert and fail closed operationally if found.
- Re-run the source-faithful worker request/response test and verify worker/Cron behavior.
- Confirm with Supabase that this maintenance sequence is supported and will not conflict with platform-managed extension lifecycle operations.

A PostgreSQL event trigger or an application migration is not assumed to be a safe automatic hook: extension-script execution and Supabase-managed DDL/event-trigger behavior require separate platform-specific proof. Do not invent an automatic hook or claim permanent enforcement based on this SQL file.

## CI acceptance

The real-worker CI harness now deliberately confirms that a fresh reinstall restores upstream grants, runs the post-install reconciliation, then verifies:

- `anon`, `authenticated`, and `service_role` have no direct EXECUTE on any current net routine and no direct table/sequence privileges in `net`.
- `postgres` retains the worker-required privileges.
- Re-running the reconciliation is idempotent.

This is disposable PostgreSQL 17 evidence only. It does not prove that Supabase Production supports this operational procedure or that an unattended extension reinstall can never occur.

## Production gate

No Production grants/revokes, DDL/DML, extension calls, migrations, Auth/Cron/Worker changes, event-trigger changes, merge, or deployment were performed. Keep PR #77 Draft/unmerged. Do not use the script against Production without explicit owner approval and written platform compatibility confirmation.
