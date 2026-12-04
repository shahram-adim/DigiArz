# Canonical pair identity rollout plan — 2026-12-02

## Decision

Do not activate the 56 newly reconciled assets on the current ticker-keyed trading engine. The current schema cannot safely distinguish two assets that share a ticker. This is a correctness barrier, not a market-eligibility issue.

## Verified source-level dependencies

The current `main` source has the following ticker-keyed paths:

| Path | Current identity used | Required identity |
|---|---|---|
| `demo_trading_pairs` | `pair_symbol` primary key, `base_coingecko_id` metadata | immutable `pair_id`; unique canonical base ID + quote |
| `market_prices` | `symbol` primary key | `pair_id` + source (and quote currency) |
| `execute_demo_trade(p_symbol)` | parses base ticker; reads price by symbol | accept pair_id; derive canonical base ID and quote |
| `place_limit_order(p_symbol)` | stores order symbol and reserves ticker asset | store pair_id/base asset ID; reserve canonical asset |
| `process_limit_orders()` | loads `orders.symbol`; reads symbol price | join pair_id and canonical quote |
| `process_conditional_orders()` | `conditional_orders.symbol`; calls market engine with symbol | conditional order references pair_id |
| `order_reservations` | `asset` text ticker | canonical asset ID (quote USDT can remain a reserved currency code) |
| `asset_balances` | `(user_id, asset)` ticker | `(user_id, coingecko_id)` for crypto assets; currency code for fiat/stable quote |
| `orders`, `trades`, `transactions` | symbol/currency display values | immutable canonical ID/pair ID plus retained display snapshot |
| `refresh_market_prices()` | CoinGecko ID is mapped into ticker-keyed `market_prices` | upsert canonical quote keyed by pair_id/coingecko_id |

The market and order functions are SECURITY DEFINER and must retain their current auth, account-active, fee, exact-decimal, row-locking, and reservation invariants during any replacement.

## Target identity model

1. `canonical_asset_catalog`: one row per immutable `coingecko_id`.
2. `demo_trading_pairs`: immutable UUID `id` (pair_id), `base_coingecko_id`, `quote_asset`; unique constraint on `(base_coingecko_id, quote_asset)`. `pair_symbol` is display-only and explicitly non-unique.
3. `canonical_market_quotes`: `(pair_id, source)` key, exact numeric price, quote asset, observed_at, provider payload reference.
4. `orders` and `conditional_orders`: non-null pair_id for new orders; retain symbol as immutable display snapshot only.
5. `order_reservations`: canonical base ID for crypto reserves; quote currency code for USDT reserves; add a check/typed identity to prevent namespace collision.
6. `asset_balances`: canonical base ID for crypto assets. Keep a compatibility view for legacy UI only after collision behavior is explicitly resolved.
7. `trades` and `transactions`: canonical asset/pair references so history, P&L, and exports cannot merge distinct projects with the same ticker.

## Safe rollout sequence (no production execution authorized)

### Phase A — schema and source inventory
- Recover and reconcile the complete applied migration ledger first; the known missing source migrations and timestamp mismatches remain a hard stop.
- Build a disposable PostgreSQL 17 fixture from the exact production definitions, not hand-written approximations.
- Inventory every function, trigger, view, edge function, frontend RPC, scheduled worker, and admin tool that reads/writes symbol, asset, pair_symbol, or coingecko_id.
- Freeze a reviewed compatibility contract for old RPC signatures and new pair_id signatures.

### Phase B — additive canonical schema
- Add canonical tables/columns and foreign keys as nullable/additive only.
- Backfill only rows with a provable one-to-one mapping. Ambiguous ticker-only historical rows must be quarantined, never guessed.
- Add unique constraints on canonical identities; do not impose uniqueness on display ticker.
- Keep old workers running unchanged until the new engine is fully tested; do not run both writers against the same quote or order rows.

### Phase C — canonical engine
- Implement pair_id-based market, limit, cancellation, partial-fill, reservation, TP/SL, and Stop-Limit paths.
- Resolve quote prices only by pair_id and freshness/source policy.
- Resolve balances and reservations by canonical asset ID.
- Ensure all writes (orders, trades, ledger transactions, balances, reservations) carry canonical references.
- Keep legacy symbol RPCs only as safe adapters that resolve a unique ticker; reject ambiguous tickers with a clear error.

### Phase D — disposable end-to-end verification
For each of the 56 IDs, test:
- unique pair creation and independent quote ingestion despite ticker collisions;
- market buy/sell and exact fee calculation;
- limit buy/sell, partial fills, reservation accounting, cancellation and release;
- TP/SL and Stop-Limit trigger, execution, retry and rejection;
- cross-routing negative tests: an order for canonical ID A must never consume B's price, balance, reservation, or trade history;
- concurrent order and quote refresh races;
- RLS, SECURITY DEFINER search_path, grants, active-account guards and cron idempotency.

### Phase E — explicit release gate
- Independent review and complete green CI.
- Reconcile migrations against the actual applied ledger.
- Owner approval required before any production migration, worker cutover, pair activation, merge, or deployment.
- Roll out in small monitored batches with rollback plan; only then automate future exchange additions.

## Immediate next implementation task

Create a disposable source-faithful integration harness that imports the exact current definitions for the functions above, then evolve it with the canonical schema and run the 56-ID collision matrix through the full lifecycle. Do not write a speculative production migration before this harness passes.

## Current safety status

This document is design/review material only. It does not change Supabase Production, enable any listing or pair, alter Cron/Worker/Auth, merge a PR, or authorize deployment.


## 2026-12-02 — Full candidate-matrix contract added

Extended `supabase/tests/canonical_pair_lifecycle_identity_contract.sql` with all 56 exchange-observed CoinGecko IDs and their 28 ticker groups. In the disposable PostgreSQL contract fixture, the matrix requires 56 distinct canonical assets, 56 distinct base/USDT pair identities, and 56 independently keyed quote rows. This supplements (does not replace) the AERO lifecycle routing checks. The workflow already invokes this SQL file in the existing PostgreSQL 17 CI job. The matrix is a relational contract test; it does not execute Production RPCs or prove the canonical engine has been implemented. Await the PR CI result before treating the test as verified.


## 2026-12-02 — 56-ID matrix CI verified

