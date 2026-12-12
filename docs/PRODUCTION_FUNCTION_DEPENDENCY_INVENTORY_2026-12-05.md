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


## Checkpoint «شهرام ۴۶۵» — authorized live catalog-only evidence — 2026-12-05

### Live project and database
- Supabase project `gfoaubfilhttnwjykaox` (DigiArz) responds `ACTIVE_HEALTHY`.
- PostgreSQL engine/version reported by project metadata: 17 / `17.11.0.018`.
- All database operations in this checkpoint were catalog-only SELECTs plus metadata listing. No business rows were selected or changed.

### External dependency closure now captured from live catalogs
- `public.crypto_assets` exists with the worker-required `coingecko_id`, `symbol`, `name`, and `is_active` columns, plus price/market metadata. RLS is enabled; observed SELECT policy `crypto_assets_public_read` is permissive for anon/authenticated with `USING (true)`. ACL grants SELECT to anon/authenticated and full table privileges to service_role.
- `public.admin_market_listings` exists with `coingecko_id` PK candidate, nullable `added_by uuid`, and `created_at timestamptz NOT NULL DEFAULT now()`. RLS is enabled; observed policy `admin_market_listings_public_read` is permissive for anon/authenticated with `USING (true)`. Current ACL: postgres and service_role only. This resolves the old dated ACL ambiguity in favor of the live catalog at this checkpoint.
- `private.market_price_sync_requests` exists with `request_id bigint NOT NULL`, `queued_at timestamptz NOT NULL DEFAULT now()`, and `provider text NOT NULL DEFAULT 'CoinGecko'`. RLS is enabled, owner postgres, ACL postgres-only, and no policies were returned.
- `net.http_request_queue` and `net._http_response` are present, owned by supabase_admin. pg_net is installed at `0.20.4` in schema `extensions`; pg_cron is `1.6.4` in `pg_catalog`. No queue/worker jobs were changed.
- Current live function owner/SECURITY DEFINER/EXECUTE ACL observations:
  - `public.current_account_is_active()`: postgres owner, SECURITY DEFINER; EXECUTE postgres/authenticated/service_role.
  - `public.execute_demo_trade(text,text,numeric,numeric)`: postgres owner, SECURITY DEFINER; EXECUTE postgres/authenticated/service_role.
  - `public.get_demo_trading_fee_rate(text,text)`: postgres owner, SECURITY DEFINER; EXECUTE postgres/authenticated/service_role.
  - `public.place_limit_order(text,text,numeric,numeric)`: postgres owner, SECURITY DEFINER; EXECUTE postgres/authenticated/service_role.
  - `public.process_limit_orders()`: postgres owner, SECURITY DEFINER; EXECUTE postgres/service_role only.
  - `public.refresh_market_prices()`: postgres owner, SECURITY DEFINER; EXECUTE postgres only.
- Live applied migration metadata was listed and now includes the December 3–4 Toman atomic history/lease and precision migrations; this is current migration-history evidence, not a complete schema dump or proof every historical migration file is present.

### Critical RLS finding — explicitly NOT remediated
The live catalog and Supabase advisor report RLS disabled on exactly these two private backup tables:
- `private.digiarz_pg_net_queue_backup_20261121`
- `private.digiarz_pg_net_response_backup_20261121`

Both have `relrowsecurity=false`, `relforcerowsecurity=false`, owner postgres, default ACL (no explicit relacl), and no policies were returned. The Supabase advisor flags this as critical and states the tables may be exposed to anon/authenticated roles. Their location in `private` is not treated as sufficient remediation.

**Owner decision required:** do not apply this automatically. Candidate containment SQL, if the owner chooses to enable RLS, is:

```sql
ALTER TABLE private.digiarz_pg_net_queue_backup_20261121 ENABLE ROW LEVEL SECURITY;
ALTER TABLE private.digiarz_pg_net_response_backup_20261121 ENABLE ROW LEVEL SECURITY;
```

These statements alone create no policies; access will be denied to roles subject to RLS unless appropriate policies are subsequently defined. First confirm intended retention/restore access and inspect effective grants/role memberships. No policy was invented and no change was made.

