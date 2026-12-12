# Public catalog RPC ACL parity probe — 2026-12-12

Read-only comparison of Production (`gfoaubfilhttnwjykaox`) and isolated Test (`zrriqwyolcjhbappocuw`).

## `public.get_admin_market_listings()`
- Production EXECUTE roles observed: `anon`, `authenticated`, `postgres`, `service_role`.
- Test EXECUTE role observed: `postgres` only.
- Test runtime probes under both `anon` and `authenticated` failed with `permission denied for function get_admin_market_listings`.
- The function exists in Test and is SECURITY DEFINER/STABLE with empty search_path, but is not callable by application roles there.
- This is a concrete Test/Production ACL drift. It may be deliberate for the isolated recovery environment, but it means Test cannot validate the public market-listings UI/API contract as currently configured.

## `public.get_exchange_discovered_market_assets()`
- The function was not found in the Test project's public schema under that name/signature; a prior Production inventory lists it as anon/authenticated-callable.
- Do not infer intended Test parity or add a grant based on this alone.

## Safety / interpretation
- Both attempted Test calls were read-only and ended in failed permission checks; no rows were changed.
- No EXECUTE grants/revokes, schema, function, RLS, Auth, Production, Cron, worker, or order-engine changes were made.
- Before changing Test ACLs, confirm whether this recovery Test project is intended to reproduce the public catalog API. Any ACL change requires explicit authorization and should be Test-only first.
