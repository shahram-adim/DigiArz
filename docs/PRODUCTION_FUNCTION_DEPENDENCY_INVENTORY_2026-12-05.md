# Production function dependency inventory — 2026-12-05

## Scope and provenance

Static dependency inventory of the archived, catalog-captured SQL snapshot
`supabase/tests/fixtures/live_production_function_snapshot_2026-12-02.sql`
(blob `1581685692ca55c60b685dbc7b89c2e899a991f7`) and table catalog
`supabase/tests/fixtures/live_trading_table_catalog_2026-12-03.json`
(blob `29ee006816faab1e1202be669c3e82b22f74fa01`), both on the existing
PR #75 branch `audit/56-asset-reconciliation-clean-2026-12-02`.

This is a source-reference inventory, **not** a complete replay script, current
Production export, migration, or proof of source-faithful execution. Analysis
was static only. No archived SQL was executed; no Production/Recovery database
was queried or modified; no business rows were read.

## Captured function set

Seven function definitions are present in the 2026-12-02 snapshot:

| Captured function | Direct internal table dependencies | Other direct dependencies |
|---|---|---|
| `public.execute_demo_trade(text,text,numeric,numeric)` | `asset_balances`, `demo_trading_pairs`, `market_prices`, `order_reservations`, `orders`, `trades`, `transactions`, `wallets` | `auth.uid()`, `current_account_is_active()`, `get_demo_trading_fee_rate()` |
| `public.place_limit_order(text,text,numeric,numeric)` | `asset_balances`, `demo_trading_pairs`, `order_reservations`, `orders`, `wallets` | `auth.uid()`, `current_account_is_active()`, `get_demo_trading_fee_rate()` |
| `public.process_limit_orders()` | `asset_balances`, `demo_trading_pairs`, `market_prices`, `order_reservations`, `orders`, `profiles`, `trades`, `transactions`, `wallets` | `get_demo_trading_fee_rate()`; PostgreSQL advisory-lock built-in |
| `public.place_conditional_exit_order(text,text,numeric,numeric)` | `asset_balances`, `conditional_orders`, `demo_trading_pairs`, `order_reservations`, `orders`, `wallets` | `auth.uid()`, `current_account_is_active()` |
| `public.process_conditional_orders()` | `conditional_orders`, `market_prices`, `order_reservations`, `orders`, `profiles` | `execute_demo_trade()`; PostgreSQL advisory-lock built-in |
| `public.refresh_market_prices()` | `demo_trading_pairs`, `market_prices`, `private.market_price_sync_requests`, `public.admin_market_listings`, `public.crypto_assets` | `net._http_response`, `net.http_request_queue`, `net.http_get()`; JSON/HTTP response processing; advisory lock |
| `private.guard_active_account_writes()` | `profiles` | trigger context and `NEW.user_id`; row lock `FOR SHARE` |

The helper snapshot adds the definitions of
`public.current_account_is_active()`,
`public.get_demo_trading_fee_rate(text,text)`, and
`private.guard_active_account_writes()`. The first two depend on
`public.profiles`, `public.demo_trading_fees`, and `auth.uid()`; the
guard depends on `public.profiles`.

## External dependency closure — not reconstructed by the 11-table bootstrap

The following objects are referenced by the captured functions but are not
among the 11 tables in the current catalog-derived bootstrap:

1. `public.crypto_assets` — referenced by `refresh_market_prices()` and
   by the FK from `demo_trading_pairs.base_coingecko_id`. The bootstrap's
   one-column stub (`coingecko_id text`) is intentionally insufficient for
   worker replay: the captured worker also reads `symbol` and `is_active`.
2. `public.admin_market_listings` — joined by `refresh_market_prices()`
   to discover active market assets. Its exact columns, constraints, indexes,
   RLS, grants, owner, triggers, and policies are not in the 11-table snapshot.
3. `private.market_price_sync_requests` — queue-tracking relation read,
   inserted, and deleted by `refresh_market_prices()`. Its schema, keys,
   indexes, grants, owner, and policies are not reconstructed.
