# Canonical pair backend — live read-only fingerprint

Date: 2026-12-04
Project: `gfoaubfilhttnwjykaox`
Scope: catalog-only SELECT queries plus repository inspection. No DDL, DML, migration, grants, cron, worker, or financial-data writes were issued.

## Result: canonical backend is not deployed

A read-only PostgreSQL catalog query checked the exact relation and function names used by `src/canonical-pair-trading.js`.

- Canonical relations found: **0 of 8**:
  - `canonical_demo_pairs`
  - `canonical_market_quotes`
  - `canonical_asset_balances`
  - `canonical_order_reservations`
  - `canonical_demo_orders`
  - `canonical_conditional_orders`
  - `canonical_stop_limit_orders`
  - `canonical_demo_trades`
- Canonical RPCs found: **0 of 9**:
  - `get_my_demo_wallet_summary`
  - `place_canonical_market_order`
  - `place_canonical_limit_order`
  - `place_canonical_conditional_exit`
  - `place_canonical_stop_limit_order`
  - `place_canonical_stop_limit_sell`
  - `cancel_canonical_limit_order`
  - `cancel_canonical_conditional_order`
  - `cancel_canonical_stop_limit_order`

The catalog query also confirmed that `supabase_migrations.schema_migrations` exists. A separate read-only query returned **59 applied migration entries**. The latest 12 include:
- `20261204085510` — `add_vault_backed_toman_refresh_scheduler`
- `20261204085216` — `widen_toman_price_precision_preserve_view`
- `20261203213116` — `add_atomic_toman_refresh_lease`
- `20261203213113` — `add_atomic_toman_market_history_writer`

No applied migration name contains `canonical` or `pair_id`.

## Repository comparison

- The current `main` tree contains **40** SQL files under `supabase/migrations/`.
- GitHub code search on `main` returned no matches for all 9 canonical RPC names and all 8 canonical relation names.
- PR #77 contains the isolated browser adapter only; it has no canonical SQL implementation.

## Decision

This is now a confirmed live-backend blocker, not merely an unverified repository concern. The adapter must remain unloaded and PR #77 must remain Draft/unmerged. Do not write a speculative migration against the live database: canonical ledger semantics, reservation invariants, settlement rules, RPC return contracts, RLS, and grants must first be designed and rehearsed against a disposable PostgreSQL 17 database.

## Safe next steps

1. Specify the canonical tables and constraints from the adapter callsites and existing financial ledger invariants.
2. Design all 9 RPC signatures and transactional behavior, including concurrency and cancellation/trigger races.
3. Build a separate Draft backend implementation branch, not a Production migration.
4. Reconcile the existing 59-entry remote migration ledger against the 40-file local source set before proposing any deployment.
5. Run isolated PostgreSQL 17 schema, security, accounting, and concurrency tests; keep the browser adapter dormant until those pass.

**Safety confirmation:** Only read-only catalog and migration-ledger SELECT statements were run. No Production objects, migration history, cron schedules, workers, orders, trades, reservations, wallets, balances, or user records were modified.
