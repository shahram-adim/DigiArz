# Production Security Read-Only Recheck — 2026-12-08

## Scope and safety

Read-only catalog queries and the Supabase Security Advisor were run against DigiArz project `gfoaubfilhttnwjykaox` (PostgreSQL 17.11, project status ACTIVE_HEALTHY). No DDL, DML, privilege changes, extension calls, migrations, Auth changes, Cron/Worker changes, or order-engine changes were executed. No `pg_net` HTTP request was issued.

This is a live catalog observation, not an exploitation test.

## Confirmed live catalog findings

### 1. `pg_net` is exposed to API roles through effective grants

- Schema `net` ACL includes USAGE for `anon`, `authenticated`, and `service_role`.
- `net.http_get(text,jsonb,jsonb,integer)`, `net.http_post(text,jsonb,jsonb,jsonb,integer)`, and `net.http_delete(text,jsonb,jsonb,integer,jsonb)` have NULL per-function ACLs (PostgreSQL default EXECUTE applies); effective privilege checks return EXECUTE=true for all three API roles.
- `net.http_request_queue` and `net._http_response` relation ACLs include the PUBLIC grantee (`=arwdDxtm/...`), which makes SELECT/INSERT/UPDATE/DELETE effective for `anon`, `authenticated`, and `service_role`.
- `net.http_request_queue_id_seq` ACL includes PUBLIC USAGE/SELECT/UPDATE.

**Assessment:** Confirmed excessive API-role/PUBLIC access to pg_net internals and HTTP functions. Treat as a release blocker pending an owner-approved least-privilege design and independent verification. This report does not propose blindly revoking grants: first identify every legitimate caller, owner, extension upgrade behavior, and required service-role path.

### 2. Public-schema default privileges are broad

For objects created by role `postgres` in schema `public`, the live `pg_default_acl` contains:
- Tables (`r`): `anon`, `authenticated`, and `service_role` receive `arwdDxtm`.
- Sequences (`S`): those roles receive `rwU`.
- Functions (`f`): those roles receive `EXECUTE`.

**Assessment:** Confirmed broad defaults for future objects. Existing-object grants and default privileges are distinct; a remediation must inventory current objects and all object-creating roles before changing defaults.

### 3. Two anonymous-callable SECURITY DEFINER RPCs

Supabase Security Advisor reports two `anon`-callable SECURITY DEFINER functions in exposed schema `public`:
- `public.get_admin_market_listings()`
- `public.get_exchange_discovered_market_assets()`

Both definitions were inspected. They are SQL STABLE read-only queries with an empty search_path. The first returns curated market-listing and asset/price metadata. The second returns recent active exchange observations whose match status is pending, ambiguous, or unmatched, excluding already-listed/enabled assets.

**Assessment:** Anonymous execution is confirmed by the advisor. The inspected bodies do not perform writes, but their SECURITY DEFINER context bypasses ordinary caller table privileges/RLS; decide explicitly whether these datasets are intended public API. If not, restrict EXECUTE or move behind an appropriately authorized API. If public, rename/document and test the intended disclosure.

## Additional Advisor observations

- 23 authenticated-callable SECURITY DEFINER functions are reported by the advisor (including admin and trading RPCs). This is not by itself proof of a vulnerability: each function needs an authorization/body review, especially owner/admin checks and user-scoped row predicates. Do not blanket-revoke or switch to SECURITY INVOKER without dependency and behavior analysis.
- 17 RLS-enabled tables without policies are INFO findings. Several are in `private`; others are in `public`. No-policy plus RLS often means deny-by-default, but confirm schema exposure and grants before classifying each.
- Leaked-password protection is disabled (Auth advisor WARN); any change requires owner approval and a separate Auth impact review.

## Recommended safe sequence (proposal only; not executed)

1. Preserve the current catalog evidence and map all legitimate `pg_net` callers (database functions, triggers, Edge Functions, scheduled jobs) without invoking them.
2. Draft a least-privilege matrix: API roles must not access pg_net queue/response internals; only the designated trusted execution role should have the minimum required HTTP function privileges. Confirm extension ownership/upgrade compatibility first.
3. Review all `public` default ACLs by object-creating role. Design future-object defaults separately from remediation of existing objects; preserve required service operations.
4. Decide whether the two read-only discovery RPCs are intentionally public. For every SECURITY DEFINER RPC, verify fixed search_path, explicit authorization, data scope, and absence of caller-controlled privilege escalation.
5. Build disposable-PostgreSQL regression tests for the proposed ACL matrix and RPC behavior. Obtain explicit owner approval before any Production change.
6. Re-run catalog checks and Supabase Security Advisor after any separately approved remediation.

## Release gate

Do not merge or deploy based on this report alone. The `pg_net` PUBLIC/API-role exposure and broad default ACLs remain unresolved. No Production privileges or data were changed by this recheck.
