# Exact-decimal schema parity manifest — 2026-12-05

## Purpose and evidence boundary

This is a **recovery-snapshot manifest**, not a declaration of current Production parity and not a migration. It records catalog-only metadata recovered from the existing `DigiArz-Recovery-Test` project (`zrriqwyolcjhbappocuw`, PostgreSQL 17.11.0.019). The repository handoff records successful restore run `44298621534` and a schema inventory on 2026-11-21. The recovery workflow restored with `--no-owner --no-acl`; therefore restored ownership and ACL/grant metadata are not authoritative. The snapshot may also be older than the current Production schema.

The inspection used table/catalog metadata (`list_tables` verbose and read-only `pg_catalog` queries) only. No table rows, account records, balances, orders, trades, reservations, transactions, or secrets were queried or used. The recovery database was not modified. No Production database was queried or modified in this step.

## Recovered table structure — core financial dependency set

| Table | Recovered structure / types | Constraints and indexes observed | Evidence state |
|---|---|---|---|
| `profiles` | `id uuid`, `email text NULL`, `created_at timestamptz NULL DEFAULT now()`, `is_active boolean NOT NULL DEFAULT true`, `deactivated_at timestamptz NULL` | PK `id` | Recovery catalog only; base migration source still not found |
| `orders` | `id uuid`, `user_id uuid`, `symbol text`, `side text`, `order_type text DEFAULT 'market'`, `amount numeric(24,8)`, `price numeric(24,8) NULL`, `status text DEFAULT 'pending'`, `created_at timestamptz NULL DEFAULT now()`, `filled_amount numeric DEFAULT 0`, `remaining_amount numeric` | PK `id`; unique `(id,user_id)`; checks for amount/filled/remaining accounting, positive amount/price, side/type/status, limit price required; partial index for active Limit orders | Recovery catalog only; source migrations contain later constraints/alterations but not complete base DDL |
| `order_reservations` | `id uuid`, `order_id uuid`, `user_id uuid`, `asset text`, `reserved_amount numeric`, `released_amount numeric DEFAULT 0`, `status text DEFAULT 'reserved'`, timestamps, `consumed_amount numeric DEFAULT 0` | PK `id`; composite FK `(order_id,user_id) -> orders(id,user_id)` ON DELETE CASCADE; accounting/amount/status checks; unique order index; user/status index | Recovery catalog only; base migration source still not found |
| `wallets` | `id uuid`, `user_id uuid`, `balance_usdt numeric(24,8) DEFAULT 200`, `balance_irr numeric(24,0) DEFAULT 1000000000`, `created_at timestamptz NULL DEFAULT now()` | PK `id`; unique `user_id`; nonnegative balances check | Recovery catalog only; widening fixture is materially incomplete (only a single balance column) |
| `asset_balances` | `id uuid`, `user_id uuid`, `asset text`, `balance numeric(28,8) DEFAULT 0`, timestamps | PK `id`; unique `(user_id,asset)`; uppercase asset and nonnegative balance checks | Recovery catalog only; fixture covers only selected structure |
| `trades` | `id uuid`, `user_id uuid`, `symbol text`, `side text`, `amount numeric(24,8)`, `price numeric(24,8)`, `created_at timestamptz NULL DEFAULT now()`, `order_id uuid NULL` | PK `id`; FK `order_id -> orders(id)` ON DELETE SET NULL; positive amount/price and valid side checks; order/created index | Recovery catalog only; fixture is not full base DDL |
| `transactions` | `id uuid`, `user_id uuid`, `currency text`, `amount numeric(24,8)`, `transaction_type text`, `description text NULL`, `created_at timestamptz NULL DEFAULT now()` | PK `id`; non-zero amount check | Recovery catalog only; widening fixture is materially incomplete (only amount column) |
| `conditional_orders` | UUID keys; symbol/side/order_kind; unconstrained numeric trigger/amount/executed/limit fields; lifecycle timestamps/status/attempt fields | PK; unique parent order; FKs to parent/child orders; status/kind/side/symbol/amount/price/attempt checks; pending/child/user indexes | DDL, RLS and some grants are also present in TP/SL and Stop-Limit migrations |
| `demo_trading_pairs` | `pair_symbol text`, `base_coingecko_id text`, `quote_asset text DEFAULT 'USDT'`, `is_enabled boolean DEFAULT true`, timestamps | PK pair symbol; unique base id; FK to `crypto_assets(coingecko_id)`; symbol/quote checks | Recovery catalog only for full definition |
| `market_prices` | `symbol text`, `price numeric(38,18)`, `source text`, `updated_at timestamptz DEFAULT now()` | PK symbol; positive price check | Precision migration `20261115125926_expand_market_price_precision_for_micro_assets.sql` is a checked-in source for widening price precision |
| `demo_trading_fees` | `quote_asset text`, `maker_fee_rate numeric(10,8)`, `taker_fee_rate numeric(10,8)`, enabled flag, timestamp | PK quote asset; symbol and 0..0.05 fee checks | Recovery catalog only for full definition |