### Revised status and next gate
- The previously missing crypto_assets/admin_market_listings/market_price_sync_requests column closure is now directly evidenced by the live catalog.
- Function owner and EXECUTE ACL gaps listed above are closed for the six named functions at this snapshot.
- Remaining parity work: full DDL constraints/indexes/triggers/policies/ACLs for all transitive objects, role memberships/default privileges/schema USAGE, exact pg_net object signatures/ACLs, and reproducible export provenance.
- Critical backup-table RLS finding remains open pending explicit owner decision.
- Exact-decimal rollout remains BLOCKED; PR #77 remains Draft/unmerged. No Production changes, migration, merge, deployment, Cron/Worker/order-engine modification, or paid infrastructure was performed.


## Checkpoint «شهرام ۴۶۶» — effective privilege verification of backup tables — 2026-12-05

Follow-up catalog-only checks evaluated effective privileges, not only table ACL text:
- For both backup tables, `anon` has no `private` schema USAGE and no SELECT/INSERT/UPDATE/DELETE.
- `authenticated` has `private` schema USAGE but no SELECT/INSERT/UPDATE/DELETE on either backup table.
- `service_role` has neither `private` schema USAGE nor table DML privileges on these backups.
- `postgres` and `supabase_admin` have table DML as expected for ownership/administration.
- Role membership query showed the expected `authenticator` and `supabase_realtime_admin` memberships in API roles; it did not show anon/authenticated/service_role inheriting a role that grants access to these two backup tables.

### Corrected exposure assessment
The earlier advisor warning that these tables are exposed to anon/authenticated is **not corroborated by current effective privilege checks**: anon cannot use the private schema, and authenticated has schema USAGE but no table DML grants. Therefore do not describe the tables as currently readable/writable by those API roles based solely on the RLS-disabled advisor warning.

RLS remains disabled and is a defence-in-depth/configuration finding. Future grants or privilege changes could make that materially dangerous, so it remains a release-gate item. No ACL, schema grant, role membership, RLS, policy, or table setting was changed. Do not run the proposed ENABLE RLS statements until the intended backup access/restore path is verified; enabling RLS without policies could disrupt legitimate access.

### Next safe gate
Inspect default privileges and the full dependency/DDL closure for these backup tables and pg_net, then build a disposable PostgreSQL 17 catalog verifier. Keep the adapter dormant and release blocked. PR #77 remains Draft/unmerged.


### Default-privilege follow-up
- No global or `private` schema default-privilege rows were present in `pg_default_acl`.
- The only returned schema-specific defaults in the inspected dependency schemas were for `extensions`, granted to postgres by supabase_admin; no anon/authenticated/service_role defaults were present there.
- Therefore the two private backup tables do not inherit a private-schema default ACL from the inspected default-privilege catalog. This supports, but does not replace, the per-object effective privilege checks above.


## Checkpoint شهرام ۴۶۸ — live pg_net privilege exposure and default-ACL closure — 2026-12-05

### New high-priority live Production finding (catalog-only)

The current catalog proves that the API roles have a direct PostgreSQL privilege path to pg_net's outbound HTTP API. This is separate from the retained backup-table RLS warning.

- net schema: USAGE=true for anon, authenticated, and service_role; CREATE=false for all three.
- net.http_get(text,jsonb,jsonb,integer), net.http_post(text,jsonb,jsonb,jsonb,integer), net.http_delete(text,jsonb,jsonb,integer,jsonb), and net.http_collect_response(bigint,boolean) are owned by supabase_admin, have proacl IS NULL (default PUBLIC EXECUTE), and has_function_privilege(...,'EXECUTE')=true for anon/authenticated/service_role.
- Current net.http_request_queue and net._http_response relations are owned by supabase_admin; their ACLs include PUBLIC all table privileges. Effective SELECT and INSERT are true for anon/authenticated/service_role on both relations.
- net.http_request_queue_id_seq has PUBLIC rwU; effective SELECT is true for anon/authenticated/service_role.
- pg_net is installed as version 0.20.4 in schema extensions; pg_cron is version 1.6.4 in pg_catalog.
- This establishes a database-level privilege path to enqueue HTTP requests from API roles; it does not by itself prove exploitability through a specific exposed PostgREST endpoint or establish what URLs/headers an attacker could reach. Nevertheless, direct API-role EXECUTE on outbound HTTP request functions plus PUBLIC queue-table DML is a high-priority security exposure and release blocker. Assess SSRF, internal-network reachability, request-header/body control, response-read access, abuse/rate limits, and any existing application-level exposure before proposing a change.

