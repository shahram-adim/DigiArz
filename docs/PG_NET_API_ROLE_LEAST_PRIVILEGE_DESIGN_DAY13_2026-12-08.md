# pg_net API-role security boundary — Day 13 (2026-12-08)

## Decision

The former proposal to revoke PUBLIC/anon/authenticated/service_role privileges from Supabase-managed `net` objects is **rejected for Supabase Production**.

Supabase's official Knowledge Base (updated 2026-11-04) states:
- Supabase creates pg_net as `supabase_admin`, which owns the `net` schema and objects.
- The application `postgres` role cannot revoke grants it did not grant.
- Supabase does not support changing grants on pg_net objects for individual projects.
- PUBLIC table grants are dependencies for `postgres` application functions/Cron and for the pg_net worker when `pg_net.username = postgres`; removing them can break pg_net.

References:
- https://supabase.com/kb/troubleshooting/revoking-access-to-pg_net-objects-has-no-effect-0bbc16
- https://supabase.com/docs/guides/database/extensions/pg_net

## Project evidence (read-only)

- Project: `gfoaubfilhttnwjykaox`, PostgreSQL 17.11, Supabase Free.
- Previously observed `pg_net.username = postgres`.
- Cron jobs and SECURITY DEFINER wrappers call pg_net from the `postgres` execution context.
- Live catalog audit showed broad effective privileges on `net` objects. These must be treated as a Supabase platform constraint, not as an ACL defect that the project owner can safely revoke.
- Keep `net` outside PostgREST exposed schemas; verify effective Data API schema configuration using supported dashboard/Management API controls.

## Supported mitigation direction (not applied)

1. Restrict PostgreSQL LOGIN to trusted backend/service roles that need direct database connectivity.
2. Prefer Data API access for services that only need application data; do not issue direct DB credentials to them.
3. Treat queued pg_net URLs, headers, and bodies as visible to every direct database-login role.
4. Keep `net` out of exposed PostgREST schemas.
5. Review each SECURITY DEFINER application wrapper's authorization, owner, fixed search_path, and EXECUTE grants. Do not conflate wrapper grants with pg_net's managed ACLs.
6. Monitor direct-login roles and exposed schemas through read-only checks.

Any change to role LOGIN attributes, Data API exposure, wrapper grants, Auth, Cron, Worker, or Production requires separate explicit approval and impact review.

## Rehearsal scope correction

The source-faithful pg_net v0.20.4 worker rehearsal and ACL reconciliation tests run on disposable self-managed PostgreSQL 17. They demonstrate upstream extension behavior in that environment only. They do **not** prove that Supabase permits equivalent ACL changes. The script `supabase/drafts/pg_net_v0204_post_install_acl_reconcile.sql` is retained only as a self-managed PostgreSQL experiment and must not be run against Supabase.

## Separate public-schema default ACL issue

The previously observed broad `pg_default_acl` for `public` is a distinct finding. It needs a separate owner-specific review; do not use a blanket change or infer that pg_net ACL changes solve it.

## Release gate

Keep PR #77 Draft/unmerged. Do not perform pg_net ACL revokes, extension lifecycle operations, event-trigger changes, migrations, Production writes, Auth/Cron/Worker changes, or order-engine changes. The immediate security work is limited to read-only inventory and a separately approved review of database login and Data API exposure.
