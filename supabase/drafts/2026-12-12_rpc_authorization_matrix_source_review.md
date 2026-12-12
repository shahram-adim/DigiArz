# 2026-12-12 RPC authorization matrix — source review

Scope: source-only review of the repository's current `main` migration definitions and the Production Security Advisor snapshot. No live RPC was invoked and no privileges were changed.

## Confirmed from migration source

| RPC | Intended caller | Guard / behavior found | Decision |
|---|---|---|---|
| `admin_add_market_listing(text)` | authenticated super-admin | `auth.uid()` non-null and `private.is_super_admin()`; validates asset freshness and active status; writes curated listing | Keep authenticated EXECUTE; negative runtime test still required |
| `admin_remove_market_listing(text)` | authenticated super-admin | same super-admin guard; deletes only selected curated listing | Keep authenticated EXECUTE; negative runtime test still required |
| `get_admin_market_listings()` | anon + authenticated | SQL STABLE, read-only curated-market output; empty search_path | Public EXECUTE is intentional for market UI |
| `get_exchange_discovered_market_assets()` | anon + authenticated | SQL STABLE SECURITY DEFINER, read-only exchange observation/catalog output; empty search_path; only pending/ambiguous/unmatched observations within 48h | Public EXECUTE is intentional for market UI; data is operational catalog metadata, not user/financial data |

## Additional production Advisor scope

The latest Production snapshot reported 23 authenticated-callable SECURITY DEFINER functions and 2 anon-callable functions. Historical source audit documents guard checks for the admin RPC family and ownership scoping for user reservation/cancellation functions. This review did not re-fetch all 23 live function bodies, so those historical findings are not promoted to fresh runtime proof.

## Important unresolved verification

- Need a complete, current list of all 23 function signatures and live definitions, then verify each guard and grant individually.
- Need negative runtime tests using anonymous, ordinary authenticated, and super-admin identities in an isolated environment.
- Need inspect current Auth setting for leaked-password protection through a supported Auth configuration read path; database Advisor alone reports it disabled.
- Do not blanket-REVOKE authenticated EXECUTE: order, cancellation, fee, and account lifecycle RPCs are application API entrypoints.
- The two anonymous catalog RPCs are explicitly called by the public market UI; revoking them without a replacement would break that UI.

## Safety

No Production SQL, grants, Auth configuration, RLS policy, index, Cron, worker, or order-engine changes. PR remains Draft/open/unmerged.
