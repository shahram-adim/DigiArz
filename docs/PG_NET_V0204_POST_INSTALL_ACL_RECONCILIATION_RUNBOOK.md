# pg_net ACL hardening boundary — Supabase-managed projects

## Decision (2026-12-08)

**Do not attempt object-level ACL revocation or post-install ACL reconciliation on this Supabase project.** Supabase's official Knowledge Base states that Supabase creates pg_net as `supabase_admin`, which owns the `net` schema and its objects; the application `postgres` role cannot revoke grants it did not grant. Supabase explicitly states that changing grants on pg_net objects for individual projects is unsupported.

Official platform reference:
- https://supabase.com/kb/troubleshooting/revoking-access-to-pg_net-objects-has-no-effect-0bbc16 (updated 2026-11-04)
- https://supabase.com/docs/guides/database/extensions/pg_net

The previous disposable PostgreSQL 17 rehearsal is valid only for a self-managed/local PostgreSQL installation where the executing role owns the extension objects. It is **not evidence that the same ACL changes are possible or supported on Supabase**.

## Why the former proposal is rejected for Supabase

1. Supabase-managed pg_net objects are owned by `supabase_admin`, not `postgres`; PostgreSQL only permits an owner/grantor (or suitably privileged role) to revoke the relevant grants.
2. Supabase's KB says the PUBLIC grants on pg_net tables are required by `postgres` application functions/Cron callers and by the worker when `pg_net.username = postgres`. Removing them can break enqueue, response processing, and scheduled jobs.
3. Supabase explicitly says per-project changes to pg_net object grants are unsupported. A local extension reinstall test cannot override that platform constraint.
4. Supabase's `issue_pg_net_access` event trigger is platform-managed. Do not modify or replace it.

## Supported risk-reduction controls

Treat the default pg_net ACLs as a platform constraint and reduce which principals can reach the database and Data API surfaces:

- Grant the PostgreSQL `LOGIN` attribute only to trusted service roles that genuinely need direct database connectivity.
- Prefer the Supabase Data API for services that only need application data access; do not give them a direct database login.
- Treat request URLs, headers, and bodies in pg_net queue rows as visible to every role that can connect directly to the database.
- Ensure `net` is not included in PostgREST exposed schemas. Supabase documents that the Dashboard protects this schema; verify the effective Data API schema configuration using the supported Management API / dashboard controls.
- Keep application SECURITY DEFINER wrappers tightly authorized, with fixed safe search_path, and expose only intended wrapper RPCs. This does not change pg_net's own object ACLs.
- Monitor database login roles, exposed schemas, and wrapper grants through read-only catalog checks.

Do not change login attributes, Data API schema configuration, wrapper grants, Auth, Cron, Worker, or Production settings without explicit owner approval and a separate impact review.

## Rehearsal artifacts and disposition

- `supabase/tests/pg_net_api_role_acl_rehearsal.sql`: synthetic fixture demonstrating PostgreSQL ACL semantics only; not a Supabase deployment procedure.
- `supabase/drafts/pg_net_v0204_post_install_acl_reconcile.sql`: self-managed PostgreSQL experiment only. **Do not run against Supabase**; it cannot overcome Supabase object ownership and may fail/rollback. It is not a supported or durable Supabase remediation.
- `supabase/tests/pg_net_v0204_runtime_acl_rehearsal.sh`: proves behavior on disposable self-managed PostgreSQL 17, not Supabase's managed ownership/grant model.

## Release gate

Keep the security finding open as a platform-constraint/risk-acceptance item, not as a pending Supabase ACL migration. Reassess the application's database login principals and Data API exposure separately. No Production grants/revokes, role changes, schema exposure changes, migrations, extension calls, event-trigger changes, Cron/Worker changes, merge, or deployment were performed.


## Project-specific read-only confirmation (2026-12-08)

A fresh SELECT-only query against project `gfoaubfilhttnwjykaox` confirmed that the `net` schema, `http_request_queue`, `_http_response`, and `http_request_queue_id_seq` are owned by `supabase_admin`. The login-role inventory also includes platform-managed login roles. This matches the ownership model documented by Supabase and confirms that the former `postgres`-owned reconciliation assumption does not apply to this project. No role attributes or grants were changed.
