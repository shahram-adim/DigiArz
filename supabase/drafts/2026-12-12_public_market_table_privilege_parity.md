# Public market-table privilege parity follow-up — 2026-12-12

Scope: read-only Production (gfoaubfilhttnwjykaox) vs isolated Test (zrriqwyolcjhbappocuw) catalog inspection. No table data was selected; no RPC invoked; no grants, policies, schema, data, Auth, Cron, worker, or order-engine settings changed.

## admin_market_listings privilege mismatch

Both projects have RLS enabled, FORCE RLS disabled, and the same policy:
- admin_market_listings_public_read — SELECT to {anon,authenticated}, predicate true.

However, effective table SELECT grants differ:
- Production: anon_select=false, authenticated_select=false.
- Test: anon_select=true, authenticated_select=true.

The policy alone does not grant direct table access in Production, while Test's additional table grants make the public-read policy effective for direct SELECT. This is concrete Test/Production privilege drift. It may be intentional for recovery testing, but should be explicitly documented/approved before any change.

## Related tables

For crypto_assets, demo_trading_pairs, and market_prices, both projects reported the same SELECT grants, RLS enabled state, and policy definitions in this snapshot. exchange_asset_observations has no anon/authenticated SELECT grant in either project and no listed policy in either.

## Safe disposition

- Do not copy Test grants into Production.
- Do not revoke Test grants until the recovery environment's intended public data contract is confirmed.
- If Test is meant to model Production, a separately approved Test-only ACL alignment is required.
- The catalog RPC mismatch remains separate: Production exposes two read-only catalog SECURITY DEFINER RPCs to anon; Test does not expose the same API surface.

This is a catalog-level privilege comparison, not a runtime data-exposure test.