# pg_net API-Role Least-Privilege Design — Day 13 (2026-12-08)

## Decision boundary

Design and disposable-fixture rehearsal only. No Production grants, role settings, extension objects, event triggers, Cron jobs, worker settings, migrations, or data were changed. PR #77 remains Draft/unmerged. Do not treat this proposal as authorization to change Production.

## Live evidence this design is based on

- Supabase project `gfoaubfilhttnwjykaox`, PostgreSQL 17.11, status ACTIVE_HEALTHY.
- `pg_net.username = postgres`; the v0.20.4 upstream worker source connects with this configured role.
- Eight active pg_cron data-refresh jobs execute as `postgres`; their scheduled application functions call pg_net from that execution context.
- The live `net` schema USAGE grant to API roles is maintained by Supabase's `issue_pg_net_access` event-trigger path. Do not revoke schema USAGE or modify the platform-managed event trigger as an application quick fix.
- Current live catalog shows PUBLIC-derived EXECUTE on all 12 `net` routines for `anon`, `authenticated`, and `service_role`; PUBLIC DML on `net.http_request_queue` and `net._http_response`; PUBLIC sequence privileges on `net.http_request_queue_id_seq`.
- Existing application wrappers discovered in the function inventory are SECURITY DEFINER and scheduled jobs execute as postgres. Service-role access to those wrappers is a separate API contract; it does not imply service_role needs direct privileges on `net` internals.

## Proposed ACL target (not applied)

| Surface | anon | authenticated | service_role | postgres |
|---|---|---|---|---|
| `net` schema USAGE | Leave platform-managed | Leave platform-managed | Leave platform-managed | Preserve |
| All `net` HTTP, response, helper and worker-control function EXECUTE | Deny | Deny | Deny | Grant explicit EXECUTE |
| `net` queue and response tables | Deny all table privileges | Deny all table privileges | Deny all table privileges | Grant required table privileges (initial rehearsal: ALL) |
| `net` sequences | Deny all sequence privileges | Deny all sequence privileges | Deny all sequence privileges | Grant required sequence privileges (initial rehearsal: ALL) |

Rationale: preserve the configured pg_net worker and Cron execution identity while removing direct API-role access to enqueue HTTP work, read/write response/queue internals, or call worker-control routines. Schema USAGE alone does not grant function EXECUTE or table access.

## Mandatory preconditions before any Production proposal

1. Confirm every `net` function call path, including Edge Functions, PostgREST RPCs, SQL functions, triggers, maintenance tasks, and operational tooling. The known seven application callers and eight Cron jobs are not proof that no other callers exist.
2. Confirm every relevant scheduled function executes as postgres and remains SECURITY DEFINER with a safe fixed search_path and appropriate authorization at its exposed boundary.
3. Review extension ownership and Supabase's managed extension upgrade/reinstall behavior. Upstream pg_net v0.20.4 install SQL grants PUBLIC access to net tables/sequences; an upgrade may restore broad grants. A durable remediation needs an owner-approved post-upgrade control or platform-supported configuration, not an assumption that a one-time revoke persists.
4. Preserve a tested rollback path and verify response collection, request enqueue, worker consumption/deletion, expiry cleanup, sequence use, and scheduled refreshes in a source-faithful pg_net v0.20.4 rehearsal. A no-worker stub cannot establish operational equivalence.
5. Verify the service_role-facing application wrapper contract independently. Do not remove service_role EXECUTE from application wrappers as part of this pg_net object-level change.
6. Re-run the exact live catalog SELECTs and Supabase Security Advisor after any separately approved change.

## Separate issue: public-schema default ACLs

The live `pg_default_acl` for objects created by `postgres` in `public` grants broad table, sequence, and function privileges to API roles. This is not fixed by changing `net` object ACLs. Design a separate owner-specific default-privilege policy: future public objects should start closed to API roles and receive explicit grants only after RLS/policy and intended API exposure are reviewed. Audit other object-creating owners (including Supabase-managed owners) and existing objects separately. Never apply a blanket default-ACL change without dependency mapping.

## Disposable rehearsal included

`supabase/tests/pg_net_api_role_acl_rehearsal.sql` applies the target object-level ACL pattern only inside a transaction against the inert synthetic fixture, checks that API roles lose direct privileges while postgres retains them, and rolls back. The fixture has only a subset of the full v0.20.4 routine surface; therefore this validates the ACL principle, not the complete extension worker or upgrade lifecycle.

## Release gate

Keep the security release blocker active until the full v0.20.4 source-faithful worker/upgrade rehearsal, caller inventory, owner review, and post-change live verification are complete. No direct production privilege change is authorized by this design.
