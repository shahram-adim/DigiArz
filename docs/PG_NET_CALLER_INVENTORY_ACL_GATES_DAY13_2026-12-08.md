# pg_net Caller Inventory and ACL Rehearsal Boundary — 2026-12-08

## Scope and method

Static source review of the current PR #77 branch, focused GitHub code search, and the previously recorded read-only live catalog observations. This is not a complete PostgreSQL runtime dependency graph: dynamic SQL, generated functions, external Edge Functions, dashboard/manual operations, and historical/applied SQL without a matching local source may not be discoverable from repository search.

## Confirmed application call paths in repository source

### Market-price refresh

- `public.refresh_market_prices()` is a SECURITY DEFINER PL/pgSQL function with a fixed `pg_catalog` search_path in the inspected source.
- It directly invokes `net.http_get` for CoinGecko and reads `net._http_response` to process queued responses.
- Later local source includes CoinGecko, KuCoin, and Gate.io request paths; the latest applied 515-ID cap and final definition must be taken from the live Production catalog, not older local-only migration variants.
- A separate local migration explicitly revokes execution of `public.refresh_market_prices()` from PUBLIC/anon/authenticated/service_role; its supported scheduled/guarded entry points and current live grants must be verified before relying on this boundary.

### Iranian exchange asset sync

- `public.request_iran_exchange_asset_sync()` is SECURITY DEFINER PL/pgSQL with an empty search_path in the inspected latest local source. It calls `net.http_get` for Nobitex, Wallex, Tabdeal, OMPFinex, Exir, and Aban Tether, and `net.http_post` for Kifpool.
- `public.process_iran_exchange_asset_sync()` is also SECURITY DEFINER with an empty search_path. It reads `net._http_response` and updates the exchange observation/request tables.
- The documented scheduled jobs are job 13 (request) and job 14 (process), offset by ten minutes. Previously recorded live inventory says pg_cron executes these application jobs as `postgres`; re-check the live job definitions and owners before any ACL change.
- Multiple historical migrations redefine the same processor. The current effective live definition, not an arbitrary historical migration, is authoritative.

### Additional discovered response readers

Focused source search also finds `net._http_response` readers in:
- `public.recover_stale_crypto_assets_sync()` (SECURITY DEFINER in the inspected source);
- market-price refresh variants;
- multiple historical definitions of `public.process_iran_exchange_asset_sync()`.

These are candidate dependency paths, not proof that every historical definition is currently installed or callable.

## Implications for least-privilege design

1. Revoke direct API-role access only after confirming the effective owner and SECURITY DEFINER semantics of each live wrapper and the exact grants on every wrapper.
2. The response-reader wrappers need read access to `net._http_response`; request wrappers need execute on the HTTP functions and the internal wake path, plus the queue table/sequence privileges required by the invoker/definer execution context.
3. The background worker itself connects using `pg_net.username` and needs queue/response table privileges. The previously observed live setting is `postgres`, but this must be rechecked immediately before any proposed change.
4. Cron execution identity, manual maintenance, Edge Functions, PostgREST RPC exposure, triggers, and all other database functions remain to be mapped. Static repository search alone cannot certify these.
5. The current ACL rehearsal only tests a synthetic inert fixture. It does not install pg_net, start the actual background worker, issue HTTP, prove wrapper runtime behavior, or test extension upgrade/reinstall grants.
6. Upstream v0.20.4 install SQL grants PUBLIC access on pg_net tables and sequences. Extension upgrade/reinstall durability is an unresolved blocker; a one-off ACL change is not an acceptable hardening plan without a supported persistent control.

## Decision

**Do not apply any Production ACL change yet.** The current evidence supports a candidate least-privilege design, but the complete caller/role graph and source-faithful runtime + extension-upgrade rehearsal are still open gates.

No Production data, grants, functions, extension settings, event triggers, Cron jobs, Worker settings, Auth, RLS, or order-engine objects were changed by this inventory.


## Live Production read-only recheck (2026-12-08)

The following was rechecked with SELECT-only catalog queries against the existing Supabase Production project. No function was invoked.

### Effective wrapper metadata and grants

| Function | Owner | SECURITY DEFINER | Fixed search_path | anon | authenticated | service_role |
|---|---|---:|---|---:|---:|---:|
| `public.refresh_market_prices()` | postgres | yes | `pg_catalog` | no | no | no |
| `public.recover_stale_crypto_assets_sync()` | postgres | yes | empty | no | no | yes |
| `public.request_iran_exchange_asset_sync()` | postgres | yes | empty | no | no | yes |
| `public.process_iran_exchange_asset_sync()` | postgres | yes | empty | no | no | yes |

The live wrapper metadata supports the intended separation: the app-facing `service_role` can execute the three explicitly granted wrappers, while it has no direct execution grant on `refresh_market_prices()`. This does not establish that every service_role caller is safe; wrapper authorization and invocation paths still require review.

### Live scheduled callers

| Job ID | Job | Schedule | Execution role | Active |
|---:|---|---|---|---:|
| 3 | `digiarz-market-price-refresh` | every minute | postgres | yes |
| 11 | `digiarz-crypto-assets-stale-request-recovery` | minutes 3–59, every 5 minutes | postgres | yes |
| 13 | `digiarz-iran-exchange-request` | every 10 minutes | postgres | yes |
| 14 | `digiarz-iran-exchange-process` | minutes 1 and 31 each hour | postgres | yes |

Correction to earlier local-documentation shorthand: live job 14 currently runs at minutes 1 and 31, not every ten minutes offset from job 13. The live catalog is authoritative for the present schedule.

### Consequence

The scheduled wrappers execute as `postgres`, and the three app-facing wrappers that need user-facing invocation have explicit `service_role` EXECUTE grants. This narrows the known wrapper path but does not close the complete caller graph: external Edge Functions, PostgREST RPC callers, manual operations, triggers, other functions, and extension upgrade behavior remain open. No ACL or schedule change was made.