### Live default privileges (catalog-only)

pg_default_acl is not empty. For objects created by role postgres in schema public, current default ACL rows grant:
- tables: ALL to anon, authenticated, service_role;
- sequences: ALL to anon, authenticated, service_role;
- functions: EXECUTE to anon, authenticated, service_role.

Additional broad schema-specific default ACLs are present for role supabase_admin in public, graphql, and graphql_public; Supabase-managed defaults are also present for cron, extensions, realtime, and auth. These rows are current default-privilege configuration, not proof that every existing object has those grants. They are a forward-looking least-privilege concern: future objects created by the affected owner(s) may inherit broad API-role grants unless explicit object-level revokes are applied. No default ACL was modified.

### Curated-listing trigger dependency

Live public.admin_market_listings has RLS enabled, force_rls=false, owner postgres, and current ACL {postgres=arwdDxtm/postgres,service_role=arwdDxtm/postgres}. Its trigger admin_market_listing_unique_ticker is present and invokes private.enforce_unique_admin_market_listing_symbol(). The trigger function is SECURITY DEFINER, uses an empty search_path, and the archived migration 20261113184000_prevent_curated_ticker_collisions.sql explicitly revokes all EXECUTE from PUBLIC/anon/authenticated/service_role. The function reads public.crypto_assets and public.demo_trading_pairs; it is not directly executable by API roles by design.

### Interpretation and immediate containment boundary

- Do not call net.http_get, net.http_post, net.http_delete, net.http_collect_response, net.wake, or any pg_net worker function as part of this audit.
- Do not attempt an HTTP request, internal-network probe, queue insert, or response read to prove exploitability.
- Do not change Production grants, schema USAGE, queue ACLs, function ACLs, default privileges, RLS, or policies without owner approval and a complete dependency/worker-impact review.
- Preserve the existing refresh_market_prices() service boundary and scheduled worker. Before any least-privilege remediation, inventory every scheduled/worker caller and verify whether the worker runs as postgres, service_role, or another role, plus any extension-owned worker requirements.
- The current PostgreSQL 17 CI fixture intentionally reproduces the observed broad pg_net privileges and public-schema default ACLs. Its PASS means catalog-shape/effective-privilege observations were reproduced in a disposable fixture; it does not mean those privileges are safe. A separate hardening acceptance test must require API roles to lose direct pg_net enqueue/response privileges and must run only after an owner-approved remediation design.
- PR #77 remains Draft/unmerged; canonical pair adapter remains dormant. Exact-decimal rollout remains BLOCKED.

No Production data rows were read or modified. This checkpoint used catalog-only SELECTs. No Production SQL writes, migrations, grants, role changes, extension changes, Cron/Worker/order-engine changes, merge, or deployment occurred.



## Checkpoint «شهرام ۴۶۹» — pg_net caller and Cron execution closure — 2026-12-05

### Exact-head CI status

