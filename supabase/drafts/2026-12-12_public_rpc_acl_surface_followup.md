# Test/Production public RPC ACL surface follow-up — 2026-12-12

Scope: read-only catalog comparison of Production (`gfoaubfilhttnwjykaox`) and isolated Test (`zrriqwyolcjhbappocuw`). No RPC was invoked; no grants, definitions, schema, data, Auth, Cron, worker, or order-engine settings were changed.

## Public executable-function inventory

Production has 28 public functions executable by anon and/or authenticated in the catalog snapshot. Test has 27. Most authenticated-callable signatures align, but the following differences were observed:

| Function | Production anon | Test anon | Test authenticated | Notes |
|---|---:|---:|---:|---|
| `get_admin_market_listings()` | yes | no | no | Exists in both; Test wrapper is STABLE SECURITY DEFINER with empty search_path, but application roles cannot execute it. |
| `get_exchange_discovered_market_assets()` | yes | absent | absent | Present in Production, not found in Test under the same public signature. |
| `admin_adjust_wallet(uuid,text,text,numeric,text)` | no | yes | yes | Test wrapper is SECURITY INVOKER (not SECURITY DEFINER); its private SECURITY DEFINER implementation is executable only by postgres. |
| `admin_list_users()` | no | yes | yes | Test wrapper is SECURITY INVOKER; private SECURITY DEFINER implementation is executable only by postgres. |
| `is_current_user_super_admin()` | no | yes | yes | Test wrapper is SECURITY INVOKER; private SECURITY DEFINER implementation is executable only by postgres. |

## Effective-access interpretation for the three extra Test wrappers

The three public wrappers have NULL explicit proacl (default function EXECUTE behavior, therefore PUBLIC/anon/authenticated visible in has_function_privilege). However, each wrapper is SECURITY INVOKER and calls a matching private helper. Catalog checks show the private helper has ACL `{postgres=X/postgres}`; has_function_privilege is false for both anon and authenticated.

Therefore the wrappers are exposed in the public RPC surface but the current role cannot execute the private helper. This is an unnecessary/misleading public exposure and an API/ACL parity defect; catalog evidence alone does not establish data access or successful invocation. No runtime invocation was attempted.

## Recommended safe disposition

1. Keep Test isolated; do not grant or revoke anything as part of this audit.
2. Confirm intended Test/Production parity for the two catalog RPCs before any Test-only ACL/function change.
3. Review whether the three extra wrappers should be removed from PUBLIC EXECUTE in a separately approved Test-only change, after confirming app/test expectations.
4. Do not alter Production ACLs based solely on this Test drift.

This is a catalog/definition audit, not a complete runtime authorization proof.