- Exact PR commits `f71e0b257f02a33f7a2e39aead1f8daec7b1e98d` and `41affd4dafedd0329066b8c6ceeb071eb2c337b7` each have a completed successful Exact decimal workflow: runs [46814616560](https://github.com/shahram-adim/DigiArz/actions/runs/46814616560) and [46814651192](https://github.com/shahram-adim/DigiArz/actions/runs/46814651192).
- Both runs report the PostgreSQL step `Verify canonical pair identity across demo trading lifecycle` as completed/success, as well as the existing source-faithful Market, Limit and TP-SL collision checks and lifecycle/race regressions.
- This verifies the disposable SQL identity contract/matrix and regression suite only. It does not mean 56 production pairs were created, quotes ingested, assets activated, or real RPCs converted to pair_id.
- Next: build a dependency-complete disposable source-faithful harness for canonical pair_id execution; compare imported function definitions against pinned source hashes and fail CI on drift. Production remains read-only and the migration ledger remains a release blocker.


## Live schema/function fingerprint — 2026-12-02 (read-only)

Supabase project `gfoaubfilhttnwjykaox`; catalog-only SELECTs, no business-table row reads except aggregate metadata.

### Current key shape
- `demo_trading_pairs`: 24 rows; primary key `pair_symbol`; `base_coingecko_id` is unique; quote constrained to USDT.
- `market_prices`: 1,050 rows; primary key `symbol`.
- `crypto_assets`: 19,054 rows.
- `orders`, `trades`, `asset_balances`, `order_reservations`, `conditional_orders`: current asset references remain ticker/symbol text; the 56-candidate read-only SELECT found no existing financial rows/pairs for those candidates.
- The full candidate query confirms 56/56 in `crypto_assets`, 0/56 pair rows, 0/56 enabled.

### Live SECURITY DEFINER source fingerprints
The following are exact `md5(pg_get_functiondef(...))` values returned by Production catalog SELECT on 2026-12-02. All listed functions have an empty `search_path` except `refresh_market_prices`, which has `search_path=pg_catalog`.

| Function | Identity arguments | Definition bytes | MD5 |
|---|---|---:|---|
| `execute_demo_trade` | `p_symbol text, p_side text, p_amount numeric, p_price numeric` | 5,370 | `4289e358b0c7293fc33f86c2511486d7` |
| `place_limit_order` | `p_symbol text, p_side text, p_amount numeric, p_limit_price numeric` | 4,572 | `3eab167c47bf8ff2e1705b9f243380ec` |
| `process_limit_orders` | no args | 10,070 | `00ab429596fb99392666632967cde9c0` |
| `place_conditional_exit_order` | `p_symbol text, p_order_kind text, p_amount numeric, p_trigger_price numeric` | 3,102 | `e4de4667d89e6663f04d92d47ac4d5cf` |
| `process_conditional_orders` | no args | 6,246 | `5cfbf0e2e73474ae64e42643b3feb28a` |
| `refresh_market_prices` | no args | 5,919 | `3788666d57957a66bf59031f54ceff03` |

### Harness gate
Before creating pair_id replacements, the disposable harness must load and fingerprint-match these exact live definitions (plus the referenced helpers, triggers, constraints and grants). The current checked-in setup fixture is intentionally reduced and is not sufficient as the canonical-engine base. Do not paper over this by adding hand-written table stubs and calling the result source-faithful. First reconcile exact base DDL and all function dependencies from the read-only catalog snapshot; then add canonical pair identity only inside disposable PostgreSQL.


## 2026-12-02 — Latest CI and live dependency inventory

- Latest workflow run [46815215582](https://github.com/shahram-adim/DigiArz/actions/runs/46815215582) completed successfully. Its Exact decimal job completed all 29 test steps, including the 56-asset canonical identity matrix, current Market/Limit/TP-SL RPC collision fixtures, and the two-session lifecycle/race regressions. This remains disposable-CI evidence, not a Production cutover.
- A fresh catalog-only SELECT captured the live column types/defaults, constraints, indexes and triggers for the core trading tables. It confirms the namespace is still ticker-keyed: `asset_balances(user_id, asset)`, `market_prices(symbol)`, `orders.symbol`, `trades.symbol`, `order_reservations.asset`, and `conditional_orders.symbol`. The two order/trade INSERT triggers call `private.guard_active_account_writes()`.
- Live constraints worth preserving in the source-faithful harness include reservation accounting and composite `(order_id,user_id)` ownership, order filled/remaining accounting, conditional-order state and Stop-Limit checks, and unique user/asset balances. The current schema has RLS enabled on all inspected user/trading tables; public-read policies exist for crypto assets, pairs and market prices, while user-owned rows are SELECT-scoped by `auth.uid()` and in several cases `current_account_is_active()`.
- Additional live function dependencies identified from function bodies: `public.current_account_is_active()`, `public.get_demo_trading_fee_rate(text,text)`, `auth.uid()`, `private.market_price_sync_requests`, and table dependencies on `wallets`, `transactions`, `profiles`, and `demo_trading_fees`. The exact helper definitions for the two public helpers were captured. The trigger helper and private sync queue still need full DDL/definition and ACL capture before claiming the harness is dependency-complete.
- Important harness requirement: preserve the existing `search_path` settings (empty for trading SECURITY DEFINER helpers; `pg_catalog` for the market refresh function), grants, RLS policies and active-account guard. Do not copy production data or secrets into fixtures.
- Next: capture exact definitions/DDL for `private.guard_active_account_writes()`, `private.market_price_sync_requests`, and all referenced table dependencies (`profiles`, `wallets`, `transactions`, `demo_trading_fees`), then construct the disposable source-faithful harness. No Production writes, migration, pair activation, Cron/Worker changes, merge or deployment occurred.


### Dependency capture continuation — 2026-12-02

Further catalog-only SELECTs recovered the remaining directly referenced guard/helper metadata:
- Exact trigger function `private.guard_active_account_writes()`: SECURITY DEFINER, empty search_path; locks the matching `profiles` row `FOR SHARE`, rejects inactive/missing profiles, and returns NEW. Preserve this guard and its locking behavior in disposable tests.
- `private.market_price_sync_requests` schema: `request_id bigint PRIMARY KEY`, `queued_at timestamptz NOT NULL DEFAULT now()`, `provider text NOT NULL DEFAULT 'CoinGecko'`.
- Additional dependencies: `profiles(id, email, created_at, is_active, deactivated_at)`; `wallets` has unique user_id, USDT and IRR balances with nonnegative check; `transactions` stores currency/amount/type and references auth.users; `demo_trading_fees` is keyed by quote_asset with maker/taker rates bounded 0..0.05.
- The two public helper definitions and trigger helper definition have been captured; user-owned tables have RLS enabled, and public market/catalog read policies and authenticated own-row policies were inventoried. No user financial rows were exported.
- Remaining before a source-faithful harness: recover the complete current definitions for the six primary RPC/worker functions and `refresh_market_prices()` plus the private sync queue's index/ACL and all transitive helper dependencies; reconcile exact migration source ledger. The migration-ledger mismatch remains a hard stop for any Production rollout.


### Primary RPC source revalidation — 2026-12-02

Re-read the complete live definitions via catalog SELECT for all six critical functions and confirmed their signatures/security configuration and source sizes:
- `execute_demo_trade(text,text,numeric,numeric)`: 5,370 bytes, SECURITY DEFINER, empty search_path.
- `place_limit_order(text,text,numeric,numeric)`: 4,572 bytes, SECURITY DEFINER, empty search_path.
- `process_limit_orders()`: 10,070 bytes, SECURITY DEFINER, empty search_path; uses advisory transaction lock and `FOR UPDATE SKIP LOCKED`.
- `place_conditional_exit_order(text,text,numeric,numeric)`: 3,102 bytes, SECURITY DEFINER, empty search_path.
- `process_conditional_orders()`: 6,246 bytes, SECURITY DEFINER, empty search_path; uses advisory transaction lock and locks conditional + parent order rows with SKIP LOCKED.
- `refresh_market_prices()`: 5,919 bytes, SECURITY DEFINER, `search_path=pg_catalog`; consumes `net._http_response` and the private sync queue, and writes by ticker `symbol`.
The current RPC bodies explicitly parse the base ticker from `p_symbol` and address `asset_balances.asset`, `order_reservations.asset`, `market_prices.symbol`, and trade/order symbols by ticker. Therefore simply adding pair rows is unsafe; canonical identity must propagate through all of these paths and through the price refresh provider mapping.
- Latest verified CI run 46815215582 completed successfully with **33/33 steps** (not 29); all listed setup, 56-asset identity, current RPC collision, precision, and concurrency/race steps succeeded. This correction supersedes the earlier approximate step count.


### Disposable harness audit — 2026-12-02 (continued)

A direct inspection of the checked-in PostgreSQL fixtures and workflow confirms the current CI evidence must be interpreted narrowly:
- The Market/Limit setup fixture creates a deliberately reduced schema (including simplified `profiles`, `wallets`, `orders`, `market_prices`, `asset_balances`, `trades`, `transactions`, `order_reservations`, `conditional_orders`, and fee helper). It does not reconstruct the complete live Supabase schema, RLS policies, every production trigger, auth.users, or all grants/roles.
- The Market/Limit collision jobs load the pinned migration `20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql`; the TP/SL job additionally loads the pinned conditional worker fixture. These are source-based regression fixtures, but they are not yet proven byte-for-byte identical to the six current live function fingerprints above.
- Therefore CI proves the specific legacy ticker-collision behavior in its disposable fixture, not a dependency-complete replica of current Production and not a canonical pair_id engine. Do not label the existing fixture source-faithful for the full system.

Additional read-only catalog capture:
- `private.market_price_sync_requests`: owner `postgres`; columns `request_id bigint NOT NULL`, `queued_at timestamptz NOT NULL DEFAULT now()`, `provider text NOT NULL DEFAULT 'CoinGecko'`; sole index is unique primary key on `request_id`; ACL grants owner-only privileges to `postgres`.
- `net._http_response`: owner `supabase_admin`; columns `id bigint`, `status_code integer`, `content_type text`, `headers jsonb`, `content text`, `timed_out boolean`, `error_msg text`, `created timestamptz NOT NULL DEFAULT now()`; index `_http_response_created_idx(created)`; default ACL includes broad table privileges, so the harness must model only the minimum required test access and must not copy production response contents.
- Exact live trigger helper `private.guard_active_account_writes()` re-read: MD5 `29b8e23c1de8eb4762a8cf1a9c9343ce`; SECURITY DEFINER, empty search_path; locks `profiles` row `FOR SHARE`, rejects inactive/missing account, returns NEW.

Harness work is intentionally not promoted to a misleading partial implementation. The next safe coding step is to pin all six current live function definitions (plus helper/trigger definitions and table DDL) as reviewed fixture artifacts, add CI drift assertions against the captured hashes, and only then build pair_id replacements against the verified baseline. Production remains SELECT-only.


### Latest fingerprint gate and schema capture — 2026-12-02

- Workflow run [46817464617](https://github.com/shahram-adim/DigiArz/actions/runs/46817464617) completed successfully. Its Exact decimal job passed all 30 numbered test steps, including the live-function snapshot collision harness and Market, Limit, and TP/SL duplicate-ticker regressions. The seven fingerprint assertions also passed. This is a disposable CI result; it does not deploy or mutate Production.
- A fresh catalog-only SELECT captured columns, defaults, constraints, indexes, non-internal triggers, and RLS policies for the core account/trading tables (profiles, wallets, transactions, demo_trading_fees, crypto_assets, demo_trading_pairs, market_prices, asset_balances, orders, trades, order_reservations, conditional_orders).
- The snapshot reconfirms key invariants: (user_id, asset) uniqueness and nonnegative balances; (user_id) wallet uniqueness and nonnegative USDT/IRR; (id,user_id) order uniqueness; exact filled_amount + remaining_amount = amount; reservation composite ownership (order_id,user_id) and consumed + released <= reserved; one conditional row per order; Stop-Limit-specific limit-price checks; unique base_coingecko_id and ticker-keyed pair_symbol/market_prices.symbol.
- Three active-account insert triggers were observed on orders, trades, and transactions, all calling private.guard_active_account_writes(). RLS policies were captured for own-row reads and public catalog/market reads. The capture is metadata-only; no user financial rows or response payloads were exported.
- Remaining before a truly dependency-complete harness: capture/verify exact ACLs and role grants for every involved table/function, full transitive helper definitions, schema objects used by refresh_market_prices() (net.http_request_queue and net._http_response dependencies), and exact base DDL for all referenced tables. The migration-ledger mismatch remains a release blocker.
- Next safe implementation unit: build a disposable fixture generator/assertion for the captured core DDL and policies, then attach the exact live function snapshot and verify grants/search_path/trigger behavior before writing any canonical pair_id replacement. Do not create a Production migration or activate candidate pairs in this phase.


### Canonical relational constraint rehearsal — 2026-12-02

- Added `supabase/tests/canonical_pair_identity_relational_constraints.sql`, a disposable target-schema rehearsal. It uses composite foreign keys to bind `(pair_id, base_coingecko_id)` across orders, reservations, fills, and conditional exits; display ticker is explicitly non-authoritative.
- The fixture proves independent price and balance namespaces for two assets sharing `AERO`, and negative tests reject duplicate quote keys, cross-pair fills, duplicate/misrouted reservations, and conditional exits attached to the wrong pair.
- Added the rehearsal as a dedicated step in `.github/workflows/exact-decimal-tests.yml`. Workflow run #3067 (`46818037418`) was observed in progress after container initialization; do not report it green until its final job conclusion is `success`.
- This is still a disposable relational contract, not a production schema migration or RPC implementation. Existing Production rows, functions, workers, cron, and permissions remain untouched.


## 2026-12-02 — Exact helper definitions and access-control metadata captured

A fresh read-only catalog pass captured the exact definitions for the remaining three trading helpers and checked their execution settings:

- `public.current_account_is_active()`: SECURITY DEFINER, stable SQL, empty search_path; resolves `auth.uid()` against `profiles.is_active`.
- `public.get_demo_trading_fee_rate(text,text)`: SECURITY DEFINER, stable PL/pgSQL, empty search_path; validates maker/taker and reads the enabled quote-asset fee row.
- `private.guard_active_account_writes()`: SECURITY DEFINER trigger function, empty search_path; locks the profile row FOR SHARE and rejects inactive/missing accounts.

The definitions are archived in `supabase/tests/fixtures/live_trading_helper_snapshot_2026-12-02.sql` for disposable harness use only. Production was queried with catalog SELECTs only.

The same pass re-confirmed the live RLS SELECT policy predicates and indexes for the core tables. The INSERT guard triggers are attached to `orders`, `trades`, and `transactions`. Core namespace indexes remain ticker-keyed: `asset_balances(user_id,asset)`, `market_prices(symbol)`, `demo_trading_pairs(pair_symbol)`, plus the separate unique `demo_trading_pairs(base_coingecko_id)`. User-owned table policies remain auth.uid()-scoped; active-account checks are present on wallets, balances, orders, trades and transactions.

Important limitation: this is a catalog metadata/function-definition capture, not a complete pg_dump-equivalent base-schema fixture. It does not yet establish every table's exact DDL, grants, RLS enable/force flags, sequence ownership, extensions, or net/http dependency definitions. The canonical source-faithful executable harness remains blocked until those are captured and replayed in disposable PostgreSQL. Do not call this capture dependency-complete.

## CI verification — run 3068

Run [46818047484](https://github.com/shahram-adim/DigiArz/actions/runs/46818047484), commit `ca9fa69a67c11993ee97243ddbeba8cd979b9b95`, completed with conclusion **success**. The PostgreSQL 17 job completed all steps, including canonical pair relational constraints, current Market/TP-SL collision checks, live function snapshot harness, exact-decimal rollouts, Limit/TP-SL lifecycle and two-session race tests. This proves the checked-in disposable tests pass; it does not mean canonical pair_id RPCs have replaced the live ticker RPCs or that any of the 56 assets is active.


## 2026-12-02 — Migration-ledger release blocker reconfirmed

A fresh read-only query of `supabase_migrations.schema_migrations` returned 55 applied version rows. The current PR branch contains 40 SQL files in `supabase/migrations`. The prior source reconciliation still stands: 17 applied migration sources are not recovered in the repository and 20 version/timestamp mappings are inconsistent. Exact filename comparison also shows 22 repository migration files whose version strings are not present in the live ledger; these must not be blindly replayed or renamed.

This is a hard release blocker. Do not run `supabase db push`, apply any draft migration, repair the ledger by hand, or assume a timestamp rename is safe. The next safe step is reconstructing the exact missing migration sources from repository history/PRs and matching each applied version to its actual SQL and resulting live catalog state. Only after that can a reviewed canonical migration sequence be authored. No production write was made during this check.


## 2026-12-02 — Applied migration source archive recovered into this branch

The prior audit branch `audit/canonical-pair-admission-guards-2026-12-01` contained the evidence archive recovered read-only from `supabase_migrations.schema_migrations.statements[1]`. I copied all **55 exact applied SQL sources** plus the archive README into this branch under `supabase/recovered_migrations/`. The directory remains outside `supabase/migrations/`; these files are evidence, not a replay set.

Reconciliation findings retained from the source audit:

- All 55 applied ledger versions now have their corresponding recovered SQL source available in this branch.
- The 20 timestamp-mismatched local filenames map to 20 recovered applied versions. Their SQL bodies are equivalent after comment/whitespace normalization in 19 cases; the local Kifpool sync file `20261115134500` has a substantive difference from applied source `20261115134357` and must not be treated as the applied source.
- Among the 18 same-prefix local files, `20261115125926_expand_market_price_precision_for_micro_assets.sql` is a known content mismatch and needs explicit reconciliation. Other source/format differences remain documented in `supabase/MIGRATION_RECONCILIATION.md`.
- The two local-only KuCoin/Gate.io refresh migrations remain unapplied and are not in the recovered archive. Do not replay them; they can regress the live 515-ID CoinGecko cap.
- A Node regression test `tests/migration-archive-integrity.test.js` now checks all 55 archive versions, the 20 timestamp mappings, the known Kifpool semantic difference, the precision-migration content mismatch, and the two local-only files. CI result is pending.

This materially resolves the missing-source recovery blocker, but does **not** establish that a reconciled 55-migration replay is safe. Full PostgreSQL 17 replay, dependency bootstrap, resulting schema/function/trigger/RLS/grant comparison, and cron verification are still required. No migration, db push, schema change, worker/Cron change, pair activation, or Production write was performed.


## CI verification — recovered migration archive integrity

- Workflow run [46819821994](https://github.com/shahram-adim/DigiArz/actions/runs/46819821994), run #3111, completed **success** on commit `0c9bb22336ac636c8e3619dc8dc0c131f148faba`.
- All **35/35 workflow steps** passed. The Node suite included the new migration archive integrity checks; the PostgreSQL 17 contract, live-function snapshot, decimal precision, order lifecycle and concurrency checks also passed.
- This verifies archive completeness and the current disposable tests. It is not a full replay of all 55 migrations and does not activate any asset.


## 2026-12-02 — Canonical candidate schema and quote-writer rehearsal verified

- The disposable PostgreSQL 17 schema rehearsal now seeds all 56 exchange-observed CoinGecko IDs as 56 separate disabled canonical pairs, preserving 28 duplicate ticker groups and 95 source-market observations. Candidate observations are mapped by CoinGecko ID; ticker is display-only.
- The same rehearsal exercises the existing sync-observation hook: a newly inserted active+matched observation creates a disabled canonical candidate and source mapping. It does not enable trading, request network work, or alter Cron.
- The canonical CoinGecko quote writer is exercised against duplicate ticker IDs, a 24-decimal micro-price, and an older response. The test verifies independent AERO/Aerodrome prices, exact numeric precision, and rejection of stale quote replacement. Browser roles are denied direct quote writes and execution; service_role is the only authorized writer.
- The disposable test then enables only its two synthetic AERO fixtures and verifies the read view retains both rows, plus independent balances/orders/reservations/trades and cross-pair foreign-key rejection. This is test-only; no Production pair was enabled.
- Latest PR workflow run [46822254633](https://github.com/shahram-adim/DigiArz/actions/runs/46822254633), run #3138, completed **success**. The exact-decimal job completed all 36 steps, including the canonical schema rehearsal, 56-candidate mapping, quote-writer precision/staleness checks, current ticker-collision harnesses, and existing order lifecycle/race tests.

### Remaining hard gap — execution engine

The canonical schema and quote-ingestion draft are not yet a complete tradable exchange. There are still no implemented pair_id-based Market/Limit placement RPCs, limit worker, reservation accounting/consumption/release, cancellation, TP/SL worker, Stop-Limit parent/child execution, or integrated canonical refresh worker. The current Production engine remains ticker-keyed. Therefore all 56 pairs remain disabled outside the disposable fixture; do not claim that the 56 assets are now tradable.

The 55 applied migration SQL sources have been recovered into supabase/recovered_migrations/ on this branch, but this is an evidence archive, not a replay-ready migration directory. Full replay and schema/function/RLS/grant/cron equivalence checks remain outstanding; do not run supabase db push or apply the drafts. Continue with pair_id execution RPCs in isolated disposable PostgreSQL, preserving current fees, exact-decimal behavior, account guards, locking and worker idempotency. Production remains SELECT-only and release remains gated on explicit owner approval.


## 2026-12-02 — Canonical Limit worker and full lifecycle CI verified

- The canonical pair_id Limit matching worker is now present as draft-only SQL at supabase/drafts/2026-12-02_canonical_limit_worker_v1.sql. It matches against fresh canonical quotes, settles buy/sell fills against canonical asset balances, and updates canonical reservations/trades/transactions without touching the legacy ticker worker.
- Disposable integration coverage is in supabase/tests/canonical_limit_worker_v1_integration.sql, including repeated 25% partial fills, buy/sell settlement, reservation accounting, and a same-ticker cross-asset isolation assertion.
- Workflow run #3148 (https://github.com/shahram-adim/DigiArz/actions/runs/46829877660) for commit 8974f62d8777a112ee4f71e9495ef334dd1255e1 completed with conclusion SUCCESS. All workflow steps passed, including canonical Limit worker integration, Limit cancellation, two-session Limit races, TP/SL conditional execution/cancellation races, Stop-Limit child execution/cancellation races, Stop-Limit trigger-vs-cancel against captured Production functions, parent-child lifecycle, invalid-reservation retry regression, conditional exit lifecycle, Toman history writer concurrency, and current Limit RPC ticker-collision regression.
- This is disposable CI verification only. It does not activate the 56 assets or prove a Production cutover. The live refresh_market_prices() function is not yet wired to the canonical quote writer; the live SECURITY DEFINER source/dependency harness and migration-ledger reconciliation remain hard blockers.
- Next safe implementation: expand the disposable source-faithful harness to include the exact live helper definitions, grants, triggers, constraints, and RLS dependencies; compare pinned function fingerprints in CI. Only after that, test the canonical quote writer and complete pair_id market/conditional paths against the faithful fixture.
- Production remains read-only; no migration, activation, merge, deployment, Cron/Auth/Worker change, or order/wallet modification was performed.


## CI verification — 56-asset canonical quote ingestion and lifecycle (run #3152)

- Workflow run [46830319366](https://github.com/shahram-adim/DigiArz/actions/runs/46830319366) on HEAD `9b3f5d14a17e4096d6c4a4fdeda409377aa05926` completed with conclusion **success**. The job completed all 33 numbered test steps plus setup/cleanup.
- The dedicated step **Verify canonical CoinGecko quote ingestion across all 56 assets** passed. It verifies 56 independently keyed canonical quotes, duplicate-ticker separation, invalid/negative/non-finite/unknown ID rejection, stale-response protection, and exact decimal handling in disposable PostgreSQL.
- The same run passed canonical schema/lifecycle, current Market and TP-SL collision checks, the captured-function collision harness, exact-decimal rehearsals, Limit worker and cancellation, two-session Limit/TP-SL/Stop-Limit races, parent-child lifecycle, conditional exits, and Toman history concurrency.
- This confirms the checked-in disposable test suite only. It does **not** mean Production quotes are being written for the 56 assets: `refresh_market_prices()` is still not wired to the canonical quote writer, and Production has 0/56 enabled canonical pairs in the last SELECT snapshot.
- Next: build and test a source-pinned disposable integration of the exact `refresh_market_prices()` response branch with the canonical writer, preserving the legacy path and existing Cron cadence. Do not edit the live function or Cron. Then continue the dependency-complete source harness and migration reconciliation.
- PR #75 remains Draft/unmerged. No Production writes, pair activation, migration, merge, deployment, or Cron/Auth/Worker changes occurred.


## CI run #3153 — final confirmation

- Run [46830675210](https://github.com/shahram-adim/DigiArz/actions/runs/46830675210) on commit `6201ca1f9c24310b29e29cbe165b531d7c36b006` completed with **SUCCESS**.
- All 33 numbered verification steps and container cleanup completed successfully. In addition to the 56-asset canonical quote ingestion and duplicate-ticker checks, this run passed widening preflight/lock-timeout/atomic rollback, isolated Market/Limit and Stop-Limit/TP-SL entrypoints, Limit worker/cancellation, real two-session Limit/TP-SL/Stop-Limit races, parent-child lifecycle, invalid-reservation retry, Toman history concurrency, and current Limit RPC collision regression.
- Scope remains disposable PostgreSQL only. The live `refresh_market_prices()` function still writes the legacy ticker-keyed `market_prices` table; the canonical quote writer is not yet integrated into that live refresh pipeline. Production pair activation remains blocked pending full pair_id conversion and source-faithful integration tests.
- PR #75 remains Draft/unmerged. No Production writes, migration, pair activation, merge, deployment, or Cron/Auth/Worker changes occurred.


## CI run #3159 — source-pinned refresh integration passed

- Run [46831680138](https://github.com/shahram-adim/DigiArz/actions/runs/46831680138) on HEAD `e3ae8d8e41032938cdf9fc9c34c8135899263568` completed with conclusion **SUCCESS**; all 37 workflow steps and cleanup passed.
- The source-pinned disposable PostgreSQL rehearsal of the `refresh_market_prices()` response branch plus canonical quote writer passed after de-duplicating legacy display-symbol fixture seeds. Canonical quotes remain independently keyed by pair_id while the legacy ticker path is retained in the test.
- This is not Production wiring: the live refresh function and legacy order engine have not been changed. The 56 candidate pairs remain unactivated in Production; pair_id conversion, full dependency/migration release gates, and explicit owner approval remain required.
- PR #75 remains Draft and unmerged. No Production write, migration, pair activation, merge, deployment, or Cron/Auth/Worker change occurred.


## CI run #3162 — canonical order-entry validation passed

- Run [46832130493](https://github.com/shahram-adim/DigiArz/actions/runs/46832130493) on HEAD `148dd04006c0db28aea3d1365b4d49c2cc92baae` completed with conclusion **SUCCESS**; all 38 job steps, including container cleanup, passed.
- The canonical Limit entrypoint now explicitly rejects a NULL side before order creation, and the disposable schema integration asserts the exact validation error. The run also passed the 56-asset canonical schema/quote tests, duplicate-ticker Market/Limit checks, source-pinned refresh rehearsal, Limit worker and cancellation, and the existing two-session order lifecycle/race regressions.
- This is disposable CI verification only. Production remains ticker-keyed; canonical quote ingestion is not wired into the live refresh function, TP/SL and Stop-Limit canonical execution paths are not complete, and none of the 56 pairs is activated for trading in Production.
- PR #75 remains Draft/unmerged. No Production write, migration, pair activation, merge, deployment, or Cron/Auth/Worker change occurred.
- Next safe implementation remains the dependency-complete source-faithful harness and the remaining canonical conditional/Stop-Limit lifecycle paths, followed by full migration-ledger/schema/grant/RLS reconciliation. Explicit owner approval is required before any Production rollout.


## CI run #3170 — canonical candidate discovery and lifecycle verification

- Run [46833988745](https://github.com/shahram-adim/DigiArz/actions/runs/46833988745), commit `4c0230150079fd75700ff154d2f5678d723bc74a`, completed **SUCCESS** with all 38 workflow steps, including cleanup.
- The run passed the 56-asset quote ingestion and duplicate-ticker separation tests, invalid/stale quote rejection, late-activation candidate discovery, canonical Market/Limit entry checks, Limit worker and cancellation, TP/SL and Stop-Limit two-session races, parent-child lifecycle, invalid-reservation retry, Toman history concurrency, and source-pinned `refresh_market_prices()` rehearsal.
- The late-activation trigger creates a disabled canonical candidate and source link when a matched exchange observation predates activation of its crypto asset. It does not enable trading.
- Current production status remains unchanged: the last SELECT-only snapshot showed 56/56 assets in `crypto_assets`, but 0/56 canonical pairs in the legacy `demo_trading_pairs` table and 0 enabled. The live quote refresh and trading/accounting engine remain ticker-keyed.
- Remaining release blockers: dependency-complete source-faithful PostgreSQL harness (including exact DDL, ACL/grants, RLS flags/policies, triggers, extensions and net/http dependencies); complete pair_id conversion for Market/Limit/TP-SL/Stop-Limit, reservations, balances, trades and workers; and full migration-ledger/schema equivalence.
- PR #75 remains Draft/unmerged. No Production write, migration, pair activation, merge, deploy, or Cron/Auth/Worker change was performed. Do not activate candidate pairs until every release gate passes and the owner explicitly approves.


## 2026-12-02 — CI #3171 and final read-only release-gate refresh

- Exact-decimal workflow run [46834369172](https://github.com/shahram-adim/DigiArz/actions/runs/46834369172) on HEAD `dc5a570237590b51c14e0f7fabfe3f08b485a9ea` completed **SUCCESS**. All 34 numbered verification stages and cleanup completed successfully, including canonical 56-asset identity/quote checks, Market/Limit/TP-SL/Stop-Limit lifecycle, two-session races, Toman history concurrency, duplicate-ticker Limit RPC, and source-pinned `refresh_market_prices()` rehearsal.
- Re-read the live Supabase migration ledger through the read-only migration listing: it currently reports 55 applied versions. The recovered SQL archive has 55 source files, but prior reconciliation still documents content/timestamp discrepancies; archive completeness is not equivalent to a safe replay or schema equivalence. No `db push`, migration, or replay was run.
- Re-read the live table catalog. The two private recovery tables `private.digiarz_pg_net_queue_backup_20261121` and `private.digiarz_pg_net_response_backup_20261121` both currently have `relrowsecurity=false` and `relforcerowsecurity=false`. The Supabase table-inspection advisory flags this as a critical RLS-disabled exposure risk. This requires owner/security review. No automatic RLS change was applied because enabling RLS without deliberately designed policies can block required access; proposed remediation must be reviewed with policy design before execution.
- Current core trading identity remains ticker-keyed; the last documented candidate SELECT found 56/56 assets in `crypto_assets`, 0/56 canonical pairs present/enabled. The live `refresh_market_prices()`, Market/Limit RPCs, balances, reservations, trades and conditional orders have not been cut over to canonical `pair_id`.
- Release decision: **not ready for Production activation**. Remaining gates are the dependency-complete source-faithful harness (exact DDL, grants/ACL, RLS policies/flags, triggers, extensions and net/http dependencies), full canonical pair_id engine wiring and source/schema/migration equivalence. CI green is necessary but does not close these gates.
- Safety: PR #75 remains Draft/unmerged. Production was queried read-only only; no pair activation, migration, worker/Cron/Auth change, merge, or deployment occurred.


## 2026-12-02 — CI #3172 and private-backup privilege recheck

- Exact-decimal workflow run [46834927471](https://github.com/shahram-adim/DigiArz/actions/runs/46834927471) on HEAD `7aedced49d1bfd9d59812a6acd1d27e57421a824` completed **SUCCESS**. All 34 numbered verification stages and all cleanup steps completed successfully. This includes canonical 56-asset identity/quote tests; Market/Limit/TP-SL/Stop-Limit lifecycle and two-session races; Toman history concurrency; duplicate-ticker Limit RPC; and source-pinned `refresh_market_prices()` rehearsal.
- A fresh catalog-only SELECT reconfirmed both private recovery tables have RLS disabled and no policies. Their table ACL is the default owner-only ACL; `has_table_privilege` returned false for `anon`, `authenticated`, and `service_role` for SELECT/INSERT/UPDATE/DELETE, and true only for `postgres`. The `private` schema has USAGE for `authenticated`, but no USAGE for `anon` or `service_role`. This narrows the observed exposure: the RLS-disabled advisory is real, but these checks did not find direct table DML grants to client roles. Do not describe public/client access as proven. RLS/policy remediation still requires an owner-approved decision after confirming every legitimate backup/restore access path.
- CI success does not close the source-faithful harness gap: complete production DDL, dependency graph, grants, RLS policy/flags, extensions and net/http dependencies must still be reconstructed and verified against live fingerprints. Nor does it close canonical pair_id wiring across all live price, order, balance, reservation and conditional paths.
- Production remains SELECT-only; 56/56 assets exist in `crypto_assets`, but 0/56 canonical pairs are present/enabled in the last candidate snapshot. No production writes, RLS changes, migration, pair activation, Cron/Worker/Auth changes, merge or deployment were performed.
- PR #75 remains Draft/unmerged. The next safe work is dependency-complete disposable harness construction and complete canonical execution-path verification; any production change remains gated on separate explicit approval.

## 2026-12-02 — Full exchange inventory candidate expansion and CI result

### Inventory preflight (Production SELECT-only)
- Active+matched Bit24/Kifpool/Tabdeal observations resolve to 1,185 unique active CoinGecko IDs across 1,743 observations.
- Three IDs have invalid/unsupported canonical display tickers (`MAG7.SSI`, `USDT`, `$WELL`) and are intentionally excluded from pair candidate construction pending identity review.
- 1,182 IDs are eligible for canonical pair candidates. No `(exchange, market_symbol)` key was observed mapping to multiple CoinGecko IDs in this preflight.
- Existing live pair coverage remains 386/1,185; 799/1,185 have no pair. Candidate expansion in this PR does not alter this live coverage.

### Draft implementation progress
- `2026-12-02_canonical_demo_trading_v1.sql` now seeds the complete active+matched eligible inventory, not merely assets absent from `admin_market_listings`.
- Exchange observations are attached to canonical pairs by CoinGecko ID; display tickers remain non-unique metadata.
- All seeded candidates remain disabled. The schema does not synthesize quotes, balances, orders, or trading eligibility.
- Regression fixture pre-curates one source asset in `admin_market_listings` and verifies that canonical candidate admission still includes it.
- CI run 3180 (`46837739540`) completed successfully with all 34 numbered verification stages and cleanup steps. This verifies the checked-in disposable test suite, not a Production rollout or complete canonical engine.

### Release status — still blocked
- Canonical Market and Limit placement/cancellation and a canonical Limit worker exist as Draft components, but they are isolated from the live ticker-keyed system.
- Canonical TP/SL and Stop-Limit pair_id placement, execution, cancellation, retry and parent/child lifecycle are not yet implemented as a complete canonical worker path.
- Canonical quote ingestion is not yet wired into the live `refresh_market_prices()` scheduler; no canonical quote is produced in Production.
- UI still needs pair_id-based market selection, balances, order entry, open-order/history and error handling.
- Full source-faithful disposable harness, exact applied migration reconciliation, independent review and explicit owner approval remain mandatory before any rollout.
- No Production writes, migration, pair activation, Cron/Worker/Auth changes, merge or deployment were performed.

## 2026-12-02 — Canonical conditional exits and Stop-Limit Draft v1

- Added `supabase/drafts/2026-12-02_canonical_conditional_stoplimit_v1.sql` with pair_id-based TP/SL sell exit placement, a canonical conditional execution worker, sell Stop-Limit placement, trigger-to-child-limit conversion, parent/child completion reconciliation, and cancellation RPCs.
- TP/SL and Stop-Limit are sell-side only in this first draft. Buy-side conditional/Stop-Limit behavior remains unsupported and must not be presented as complete.
- Stop-Limit transfers the reserved base quantity atomically from the parent reservation to the child limit reservation; child fills are handled by the canonical limit worker.
- Worker row locking was aligned to parent-first order to reduce cancellation/worker deadlock risk.
- The schema rehearsal now loads the new Draft file and asserts that all six new RPCs exist. This is a compilation/privilege smoke check, not yet a full lifecycle/race integration suite.
- CI #3181 passed all 38 steps on commit `daa997cd2996e40c64d1162609fa81476d2a5eeb`; the new SQL file and smoke assertions were committed after that run, so a new CI run is required.

Remaining hard blockers: buy-side conditional/Stop-Limit; complete integration and concurrency tests for new workers; pair_id UI and history; source-faithful production harness; canonical quote refresh cutover; independent review and owner-approved rollout. No Production writes or activation occurred.

### Lifecycle test coverage added (pending CI)
- Added `supabase/tests/canonical_conditional_stoplimit_v1_integration.sql` to exercise TP and SL sell execution, Stop-Limit parent-to-child reservation transfer, child partial fills, parent completion reconciliation, and cancellation after trigger.
- Wired the new integration test into `.github/workflows/exact-decimal-tests.yml` immediately after the canonical Limit worker test.
- CI runs #3182–#3186 are being generated for the successive commits; only a run on the final workflow+test commit can validate this integration addition. Until that final run succeeds, do not claim these lifecycle tests pass.

### CI failure and correction for new lifecycle test
- CI #3187/#3188 exposed a fixture issue: the previous test's transaction-local JWT context was not available to the new DO block. The test now sets the authenticated subject explicitly inside its own transaction and re-establishes it before each authenticated RPC after worker cleanup.
- This is a test-fixture correction only; no Production behavior or credentials changed. The corrected final commit must pass a fresh CI run before lifecycle behavior is considered validated.

- CI note: run #3187 exposed an authentication-context setup defect in the new disposable lifecycle test (not a Production failure). The test was corrected to reassert the synthetic JWT identity inside its transaction; final-commit run #3191 is executing that corrected integration. Earlier runs #3189 and #3190 completed successfully on their respective preceding commits, but they do not include the final auth-context test correction.

- Final lifecycle verification: CI run #3191 (`46839252126`) completed successfully on code commit `590ea5784e1b11e86f800c064a1fd53aa71ca4d4`; all 38 steps passed, including the corrected canonical TP/SL and Stop-Limit lifecycle integration, existing two-session race regressions, current Limit RPC collision fixture, and source-pinned quote-refresh rehearsal. This validates the Draft/disposable test suite only; it does not activate any Production pair or deploy the UI.

## 2026-12-02 — Final-head CI confirmation and frontend cutover audit

- The latest PR head `b7661bc49aa752baf03c9f3ea88dbf49931fc964` completed workflow run #3193 (`46839501604`) with conclusion **SUCCESS**; the exact-decimal job completed all 38 steps.
- This is a docs-head confirmation. The code-bearing lifecycle run #3191 (`46839252126`) remains the run that validates the TP/SL and Stop-Limit integration changes.
- A fresh source inspection of `index.html` confirms the browser still loads legacy `market_prices(symbol)` and `demo_trading_pairs(pair_symbol)`, joins them by ticker, and continues to use the old symbol-keyed order/reservation RPCs. The market loader's `attachMarketAssetMetadata()` maps by display symbol. This is not safe for duplicate tickers and cannot be treated as canonical pair_id UI.
- Do not partially switch the browser to the draft `canonical_demo_market` view: the canonical schema is not deployed, the view has no enabled Production candidates, and the order-entry, balances, open-orders, history, cancel and worker paths must cut over together behind a verified compatibility contract.
- Release gate remains closed: PR #75 is Draft/unmerged; Production remains SELECT-only; no migration, pair activation, merge, deployment, Cron/Auth/Worker change, or live order/wallet modification was performed.

## 2026-12-02 — Isolated browser pair_id adapter added (not cut over)

- Added `src/canonical-pair-trading.js`, a browser/CommonJS adapter that accepts immutable `pair_id` only for Market, Limit, TP/SL sell, Stop-Limit sell and cancellation RPCs. It rejects symbol-only identity and unsafe/non-positive decimal input.
- Adapter read paths cover enabled canonical pairs with freshness-checked CoinGecko quotes, canonical asset balances/reservations, open canonical orders and canonical trade history.
- Loaded the adapter before the existing main inline application script in `index.html`. This makes the adapter available as `window.DigiArzCanonicalTrading`; it does **not** replace or enable the legacy UI order paths.
- Added `tests/canonical-pair-trading.test.js`; the existing workflow runs `node --test tests/*.test.js`, so the new RPC contract checks are part of CI.
- Release remains blocked intentionally: the canonical schema and quotes are Draft-only and absent from Production. Switching the current forms, asset list, wallet, open orders, cancel actions and history before the matching schema/quote writer and workers are installed would break the existing app. No production flag is enabled and no live order/Cron path was touched.

- Initial adapter-test CI (#3195/#3196/#3197) exposed a test-harness mismatch: validation deliberately throws synchronously, while the first negative assertions incorrectly used `assert.rejects`. Updated those cases to `assert.throws` in commit `72578f5388fb1edf2a3067e24078cf583828917f`; the next CI run must confirm the corrected suite before the adapter stage is marked green.

## 2026-12-02 — مالکیت و مجوز انتشار نهایی

- مالک پروژه صریحاً تأیید کرد که پس از تکمیل پیاده‌سازی، عبور کامل از آزمون‌ها و بازبینی مستقل، تغییرات لازم Production و انتشار نهایی DigiArz انجام شود.
- این تأیید، مجوز اجرای فوری migration یا فعال‌سازی candidateها نیست؛ ترتیب release gateها پابرجاست: تکمیل pair_id end-to-end در UI و موتور، quote refresh canonical، harness منبع‌وفادار، پوشش کامل خرید/فروش سفارش‌های شرطی و Stop-Limit، آزمون امنیت/RLS و race، تطبیق migration ledger و بازبینی مستقل.
- تا عبور از gateها، Production فقط SELECT است؛ هیچ migration، DML، pair activation، merge، deploy یا تغییر Cron/Worker/Auth انجام نمی‌شود. پس از عبور از gateها، rollout باید مرحله‌ای، قابل پایش و دارای rollback plan باشد.
- این ثبت، دامنهٔ موافقت مالک با انتشار پس از تکمیل را مستند می‌کند و جایگزین شواهد تست یا بازبینی مستقل نیست.


## نتیجهٔ آزمون نهایی لغو TP/SL — 2026-12-02
- commit: `814a3aa1002659cbe4981e3a5b2ad446025fdb27`
- CI #3206 (run `46844463623`) با وضعیت **SUCCESS** پایان یافت؛ تمام ۳۸ مرحله موفق شدند.
- تست جدید لغو TP/SL پیش از trigger تأیید می‌کند parent و conditional هر دو لغو شوند و رزرو BASE بدون مصرف آزاد شود.
- این نتیجه فقط Draft/disposable PostgreSQL را پوشش می‌دهد. UI pair_id، parity کامل Production، بازبینی مستقل و rollout کنترل‌شده هنوز release gate هستند.
- هیچ Production write، migration، pair activation، merge، deploy یا تغییر Cron/Worker انجام نشد.


## تأیید CI مستندات — 2026-12-02
- commit مستندات: `0079618d608360939095ec5aa471d69fb7b31fdb`.
- CI #3207 (run `46844741115`) با وضعیت **SUCCESS** پایان یافت؛ job آزمون دقیق و تمام ۳۴ مرحلهٔ آن موفق شدند.
- این اجرا فقط تغییر مستندات را تأیید می‌کند؛ آزمون کد مربوط به لغو TP/SL همچنان CI #3206 روی commit کد `814a3aa1002659cbe4981e3a5b2ad446025fdb27` است.
- مانع‌های انتشار همچنان پابرجاست: اتصال کامل UI به pair_id، تطبیق منبع‌وفادار Production، تکمیل پوشش رفتارهای خرید شرطی، بازبینی مستقل و rollout مرحله‌ای.


## تکمیل snapshot وابستگی‌های Production — 2026-12-02 (فقط SELECT)
- تعریف دقیق `private.guard_active_account_writes()` از catalog ثبت شد؛ MD5 برابر `29b8e23c1de8eb4762a8cf1a9c9343ce` است. تابع `SECURITY DEFINER` با `search_path=''` است، فقط `postgres` مجوز EXECUTE دارد و هنگام درج، `profiles.is_active` را با `FOR SHARE` بررسی می‌کند.
- fingerprint دو helper دیگر نیز دوباره ثبت شد: `public.current_account_is_active()` برابر `d932cd1d0da21bb96bdc0a381f7dcbc3` و `public.get_demo_trading_fee_rate(text,text)` برابر `546d80d7105228ed97da26c5ed0c7b7f`؛ هر دو `SECURITY DEFINER` با `search_path=''` و فقط برای نقش‌های ثبت‌شده در ACL هستند.
- جدول `private.market_price_sync_requests` دارای سه ستون `request_id bigint NOT NULL`، `queued_at timestamptz NOT NULL DEFAULT now()` و `provider text NOT NULL DEFAULT 'CoinGecko'` است؛ تنها constraint آن PK روی `request_id` است.
- RLS روی جدول فعال است، FORCE RLS خاموش است، هیچ policy و trigger غیرسیستمی ندارد؛ ACL جدول فقط `postgres=arwdDxtm/postgres` است و schema `private` به `authenticated` فقط USAGE می‌دهد. بنابراین fixture باید این جداسازی دسترسی را دقیقاً حفظ کند و برای `authenticated` policy یا دسترسی مستقیم به جدول نسازد.
- این snapshot فقط از catalog و SELECT خوانده شد؛ هیچ دادهٔ صف، سفارش، کیف پول یا اطلاعات کاربر خوانده یا تغییر داده نشد.
- هنوز باید DDL/ACL کامل سایر وابستگی‌های توابع و تطبیق migration ledger انجام شود؛ این یافته به‌تنهایی harness را dependency-complete نمی‌کند.


## نتیجهٔ CI پس از افزودن guard منبع‌وفادار — 2026-12-02
- CI #3214 (`46847836380`) به‌دلیل fixture رقابت TP/SL شکست خورد: تست یک سفارش موجود را برای کاربری seed می‌کرد که از ابتدا غیرفعال بود؛ trigger واقعی Production به‌درستی درج سفارش را رد کرد.
- fixture اصلاح شد تا سفارش هنگام فعال بودن حساب ثبت شود و سپس حساب غیرفعال گردد؛ این وضعیت، غیرفعال‌شدن حساب پس از ثبت سفارش را بازسازی می‌کند.
- CI #3215 (`46848086512`) روی commit `269e7975d47c19e461d3658e9d6dc6199d803289` با وضعیت **SUCCESS** پایان یافت؛ هر ۳۸ مرحله موفق شدند.
- آزمون جدید parity نیز در مرحلهٔ «Execute live function snapshot collision harness» موفق شد: triggerهای INSERT روی `orders` و `trades` حساب غیرفعال را رد می‌کنند، حساب فعال اجازهٔ درج دارد و جدول صف خصوصی RLS/ACL مورد انتظار را حفظ می‌کند.
- این گام، یک وابستگی Production را دقیق‌تر در harness بازسازی می‌کند؛ هنوز DDL و ACL همهٔ جداول/توابع وابسته، UI pair_id، buy-side شرطی، migration ledger و بازبینی مستقل تکمیل نشده‌اند.
- هیچ Production write، migration، pair activation، merge، deploy یا تغییر Cron/Worker/Auth انجام نشد.


## تأیید CI نهایی adapter و اعتبارسنجی quote — 2026-12-02
- commit کد: `db270f22358922f0ab7b97cafa9d5110f81b12d7`؛ CI #3219 (run `46850209186`) با وضعیت **SUCCESS** پایان یافت.
- تمام ۳۴ مرحلهٔ اصلی و cleanup موفق شدند؛ شامل تست‌های exact-decimal/browser، قرارداد هویت ۵۶ دارایی، schema و lifecycle canonical، Market/Limit/TP-SL/Stop-Limit، cancellation و raceهای دو نشست، quote ingestion و تمرین refresh منبع‌محور.
- adapter بازار اکنون quote را فقط وقتی تازه و قابل معامله می‌داند که provider برابر CoinGecko، `provider_asset_id` دقیقاً برابر `base_coingecko_id`، قیمت finite و مثبت، و timestamp داخل بازهٔ تازگی باشد. تست منفی برای quote قدیمی، ID نامنطبق، Infinity و صفر اضافه شده است.
- این نتیجه فقط Draft و PostgreSQL دورریختنی را تأیید می‌کند. مرور کد `index.html` همچنان نشان می‌دهد UI اصلی از جدول‌ها و RPCهای ticker-keyed استفاده می‌کند؛ adapter هنوز به فرم‌های بازار/سفارش، موجودی، لغو و تاریخچه متصل نشده است.
- release gate همچنان بسته است: canonical schema/quote writer در Production نصب نیست؛ ۱۱۸۲ candidate فقط Draft هستند؛ ۷۹۹ دارایی از موجودی ممیزی‌شده هنوز pair ندارند؛ پوشش شرطی buy-side، harness کامل DDL/ACL/RLS/dependencies، اتصال quote refresh، تطبیق migration ledger و بازبینی مستقل باقی‌اند.
- هیچ Production write، migration، pair activation، merge، deploy یا تغییر Cron/Worker/Auth انجام نشد.


## اصلاح اجباری تطابق quote و pair — 2026-12-02
- بازبینی امنیت هویت نشان داد `canonical_market_quotes.provider_asset_id` تا پیش از این فقط در adapter مرورگر با `base_coingecko_id` مقایسه می‌شد و خود schema رابطهٔ اجباری در DB نداشت.
- در Draft schema قید `FOREIGN KEY (pair_id, provider_asset_id) REFERENCES canonical_demo_pairs(pair_id, base_coingecko_id)` افزوده شد؛ بنابراین حتی RPCهای سرور هم نمی‌توانند quote با CoinGecko ID متعلق به دارایی دیگر را به pair ثبت کنند.
- آزمون relational constraint اکنون دو حالت را جدا می‌کند: duplicate provider برای pair باید با unique key رد شود؛ provider جدید با CoinGecko ID نامنطبق باید با FK رد شود.
- اجرای اولیهٔ CI #3222 خطای fixture تست را آشکار کرد (provider یکسان باعث شد unique key پیش از FK خطا دهد). fixture با provider دوم اصلاح شد؛ هیچ نقص Production یا تغییر دادهٔ واقعی رخ نداد.
- CI #3223 (run `46851471094`) روی commit `da36d69862c5cf02e70d0ff9d70f99a21f8bc8b5` با نتیجه **SUCCESS** پایان یافت؛ هر ۳۴ مرحلهٔ اصلی و cleanup موفق شدند. مراحل relational constraint، quote ingestion، schema rehearsal، Market/Limit، TP/SL، Stop-Limit، لغو و race دو نشست همگی سبز هستند.
- این نتیجه Draft/disposable PostgreSQL را تأیید می‌کند، نه نصب Production یا اتصال کامل UI. موانع انتشار پابرجاست: اتصال end-to-end UI pair_id، buy-side conditional/Stop-Limit، harness منبع‌وفادار کامل و تطبیق migration ledger، بازبینی مستقل و rollout مرحله‌ای.
- هیچ Production write، migration، pair activation، merge، deploy یا تغییر Cron/Worker/Auth انجام نشد.


## تأیید نهایی CI #3224 — 2026-12-02
- run `46851789776` روی commit `d28c83c15cc4eb290b29247b0176c554ab56f90a` با نتیجه **SUCCESS** پایان یافت.
- هر ۳۴ مرحلهٔ اصلی و cleanup موفق شدند؛ از جمله قید FK تطابق pair و CoinGecko ID، lifecycle سفارش‌ها، دو نشست و raceهای Limit/TP-SL/Stop-Limit، current Limit RPC duplicate-ticker fixture و source-pinned canonical quote refresh rehearsal.
- این فقط تأیید branch و PostgreSQL دورریختنی است. بررسی UI همچنان مسیر ticker-keyed در `index.html` را نشان می‌دهد؛ canonical adapter بارگذاری شده اما فرم‌های فعلی، کیف‌پول، تاریخچه، لغو و بازار هنوز به آن cutover نشده‌اند.
- Buy-side conditional و Stop-Limit هنوز در SQL Draft پشتیبانی نمی‌شوند. Migration ledger/source-faithful ACL/RLS/dependency audit و بازبینی مستقل نیز باقی‌اند.
- PR #75 باز و Draft است؛ هیچ Production write، migration، pair activation، merge، deployment یا تغییر Cron/Worker/Auth انجام نشده است.


## 2026-12-03 — latest branch and live Production gate verification (read-only)

- PR #75 head `bc7b1d9576d1d5caaf8a2204c66cbe8bee2a03e5` completed both Push and Pull Request Exact decimal workflow runs successfully: `47037010632` and `47037018585`. Each exact-head job completed all 38 substantive test steps plus cleanup (42/42 recorded steps including setup/cleanup); no failed steps.
- PR remains open and Draft; no merge or deployment occurred.
- Fresh Supabase project metadata confirms `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.018`, region `us-west-2`.
- Fresh migration ledger still has 55 applied versions through `20261121050216`. A fresh table inventory reports 34 tables and no canonical pair/quote/order/balance relations. Production trading remains ticker-keyed.
- Fresh issue checks: 2 public SECURITY DEFINER RPCs executable by `anon`, 23 authenticated-executable SECURITY DEFINER functions, leaked-password protection disabled, and 11 RLS init-plan performance findings. Catalog-only inspection confirms the two anon grants; no grants or Auth/RLS settings were changed. These require function-by-function intent review, not blanket revocation.
- UI still uses ticker-keyed market, chart, order-entry, cancellation, wallet, open-order and history paths. The fail-closed UI guard remains required until the complete pair_id lifecycle and shared reservation cutover are implemented and independently reviewed.
- Outstanding release blockers: exact source-faithful DDL/ACL/RLS/helper/trigger harness; canonical base-asset balance reconciliation; full canonical UI lifecycle; buy-side TP/SL and Stop-Limit parity; canonical quote refresh/worker source integration; 55-version replay-set rehearsal; independent security review; rollback rehearsal.
- Production was queried read-only. No SQL writes, migrations, pair activations, order-engine/Cron/Worker changes, Auth/RLS/grant changes, merge, or deploy were performed.


## 2026-12-03 — Production table catalog fixture and exact-head CI

- Captured a fresh schema-only snapshot from PostgreSQL catalogs (no user/business rows) for 11 Production trading tables: profiles, wallets, orders, trades, asset_balances, order_reservations, conditional_orders, market_prices, demo_trading_pairs, transactions, and demo_trading_fees.
- Snapshot file: `supabase/tests/fixtures/live_trading_table_catalog_2026-12-03.json`. It records columns/types/defaults, constraints, indexes, non-internal triggers, RLS flags, policies, and table ACLs. The capture confirms all listed user/financial tables have RLS enabled; legacy identity remains ticker-keyed (orders/trades.symbol, asset_balances.asset, order_reservations.asset, market_prices.symbol, demo_trading_pairs.pair_symbol).
- Added `tests/live-trading-catalog-fixture.test.js` to guard the dated fixture, key identity columns, RLS coverage, and schema metadata. The test runs in the existing `node --test tests/*.test.js` CI step.
- Exact commit `089bce3ac15afdbe4969cf1397eaf3f7a6755714` completed GitHub Actions run `47039115669` with **SUCCESS**; all 42 recorded steps succeeded, including the new fixture test, 56-asset identity matrix, canonical order/quote rehearsals, shared USDT cross-ledger integration and two-session entry race, plus existing Market/Limit/TP-SL/Stop-Limit race regressions.
- This snapshot is schema evidence, not an executable production dump or a complete dependency harness. It does not include every referenced schema, extension, sequence, role, function, edge function, cron definition, or worker dependency. Continue source-faithful reconstruction and replay in disposable PostgreSQL only.
- No Production object or data was changed; no migration, grant, Auth/RLS setting, Cron/Worker, pair activation, merge, or deployment was performed.


## Correction — conditional order scope as of 2026-12-03

The earlier notes above that say all buy-side Stop-Limit behavior is unsupported are superseded by the Draft implementation added before this checkpoint:

- `supabase/drafts/2026-12-02_canonical_stop_limit_buy_v2.sql` implements pair_id-based buy and sell Stop-Limit placement, reservation transfer to the child limit order, execution and cancellation lifecycle.
- `supabase/tests/canonical_stop_limit_buy_v2_integration.sql` exercises buy-side reservation in USDT, parent-to-child transfer, four-slice fills, invalid trigger/limit relationships, and partial-fill cancellation/history reconciliation.
- The current PostgreSQL 17 CI workflow executes this integration file in its canonical demo-trading rehearsal. Exact-head run `47039115669` passed.
- **Still unsupported:** buy-side TP/SL conditional exits. The existing conditional-exit draft is intentionally sell-side only for spot long-position exits. Do not silently add buy TP/SL without specifying whether it represents short-position cover, a new buy entry, or margin/futures behavior. If launch scope remains spot-only, explicitly exclude buy-side TP/SL from the release contract; otherwise define and test the position/reservation semantics first.

This correction does not change the remaining release gates: atomic UI pair_id lifecycle, shared base-asset reconciliation, source-faithful schema/dependency harness, canonical quote/worker cutover, migration replay rehearsal, exchange coverage, independent review and rollback rehearsal.