## Recovered account guard and helper definitions

The recovery catalog reports exactly three non-system account-guard triggers in this financial set:

- `guard_active_account_orders`: BEFORE INSERT on `public.orders`
- `guard_active_account_trades`: BEFORE INSERT on `public.trades`
- `guard_active_account_transactions`: BEFORE INSERT on `public.transactions`

All execute `private.guard_active_account_writes()`. The recovered function body selects `profiles.is_active` for `NEW.user_id` with `FOR SHARE`, raises an exception if the account is not active, and returns `NEW`. The recovered definition is SECURITY DEFINER with an empty search_path. This is important new evidence versus the earlier repository-only search, which found only the no-op fixture stub.

The recovered `public.current_account_is_active()` reads the caller's profile using `auth.uid()`, returns false when no active profile exists, and is SECURITY DEFINER with an empty search_path.

The recovered `public.get_demo_trading_fee_rate(text,text)` validates maker/taker, reads the enabled row from `public.demo_trading_fees`, and raises when no fee configuration exists. It is SECURITY DEFINER with an empty search_path.

**Caveat:** these are catalog definitions from the restored recovery project, not a fresh Production catalog read. Their bodies are strong leads for source reconciliation, but they must be compared with current migration history and a current authorized Production schema-only export before they are copied into a source-faithful test. The recovery restore omitted owner/ACL; the reported restored owner `postgres` is not a Production ownership assertion.

## RLS and policy observations

RLS was enabled (not forced) on all eleven financial tables listed above. Recovered policies included owner-scoped SELECT policies for orders, trades, asset balances, transactions, wallets, profile, and reservations; public/anonymous read policy for enabled demo trading pairs; and an authenticated owner-read policy for conditional orders. Policy expressions are preserved in the catalog evidence, but the recovery snapshot is not a source-of-truth for current grants or policy parity.

## Direct implications for the current widening fixture

The file `supabase/tests/exact_decimal_type_widening_setup.sql` is not a complete financial schema bootstrap:

1. Its `wallets` and `transactions` tables each contain only a single column; recovered schema has complete identity, ownership, currency/type, timestamps, and balance fields plus constraints.
2. Its `profiles` table omits email and deactivation metadata.
3. It uses `current_account_is_active() RETURNS true` and a no-op `private.guard_active_account_writes()`, whereas the recovered snapshot contains real active-profile lookup and a row-share guard.
4. It has no transactions guard trigger, whereas the recovered snapshot has one.
5. Its catalog snapshot is generated from the same synthetic fixture and therefore proves only that the widening operation preserves that fixture's selected objects; it does not prove Production parity.

## Remaining parity gates

- Recover authoritative base DDL and migration provenance for `profiles`, `orders`, `order_reservations`, `wallets`, `asset_balances`, `trades`, `transactions`, `demo_trading_pairs`, `market_prices`, and `demo_trading_fees`.
- Reconcile the three recovered trigger definitions and helper function bodies against the current Production catalog through an approved schema-only channel; do not inspect user rows.
- Reconcile all function/table owners, SECURITY DEFINER/search_path, EXECUTE/table ACLs and default privileges from authoritative migrations/current Production metadata. Recovery ownership/ACLs are excluded.
- Compare every constraint, index, trigger, policy, RLS flag, column type/default/nullability and FK in the disposable PostgreSQL 17 bootstrap against the reconciled source manifest.
- Keep the widening fixture and worker integration fixtures explicitly labelled partial until those checks pass. Do not run candidate financial lifecycle tests against a guessed or incomplete schema.

## Safety and release status

This manifest is documentation only. No Production SQL, migration, schema, policy, grant, trigger, RPC, cron, worker, user data, or financial record was changed. No new project/branch/infrastructure was created. PR #77 remains Draft and unmerged. Exact-decimal rollout remains **BLOCKED** pending authoritative parity and explicit release approval.

## Additional archived live-catalog evidence located — 2026-12-05

A further source search located two pre-existing archival fixtures on PR #75 branch
`audit/56-asset-reconciliation-clean-2026-12-02`:

- `supabase/tests/fixtures/live_trading_table_catalog_2026-12-03.json`
  (blob `29ee006816faab1e1202be669c3e82b22f74fa01`), captured
  `2026-12-03T04:57:48.946091+00:00` from read-only PostgreSQL catalogs for project
  `gfoaubfilhttnwjykaox`. It records 11 financial tables, 85 columns, 54
  constraints, 23 indexes, 12 policies, per-table RLS flags, table ACL strings,
  and trigger DDL where present. All 11 listed tables have RLS enabled and
  `force_rls=false` in this snapshot.
- `supabase/tests/fixtures/live_trading_helper_snapshot_2026-12-02.sql`
  (blob `aa3c9fccfbb1853c66ae5a2dbdb8da15312f9eda`), captured from catalog
  SELECT on 2026-12-02. It contains the captured helper definitions for
  `current_account_is_active()`, `get_demo_trading_fee_rate(text,text)`,
  and `private.guard_active_account_writes()`. The latter performs a profile
  `FOR SHARE` lookup and rejects missing/inactive accounts.