4. `net._http_response` and `net.http_request_queue` — provider response
   and queue relations consumed by `refresh_market_prices()`. Their exact
   schema and execution environment are external to the bootstrap.
5. `net.http_get()` — invoked for CoinGecko, KuCoin, and Gate.io requests.
   This establishes a dependency on the HTTP extension/API surface in schema
   `net` (commonly supplied by pg_net), but the exact installed extension
   version, function signature, owner, grants, and runtime configuration must
   be captured rather than assumed.
6. `auth.uid()` and `auth.users` — Supabase authentication context. The
   bootstrap's synthetic auth shim is adequate only for selected DDL creation;
   it does not reproduce JWT/session behavior or Supabase role switching.

The archived function bodies also rely on PostgreSQL built-ins including
`gen_random_uuid()`, JSONB operators/functions, `pg_try_advisory_xact_lock`,
`string_agg`, and standard numeric/date operations. Their availability and
version should be recorded in the disposable server inventory. Do not assume
that a plain PostgreSQL container reproduces Supabase extension configuration.

## ACL evidence from the 2026-12-03 table catalog

The archived JSON records these table ACL strings (they are evidence of
captured grants, not a complete ownership/default-privilege export):

| Table | Captured ACL |
|---|---|
| `asset_balances` | `{postgres=arwdDxtm/postgres,authenticated=r/postgres,service_role=arwdDxtm/postgres}` |
| `conditional_orders` | `{postgres=arwdDxtm/postgres,anon=rm/postgres,authenticated=rm/postgres,service_role=arwdDxtm/postgres}` |
| `demo_trading_fees` | `{postgres=arwdDxtm/postgres,service_role=arwdDxtm/postgres}` |
| `demo_trading_pairs` | `{postgres=arwdDxtm/postgres,service_role=arwdDxtm/postgres,authenticated=r/postgres,anon=r/postgres}` |
| `market_prices` | `{postgres=arwdDxtm/postgres,anon=r/postgres,authenticated=r/postgres,service_role=arwdDxtm/postgres}` |
| `order_reservations` | `{postgres=arwdDxtm/postgres,service_role=arwdDxtm/postgres}` |
| `orders` | `{postgres=arwdDxtm/postgres,authenticated=r/postgres,service_role=arwdDxtm/postgres}` |
| `profiles` | `{postgres=arwdDxtm/postgres,anon=m/postgres,authenticated=rm/postgres,service_role=arwdDxtm/postgres}` |
| `trades` | `{postgres=arwdDxtm/postgres,authenticated=r/postgres,service_role=arwdDxtm/postgres}` |
| `transactions` | `{postgres=arwdDxtm/postgres,authenticated=r/postgres,service_role=arwdDxtm/postgres}` |
| `wallets` | `{postgres=arwdDxtm/postgres,authenticated=r/postgres,service_role=arwdDxtm/postgres}` |

The table catalog shows RLS enabled and `force_rls=false` for all 11
captured tables. This does not establish function EXECUTE grants, schema
USAGE grants, function owners, default privileges, role memberships, or
privileges on the external dependencies above. The function snapshot marks
the captured financial functions SECURITY DEFINER with an empty search_path
(except `refresh_market_prices()`, whose captured search_path is
`pg_catalog`). The effective owner and exact EXECUTE ACL for each function
remain unverified.

## Safe replay plan and explicit exclusions

Before claiming source-faithful parity, build a separate disposable-only
dependency closure in this order:

1. Record PostgreSQL version, installed extensions and versions, schemas,
   roles, role memberships, and relevant configuration.
2. Capture exact catalog DDL/ACL/owner/policy/trigger metadata for
   `crypto_assets`, `admin_market_listings`,
   `private.market_price_sync_requests`, and the required `net` objects.
3. Capture function owner, SECURITY DEFINER, search_path, EXECUTE ACL,
   schema USAGE, table ACL, sequence ACL, and default privileges separately.
4. Reconstruct only the minimum required dependency structures in a
   disposable PostgreSQL 17 database using synthetic rows and clearly named
   stubs. Keep HTTP calls stubbed; do not send external requests.
