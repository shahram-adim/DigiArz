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


## Follow-up read-only security checks (2026-12-08)

### Database login-role inventory

A SELECT-only inventory found the standard Supabase/platform login roles (`authenticator`, `postgres`, `supabase_admin`, Auth/Storage/ETL/replication/read-only admins, and `pgbouncer`). No custom application-specific direct-login role was identified in that result. `postgres` has elevated role memberships, including `service_role` and `authenticator`; do not alter these platform/application memberships without a separately approved dependency review. This query cannot establish who possesses connection credentials or which external systems use them.

### Data API exposure configuration

The database-level `pg_settings` view did not expose `pgrst.db_schemas` or `pgrst.db_extra_search_path`; only `pg_net.username=postgres` was visible. Therefore this database query cannot certify whether `net` is absent from the Dashboard's Data API Exposed schemas list. Verify in the supported Dashboard/API configuration before declaring this gate closed. Do not change the setting without approval.

### Two anonymous SECURITY DEFINER RPCs

The current Security Advisor reports two anon-executable SECURITY DEFINER functions. A SELECT-only definition review confirmed both have owner `postgres`, empty fixed search_path, and read-only SQL bodies:

- `public.get_admin_market_listings()`: reads active admin-selected market listings, crypto asset metadata, and recent market prices.
- `public.get_exchange_discovered_market_assets()`: reads active exchange observations in pending/ambiguous/unmatched states and recent prices.

The inspected bodies do not reference user accounts, balances, orders, credentials, or secrets. However, the second function exposes internal discovery/reconciliation observations to anonymous API callers, and the first exposes the admin listing set. Treat this as an exposure/intent decision, not a confirmed exploit. Confirm product intent and Data API exposure; only then propose a narrowly scoped EXECUTE change if needed. No function grants or definitions were changed.


### Additional check: persisted PostgREST role/database settings

A SELECT-only inspection of `pg_db_role_setting` for any role/database setting matching `pgrst.db_schemas` or `pgrst.db_extra_search_path` returned no rows. This does not expose the platform's Dashboard-level Exposed schemas configuration and is not proof that `net` is excluded. The supported Dashboard check remains open: [Supabase API settings](https://supabase.com/dashboard/project/gfoaubfilhttnwjykaox/settings/api). No setting was changed.

### Latest verification snapshot

- Project status: `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.018`.
- Security checks at critical severity: complete, zero critical findings.
- The two anonymous SECURITY DEFINER RPC findings remain warnings pending explicit exposure-intent review.
- CI runs triggered for this branch HEAD were still `in_progress` at the time of this check: Stop-Limit differential (#283), pg_net real-worker ACL rehearsal (#20), pg_net API-role ACL rehearsal (#24), and exact-decimal tests (#4329). No success is claimed until their final conclusions are observed.
