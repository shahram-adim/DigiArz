# Canonical pair adapter — backend contract gap audit

Date: 2026-12-04
Scope: repository-source review only; no Supabase connection or Production changes.

## Verified PR scope

PR #77 adds the isolated browser adapter and tests only. It intentionally adds no SQL migration, canonical table, RPC, grant, RLS policy, worker, or UI cutover. The adapter must remain dormant.

## Adapter contract extracted from src/canonical-pair-trading.js

### Tables read by the adapter

- `canonical_demo_pairs`
- `canonical_market_quotes`
- `crypto_assets`
- `canonical_asset_balances`
- `canonical_order_reservations`
- `canonical_demo_orders`
- `canonical_conditional_orders`
- `canonical_stop_limit_orders`
- `canonical_demo_trades`

### RPCs called by the adapter

- `get_my_demo_wallet_summary`
- `place_canonical_market_order`
- `place_canonical_limit_order`
- `place_canonical_conditional_exit`
- `place_canonical_stop_limit_order`
- `place_canonical_stop_limit_sell`
- `cancel_canonical_limit_order`
- `cancel_canonical_conditional_order`
- `cancel_canonical_stop_limit_order`

The adapter also requires authenticated `auth.getUser()` and expects RPC success payloads to include `success: true`.

## Findings and limits

1. PR #77 itself supplies none of the SQL/backend objects above. Its green CI proves isolated adapter/test behavior, not compatibility with deployed Supabase.
2. The checked-in migration inventory and reconciliation report document material source/ledger drift: 55 applied entries were reported in the 2026-11-22 snapshot, 40 local migration files, and 17 applied migrations without local SQL source at that time. The inventory explicitly warns against `supabase db push` or speculative migration-history repair.
3. Existing legacy financial RPCs and tables are not evidence that the canonical `pair_id` contract exists. Do not infer compatibility by similar purpose or names.
4. This repository-only review does not prove whether any canonical objects exist in the live database today. That requires a separately approved, read-only schema/RPC fingerprint against Supabase.

## Required next gates (no Production execution)

- Recover/reconcile authoritative migration sources and applied-version history.
- Produce a canonical schema/RPC contract with exact signatures, return shapes, constraints, indexes, RLS and grants.
- Rehearse the full candidate on disposable PostgreSQL 17, including ledger invariants, concurrent order/cancel/trigger paths and rollback.
- Perform an approved read-only Production fingerprint and compare it with the rehearsed contract.
- Keep adapter unloaded and PR Draft until every gate passes and the owner separately authorizes any deployment.

No database, migration ledger, cron, worker, order engine, wallet, balance, user data, or Production permission was changed by this audit.