On PR #77 head `35f9f8fd411fe3033c68f0f1d359f8193e16eabd`:
- Exact Decimal workflow run [47530742962](https://github.com/shahram-adim/DigiArz/actions/runs/47530742962) completed SUCCESS. The exact-decimal job's 42 substantive numbered steps all completed successfully, including the real two-session Limit worker/cancellation race, TP-SL conditional execution/cancellation races, Stop-Limit trigger/cancel races, canonical Market idempotency and shared-wallet races, and lock-cycle regressions.
- Stop-Limit lock-scope differential [47530742980](https://github.com/shahram-adim/DigiArz/actions/runs/47530742980) completed SUCCESS (8/8 steps).
- Both run records and latest-attempt job records were fetched after completion. This is exact-head CI evidence, not Production security approval.

### Live catalog-only pg_net caller inventory

A read-only catalog query searched function definitions in `public` and `private` for literal pg_net HTTP API references. Seven functions were found:

| Function | Owner | SECURITY DEFINER | search_path | anon EXECUTE | authenticated EXECUTE | service_role EXECUTE |
|---|---|---:|---|---:|---:|---:|
| `private.request_market_price_overflow()` | postgres | yes | empty | no | no | no |
| `public.recover_stale_crypto_assets_sync()` | postgres | yes | empty | no | no | yes |
| `public.refresh_crypto_assets()` | postgres | yes | empty | no | no | yes |
| `public.refresh_market_fx_rate()` | postgres | yes | pg_catalog | no | no | yes |
| `public.refresh_market_prices()` | postgres | yes | pg_catalog | no | no | no |
| `public.request_bit24_exchange_sync()` | postgres | yes | empty | no | no | yes |
| `public.request_iran_exchange_asset_sync()` | postgres | yes | empty | no | no | yes |

The function-level results narrow the exposure interpretation: the application functions discovered in this pass are not directly executable by anon/authenticated, while five are executable by service_role. This does **not** mitigate the separate direct pg_net privilege finding: anon/authenticated/service_role still have schema USAGE, direct EXECUTE on the pg_net HTTP functions via default PUBLIC EXECUTE, and effective queue/response relation privileges as recorded in شهرام ۴۶۸.

### Scheduled caller and execution identity

The live `cron.job` catalog contains 15 jobs total; eight active jobs reference the seven discovered pg_net-calling functions. All eight report `username=postgres`:

| Job | Scheduled function | Schedule | Active | Database execution role |
|---|---|---|---:|---|
| `digiarz-bit24-request` | `request_bit24_exchange_sync()` | `*/30 * * * *` | yes | postgres |
| `digiarz-crypto-assets-stale-request-recovery` | `recover_stale_crypto_assets_sync()` | `3-59/5 * * * *` | yes | postgres |
| `digiarz-fx-rate-refresh` | `refresh_market_fx_rate()` | `* * * * *` | yes | postgres |
| `digiarz-iran-exchange-request` | `request_iran_exchange_asset_sync()` | `*/10 * * * *` | yes | postgres |
| `digiarz-market-price-overflow` | `request_market_price_overflow()` | `5-59/10 * * * *` | yes | postgres |
| `digiarz-market-price-refresh` | `refresh_market_prices()` | `* * * * *` | yes | postgres |
| `refresh-crypto-assets` | `refresh_crypto_assets()` | `6-59/10 * * * *` | yes | postgres |
| `refresh-crypto-assets-toman` | `refresh_crypto_assets()` | `7-59/10 * * * *` | yes | postgres |

Only job metadata (name, username, schedule, active flag and a boolean/function-name classification) was returned; raw Cron command text was not exposed in the result. No job was invoked, paused, rescheduled, edited, or deleted. Existing market-data and asset-refresh schedules remain untouched.

### Remediation implications — design only

- The current scheduled callers execute as postgres, and their target functions are owned by postgres. Their current execution path does not require anon/authenticated direct EXECUTE on pg_net.
- The service_role EXECUTE grants on five application wrappers are a separate API-surface question. Before changing them, verify which wrappers are intended to be callable from Edge Functions/service clients and whether any exposed RPC route depends on them.
- The catalog evidence does not yet establish the pg_net background worker's effective execution identity, how it accesses the queue/response tables, or whether any non-Cron worker uses the same API. Do not infer that revoking PUBLIC grants is safe solely from the Cron usernames.
- A least-privilege proposal should preserve the postgres-owned scheduled data-refresh path while removing unnecessary direct pg_net access from API roles. It must explicitly account for extension worker internals, service_role callers, response collection, sequence usage, schema USAGE, default ACL inheritance, and rollback.
- Do not run HTTP calls, queue inserts, response reads, or any Cron/Worker action to validate this design. Keep the next proof in disposable PostgreSQL 17 with a source-faithful extension/worker model or a clearly labelled stub.

### Safety and release status

All live database checks in this checkpoint were catalog-only SELECTs. No business rows were read; no HTTP/network probe, queue operation, Production SQL write, grant/revoke, default-ACL change, schema change, migration, RLS/policy change, Cron/Worker/order-engine modification, merge, or deployment occurred. PR #77 remains open, Draft and unmerged; the canonical adapter remains dormant. Exact-decimal rollout remains BLOCKED by outstanding Production security hardening and source-faithful dependency/release gates.



## Checkpoint «شهرام ۴۷۰» — pg_net platform event-trigger and worker-surface review — 2026-12-05

### Exact-head CI for شهرام ۴۶۹ documentation commit

Commit tested: `f7139e0768d2203820b45f1412393299078b75d3`.
- Exact Decimal workflow run [47531637650](https://github.com/shahram-adim/DigiArz/actions/runs/47531637650): completed SUCCESS.
- Stop-Limit lock-scope differential [47531637676](https://github.com/shahram-adim/DigiArz/actions/runs/47531637676): completed SUCCESS.
- Both jobs were fetched after completion and report conclusion=success. This is CI evidence only; it does not clear the live pg_net security finding.

### Live pg_net extension and event-trigger metadata — catalog-only

- `pg_net` is installed at version `0.20.4`, schema `extensions`, owner `supabase_admin`; `pg_cron` is `1.6.4`, schema `pg_catalog`, owner `supabase_admin`.
- Extension dependency catalog confirms pg_net owns the `net` namespace, HTTP routines, request queue, response relation, and queue sequence. This is extension-managed object ownership, not application-owned DDL.
- The following enabled PostgreSQL event trigger is installed:
  - event trigger: `issue_pg_net_access`
  - event: `ddl_command_end`
  - function: `extensions.grant_pg_net_access()`
  - function owner: `supabase_admin`; SECURITY DEFINER=false; function EXECUTE ACL includes PUBLIC.
- Read-only inspection of the helper's stored definition shows that when a DDL command creates the pg_net extension, it ensures role `supabase_functions_admin` exists, then grants USAGE on schema `net` to `supabase_functions_admin`, `postgres`, `anon`, `authenticated`, and `service_role`. Its legacy-version branch (versions 0.2 through 0.11.0) additionally changes SECURITY DEFINER/search_path and grants/revokes EXECUTE on the old `http_get/http_post` signatures. Current installed pg_net 0.20.4 is outside that legacy branch.
- Therefore, the current broad `net` schema USAGE is consistent with an explicit Supabase-managed event-trigger policy. A remediation that only revokes schema USAGE may be non-durable across extension DDL/reinstallation, and editing or disabling this platform-managed event trigger is not an acceptable application-level quick fix.
- The event-trigger function body was inspected as catalog text only; it was not executed. No DDL/event trigger fired as part of this review.

### Routine surface and execution semantics

- The `net` schema exposes additional extension routines beyond the four HTTP functions already reported: `net._await_response(bigint)`, `net._http_collect_response(bigint,boolean)`, `net._encode_url_with_params_array(text,text[])`, `net._urlencode_string(varchar)`, `net.check_worker_is_up()`, `net.wait_until_running()`, `net.wake()`, and `net.worker_restart()`.
- These routines are owned by `supabase_admin`, are not SECURITY DEFINER, have default ACLs (NULL), and effective EXECUTE for anon/authenticated/service_role under the current PUBLIC default. This includes worker-control/status helpers; do not call them during this audit.
- The extension's catalog ownership/dependency graph confirms its queue/response objects and routines are extension members. It does not expose the background worker's actual OS/database execution identity or internal privilege transition. Do not infer the worker role from extension object owner, Cron's postgres username, or the presence of `supabase_functions_admin`.
- No `net` routine was invoked; no HTTP call, worker status call, wake/restart, queue insert, response read, or network probe was performed.

### Updated remediation gate

1. Treat `net` schema USAGE as a Supabase-managed grant that may be recreated by `issue_pg_net_access`; do not simply revoke it or alter the event trigger without platform-owner review.
2. Prioritize object-level least privilege for API roles on the HTTP enqueue functions, queue/response relations and sequence, while preserving the postgres-owned Cron data-refresh path. But first establish whether the Supabase pg_net worker and extension routines require those grants under 0.20.4.
3. Determine the actual extension worker privilege model from authoritative pg_net 0.20.4/Supabase platform source or a support-approved diagnostic; catalog-only SQL cannot prove the worker's internal role or safe ACL boundary.
4. Rehearse candidate grants in disposable PostgreSQL 17 with an accurate pg_net 0.20.4 model. A simple stub that omits the background worker is not sufficient to claim operational parity.
5. Keep API roles from direct queue/response access as a hardening target, but do not implement until extension-worker requirements, service_role wrappers, schema default ACLs, backup/restore access, and rollback are verified and owner-approved.

### Safety and release status

This checkpoint used only catalog SELECTs and retrieval of stored function/event-trigger definitions. No function or event trigger was executed. No Production write, grant/revoke, event-trigger change, extension update, migration, RLS/policy/default-ACL change, Cron/Worker/order-engine change, HTTP/network action, merge, or deployment occurred. PR #77 remains Draft/open/unmerged; canonical adapter dormant; release BLOCKED pending security hardening and dependency-complete rehearsal.


## Checkpoint «شهرام ۴۷۱» — pg_net 0.20.4 worker identity resolved — 2026-12-05

### Exact-head CI
- Commit `b7b5d398fcfaec696b14268efb47786ce626bcb6` was checked after both workflow jobs completed.
- Exact Decimal run [47532106778](https://github.com/shahram-adim/DigiArz/actions/runs/47532106778): completed SUCCESS.
- Stop-Limit lock-scope run [47532106771](https://github.com/shahram-adim/DigiArz/actions/runs/47532106771): completed SUCCESS.
- A commit-scoped workflow-run listing returned these same two runs and no additional run for this head.

### Production worker identity — live read-only setting
A single catalog/configuration-only SELECT against project `gfoaubfilhttnwjykaox` returned:
- `pg_net.username = postgres`, source `configuration file`, `pending_restart=false`.
- `pg_net.database_name = postgres`, source `default`.
- `pg_net.batch_size = 200`, source `default`.
- `pg_net.ttl = 6 hours`, source `default`.

This closes the previously open worker database-role question for the current configuration: the pg_net background worker is configured to connect to database `postgres` as role `postgres`. This is not inferred from Cron metadata; it is the live `pg_settings` value.

### Exact upstream pg_net v0.20.4 source verification
The GitHub app fetched the tagged upstream files at tag `v0.20.4`:
- `src/worker.c`, blob `c014c30227664eae3b591b67b7813128f48fbe6a`: `pg_net_worker()` calls `BackgroundWorkerInitializeConnection(guc_database_name, guc_username, 0)` (line 258), then deletes expired response rows, consumes/deletes request-queue rows, and inserts completed/rejected responses (lines 316, 320, 376).
- `sql/pg_net.sql`, blob `b0acd86a9f35e42d63688a080e25c27067a7e9e7`: install SQL grants USAGE on schema `net`, ALL on all sequences in `net`, and ALL on all tables in `net` to PUBLIC (lines 355–357).
- `README.md`, blob `dc01a0e6f3625c851985bb8943d61e771c76f143`: documents that `pg_net.username` chooses the worker connection role and that NULL selects the bootstrap user.

The live setting and exact-version source now agree: the worker runs its SQL queue/response operations as `postgres` on this project. Because the current worker role is `postgres`, the broad PUBLIC table/sequence grants are currently one route by which it obtains the required privileges. The eight active pg_cron jobs also execute as postgres, and their seven application callers use pg_net from that role. The extension install SQL's PUBLIC grants explain the observed catalog ACL shape; they do not prove that every API role needs those grants.

### Security interpretation and safe remediation boundary
- The earlier claim that the worker identity was unknown is superseded by the live setting evidence above.
- A blanket revoke of PUBLIC table/sequence privileges without first restoring the required privileges to `postgres` would break the current worker and/or scheduled request functions. Do not apply such a revoke.
- The finding remains real: anon/authenticated/service_role inherit direct object-level privileges from PUBLIC, while the worker and scheduled application callers are configured as postgres. The minimum viable ACL design must preserve the postgres worker/Cron path while removing unnecessary API-role access, and must be tested against the exact v0.20.4 worker behavior plus response collection and extension reinstallation/upgrade behavior.
- The source proves the worker connection role and its SQL operations; it does not prove Supabase's full platform provisioning lifecycle, hidden role transitions outside the extension, or that a customer-side ACL change will survive every managed upgrade. Those remain platform-specific verification items.
- Do not change `pg_net.username`, grants, event triggers, extension objects, Cron jobs, or worker settings as part of this checkpoint. No pg_net function was invoked, no HTTP request/network probe was made, and no queue/response/business rows were read or written.

### Release status
PR #77 remains Draft/open/unmerged; the canonical adapter remains dormant; exact-decimal rollout remains BLOCKED pending a reviewed least-privilege design, exact-version worker rehearsal, and explicit owner approval. No Production write, migration, grant/revoke, role/configuration change, Cron/Worker/order-engine change, merge, deployment, or paid infrastructure occurred.