5. Add verifier assertions that compare each dependency's columns, types,
   nullability, defaults, keys, indexes, triggers, RLS, policies and grants
   against the archived source evidence. Label any intentionally stubbed
   behavior as non-parity.
6. Only then replay captured worker functions in a synthetic harness. Keep
   financial policy decisions (rounding, reservation consumption, fees,
   cancellation and lock scope) as separate approval gates.

**Do not invoke or execute the captured `refresh_market_prices()` function**
as part of the rehearsal. It contains real outbound HTTP request creation
through `net.http_get()` and mutates provider queue and market-price tables.
Any rehearsal must replace that boundary with a deterministic local stub.

No SQL in this document is intended for Production. Do not apply the archive
as migrations, run `db push`, alter the live Cron/Worker/order engine, or
make Production ACL/RLS/Auth changes.

## Current status

- This is a documentation-only dependency inventory.
- The 11-table catalog bootstrap remains a structural rehearsal, not full
  Production parity.
- The external market-data/HTTP dependency closure and function ACL/owner
  metadata remain open.
- Exact-decimal rollout remains **BLOCKED** pending source-faithful parity and
  explicit owner approval.
- PR #77 must remain Draft/open/unmerged.


## Follow-up: repository migration evidence recovered — 2026-12-05

Static repository search on the PR #75 archive branch found additional migration
evidence relevant to the external dependency closure:

- `supabase/migrations/20261113171000_add_admin_curated_market_assets.sql`
  defines `public.admin_market_listings` as:
  - `coingecko_id text PRIMARY KEY`, FK to
    `public.crypto_assets(coingecko_id) ON DELETE RESTRICT`;
  - `added_by uuid`, FK to `auth.users(id) ON DELETE SET NULL`;
  - `created_at timestamptz NOT NULL DEFAULT now()`;
  - RLS enabled with an unconditional SELECT policy for anon/authenticated;
    migration explicitly revokes all then grants SELECT to anon/authenticated.
- `supabase/migrations/20261116203000_add_kucoin_to_scheduled_market_price_refresh.sql`
  proves that `provider text NOT NULL DEFAULT 'CoinGecko'` was added to
  `private.market_price_sync_requests`, but the checked-in migration search
  did not locate the base CREATE TABLE definition. The queue's complete source
  DDL and ACL therefore remain unresolved.
- `public.crypto_assets` base CREATE TABLE was not located in the searched
  migration archive. Existing migration references and a historical Recovery
  snapshot are not substitutes for the exact current catalog definition.
- The catalog ACL snapshot for `admin_market_listings` records read grants
  for anon/authenticated plus service_role privileges. Treat the archived
  migration and the 2026-12-03 catalog as distinct dated evidence; reconcile
  their difference against a current authorized schema-only export rather
  than silently choosing either source.

These findings narrow the unknowns but do not close the external dependency
set. Do not use the migration archive as a replay chain: its base provenance,
applied ordering, and Production parity remain incomplete.


## Follow-up: archived migration ACL evidence — 2026-12-05

The following grant/revoke statements were located in the checked-in migration
archive (these are migration-intent evidence, not proof of the final current
Production ACL after every later migration):

| Object | Archived migration evidence |
|---|---|
| `public.get_admin_market_listings()` | Migration `20261113171000` revokes PUBLIC and grants EXECUTE to anon/authenticated; `20261113172000` repeats that function ACL. |
| `public.admin_add_market_listing(text)`, `public.admin_remove_market_listing(text)` | `20261113171000` revokes PUBLIC/anon and grants EXECUTE to authenticated. |
| `public.admin_search_market_assets(text,integer)` | `20261113172000` revokes PUBLIC/anon and grants EXECUTE to authenticated. |
| `public.place_conditional_exit_order(text,text,numeric,numeric)` | `20261113162051` revokes PUBLIC/anon and grants EXECUTE to authenticated. |
| `public.process_conditional_orders()` | `20261113162051` revokes PUBLIC/anon/authenticated and grants EXECUTE to service_role. |
| `public.place_stop_limit_order(text,text,numeric,numeric,numeric)` | `20261113181827` revokes PUBLIC/anon and grants EXECUTE to authenticated. |
| `public.process_stop_limit_orders()` | `20261113181827` revokes PUBLIC/anon/authenticated and grants EXECUTE to service_role. |
| `public.refresh_market_prices()` | `20261116203709` revokes PUBLIC, anon and authenticated; grants EXECUTE to postgres only. |