- `supabase/tests/fixtures/live_production_function_snapshot_2026-12-02.sql`
  (blob `1581685692ca55c60b685dbc7b89c2e899a991f7`) contains captured live
  financial RPC/worker function definitions for review and drift comparison.

This materially improves the evidence set: unlike the 2026-11-21 Recovery-Test
restore, these are explicitly documented as catalog-only snapshots from the
Production project, and the table catalog includes ACL strings and trigger
definitions. They are still **historical snapshots**, not a fresh 2026-12-05
Production export and not a dependency-ordered DDL bootstrap. The table catalog
contains table/column/constraint/index/policy/ACL metadata but does not by itself
reconstruct every schema object, extension, role, owner, sequence, trigger
dependency, or default privilege. The captured function files likewise require
their exact dependent objects and role context before replay.

### Immediate source-parity conclusions
- The catalog fixture provides a concrete 2026-12-03 reference for the 11 core
  financial tables; the helper/function fixtures provide captured definitions
  from 2026-12-02. This supersedes the narrower statement that only the
  Recovery-Test snapshot is available, but it does not supersede the requirement
  for current authorized schema-only reconciliation.
- The 2026-12-03 table catalog shows actual base definitions that differ
  materially from reduced CI fixtures, including full `profiles`, `orders`,
  `wallets`, `transactions`, and `order_reservations` structures.
- The archived catalog and function snapshots are suitable inputs for a
  reviewed disposable PostgreSQL bootstrap after missing dependencies and
  provenance are reconciled. They have not yet been replayed here; no
  source-faithful integration result is claimed.

### Safety
These files were fetched from an existing Draft PR branch for inspection only.
No Production or Recovery-Test query/write was made in this step, no archival
SQL was executed, no business rows were read, and no migration, permission,
Cron/Worker/order-engine, merge, or publish action occurred.

## Disposable catalog bootstrap added — 2026-12-05

- Added `supabase/tests/fixtures/production_catalog_bootstrap_2026-12-03.sql`.
  It reconstructs the 11 captured financial tables in FK dependency order from
  the archived column/default/nullability/constraint metadata; then restores
  the captured secondary indexes, helper functions, RLS flags, policies, and
  three active-account triggers. It uses empty synthetic `auth.users` and a
  minimal `crypto_assets(coingecko_id text)` external-FK stub only.
- Added `supabase/tests/production_catalog_bootstrap_verify.sql` to assert
  11 tables, 85 columns, 64 constraints, 11 policies, 11 enabled/non-forced
  RLS flags, three triggers, and the captured `FOR SHARE` account guard.
- Added a PostgreSQL 17 disposable CI step to run this bootstrap and verifier.
  CI run for the latest bootstrap commit is pending/in progress; no success
  is claimed until the exact-head run completes.
- Important limitation: this is a **catalog-derived structural rehearsal**,
  not a complete Production-equivalent database. It deliberately does not
  replay source owners, ACLs, default privileges, all Supabase roles/extensions,
  the full `crypto_assets` table, or every external dependency. The stub is
  only to satisfy the captured FK during table creation. Do not use this
  bootstrap as a migration or as proof of complete grants/RLS execution parity.
- No application rows or financial records were copied. All SQL is intended
  only for the disposable PostgreSQL 17 CI database.

### First PostgreSQL 17 bootstrap CI finding
- The first rehearsal successfully created all captured tables, indexes, helper functions,
  RLS policies, and three triggers. The verifier then failed only because its textual
  assertion searched for uppercase `FOR SHARE`, while the captured function body is
  lowercase. This was a verifier case-sensitivity defect, not a DDL/bootstrap failure.
- Corrected the assertion to use case-insensitive matching in
  `supabase/tests/production_catalog_bootstrap_verify.sql`.
- The corrected exact-head CI run has not yet been observed. Keep this rehearsal
  unverified until the rerun passes.

### Corrected catalog-bootstrap CI result — 2026-12-05
- Exact-head workflow run: `47525567155` — **SUCCESS**.
- PostgreSQL 17 disposable bootstrap and verifier: **SUCCESS**.
- All remaining exact-decimal, captured worker, settlement, migration-safety,
  canonical-pair, two-session race, and account-guard lock-cycle steps in that
  workflow: **SUCCESS**.
- Independent Day 12 Stop-Limit lock-scope workflow run: `47525566973` —
  **SUCCESS**.
- Verified archived catalog counts from the JSON itself: 11 tables, 85 columns,
  64 constraints, 24 index definitions, 11 policies, and 3 triggers. These are
  the snapshot's actual counts; earlier shorthand figures of 54/23 should not
  be reused.
- This proves the archived catalog-derived bootstrap can be created and its
  listed invariants verified in disposable PostgreSQL 17. It does **not** prove
  full Production parity: ownership, grants/ACLs, default privileges, external
  dependencies, complete Supabase role context, and current live schema drift
  remain outside this fixture. Exact-decimal rollout therefore remains blocked.
