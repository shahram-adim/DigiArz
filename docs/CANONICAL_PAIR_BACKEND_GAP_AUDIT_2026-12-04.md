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
4. The 2026-12-04 read-only live fingerprint found 0 of 8 canonical relations and 0 of 9 canonical RPCs. The remote migration ledger contained 59 applied entries; no applied migration name contained `canonical` or `pair_id`.

## CI checkpoint — 2026-12-05

- PR head: `d56a6ae8b137b717be732cf2c9ae493b4bd808b2`.
- Exact-decimal / integration workflow run 47477504305: completed successfully, 34/34 steps, 0 failed.
- Lock-scope workflow run 47477504286: completed successfully.
- The Outbox two-session test now selects the fixture by its unique `event_key`, rather than treating an order identifier as the outbox row identifier.
- The workflow includes disposable PostgreSQL rehearsals for canonical schema/RLS, Outbox claiming, Market intake idempotency, owner-scoped idempotency, provider-native identity mapping, and Toman history concurrency.
- These green checks validate the isolated CI fixtures and adapter contract only. They do not deploy or validate canonical backend objects in Supabase Production.

## Required next gates (no Production execution)

- Reconcile authoritative migration sources and applied-version history before any deployment proposal.
- Specify exact canonical table/RPC contracts, return shapes, constraints, indexes, RLS and grants.
- Expand disposable PostgreSQL rehearsals to cover full ledger invariants, order/cancel/trigger races, rollback and mapping conflict handling.
- Perform an explicitly approved read-only Production fingerprint and compare it with the rehearsed contract.
- Keep adapter unloaded and PR #77 Draft/unmerged until every gate passes and the owner separately authorizes any deployment.

No database, migration ledger, cron, worker, order engine, wallet, balance, user data, or Production permission was changed by this checkpoint.