Important ACL discrepancy: migration `20261113171000` initially grants
anon/authenticated SELECT on `admin_market_listings`, while
`20261113172000` later revokes all table privileges from those roles. The
2026-12-03 catalog ACL snapshot records anon/authenticated read privileges
again. The final grant state cannot be inferred from a single migration;
current schema-only catalog evidence is needed.

The checked-in migrations searched so far do not establish the final function
EXECUTE ACLs for `execute_demo_trade()`, `place_limit_order()`, or
`process_limit_orders()`. A rollout candidate explicitly warns that
CREATE OR REPLACE preserves existing grants and that those grants must be
verified during rehearsal. Do not copy candidate comments or assumptions into
the source-parity fixture as ACL facts.

The base CREATE TABLE for `private.market_price_sync_requests` and the base
CREATE TABLE for `public.crypto_assets` remain unlocated in the checked-in
migration search. The queue migration found only adds a `provider` column.
No schema has been invented to fill these gaps.



## Checkpoint «شهرام ۴۶۳» — exact-head CI and dependency-closure recheck — 2026-12-05

### Exact PR-head CI verification
Tested commit: `dbf838f33058dd2096ead82e11b6d609cad0eb88`.

- Exact Decimal workflow [47526794259](https://github.com/shahram-adim/DigiArz/actions/runs/47526794259): completed SUCCESS. The job completed all 41 numbered substantive steps, including captured Production Limit worker execution, real two-session worker/cancel and idempotency races, provider-native asset identity rehearsal, Toman history concurrency, and the two synthetic account-guard lock-cycle checks.
- Stop-Limit lock-scope workflow [47526794264](https://github.com/shahram-adim/DigiArz/actions/runs/47526794264): completed SUCCESS. The PostgreSQL parent-only versus parent-plus-child lock differential passed.
- Both workflow jobs were fetched after completion and report status=completed, conclusion=success. This evidence is tied to the exact commit above.

### Dependency-closure recheck
- Static repository search for base `CREATE TABLE` definitions of `public.profiles`, `public.orders`, `public.wallets`, and `public.order_reservations` continues to return incremental migrations and reduced test fixtures, not an authoritative complete base-schema bootstrap.
- The test fixtures remain explicitly reduced and must not be promoted to Production DDL. The historical Recovery-Test catalog remains a snapshot, not current Production parity.
- ACL gaps remain: final EXECUTE ACLs for `execute_demo_trade()`, `place_limit_order()`, and `process_limit_orders()` are not proven by the checked-in migration evidence; the `admin_market_listings` migration/catalog discrepancy remains unresolved.
- External dependencies `public.crypto_assets` and `private.market_price_sync_requests` still lack authoritative base DDL in the searched migration archive. The exact `net` extension/runtime dependencies also require catalog/version/owner/grant evidence.
- No schema was invented, no fixture was relabeled authoritative, and no Production catalog was queried in this pass.

### Next safe gate
1. Obtain an authorized, secret-safe schema-only export or current catalog-only manifest covering all transitive relations, triggers, functions, policies, grants, owners, extensions and migration provenance.
2. Reconcile it against the archived migration evidence and record each discrepancy explicitly.
3. Build the dependency-complete PostgreSQL 17 replay only in disposable CI, with synthetic data and outbound HTTP neutralized; add catalog parity assertions before claiming source-faithful worker/deactivation race coverage.
4. Keep the canonical adapter dormant and PR #77 Draft/unmerged until all parity and financial-policy gates are independently reviewed.

### Safety
No Production or Recovery-Test business rows were read or changed. No Production SQL, migration, ACL/RLS/Auth/permission change, Cron/Worker/order-engine change, merge, deployment, or paid infrastructure was used. Exact-decimal rollout remains BLOCKED.
