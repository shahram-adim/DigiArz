# Venue ledger PostgreSQL Stage C plan — 2026-12-10

## Status and boundary

Design-only implementation plan for the next isolated validation stage. This document does not change application code, Production schema, RPCs, migrations, permissions, Cron, order-engine behavior, or asset activation. It is not authorization to submit or settle orders.

Target remains PR #82 on `feat/kifpool-venue-readonly-preflight-2026-12-06`, Open + Draft + Unmerged.

## What already exists (do not duplicate)

- Pure venue preflight adapter, exact-decimal size-specific gate, explicit-policy selector, and immutable review-only execution plan.
- `bindVenuePlanToLedgerReview` binds a review-only plan to a matching ledger intent, including canonical pair/base/quote identities, side, quantity, idempotency key, venue identity, timestamp freshness, and SHA-256 snapshot evidence.
- Existing isolated reservation-ledger unit tests and disposable PostgreSQL 17 CI cover generic reservation conservation, buy/sell market settlement, Limit partial fills/cancel-release, Stop-Limit handoff, and concurrency against captured Production-shaped RPC snapshots.
- The existing captured-RPC suite is scalar-price parity evidence only; it does not prove venue snapshot consumption.

## Stage C objective

Add a **separate disposable PostgreSQL fixture** that tests venue-evidence binding and accounting invariants without invoking the captured Production RPCs. The fixture must model only the minimum intent/reservation/fill evidence needed to prove that one immutable review plan is bound to one order intent and one venue snapshot.

## Proposed isolated fixture boundary

Use a dedicated schema such as `venue_fixture` created only inside a fresh CI PostgreSQL database. Do not add tables or columns to `public`, `auth`, or `private`; do not install or call `execute_demo_trade`, `process_limit_orders`, or any Supabase RPC.

Fixture records should be immutable after insertion and include:

- intent: fixture order ID, idempotency key, canonical pair ID, base/quote asset IDs, side, requested base quantity;
- venue evidence: provider, exact venue symbol, provider event timestamp, observed-at timestamp, snapshot SHA-256, policy ID;
- applied rules: quantity step, price step, min/max quantity and funds where known;
- reservation: asset, reserved amount, consumed amount, released amount;
- fills: fill index, base quantity, quote quantity, exact price, quote fee, snapshot hash.

The fixture must reject duplicate idempotency keys, duplicate fill indexes, mismatched canonical pair or asset identities, mismatched provider/symbol/hash/timestamp, stale/future snapshots, and arithmetic that does not reconcile. Use PostgreSQL `numeric` with explicit scale/precision and constraints; tests must not rely on floating-point types.

## Required tests

1. Matching fresh review plan binds to exactly one fixture intent; no dispatch/submission fields are enabled.
2. Same idempotency key cannot bind to a second order.
3. Wrong canonical pair, base/quote asset, side, quantity, provider, symbol, timestamp, or snapshot hash is rejected.
4. Missing, stale, and future provider timestamps are rejected.
5. Reservation conservation: reserved = consumed + released + remaining; no negative or over-consumed amount.
6. Partial fills across multiple book levels reconcile requested, filled, and remaining base quantity; quote totals and quote-denominated fees reconcile exactly.
7. Duplicate fill index or duplicate evidence insertion is rejected.
8. Any invalid fill leaves the fixture transaction unchanged (rollback assertion).
9. Concurrent duplicate-intent attempts yield one accepted fixture intent and one deterministic conflict.
10. All tests run solely against a newly created disposable PostgreSQL database in CI.

## Implementation and review sequence

- First add the fixture SQL and shell/Node harness under `supabase/tests/` and `scripts/`, with unmistakable `TEST ONLY` headers.
- Add a separate CI job/database (or a separately named disposable database in the existing PostgreSQL 17 service). Never point it at configured Supabase credentials or project URLs.
- Run the new fixture tests and the existing reservation workflow; preserve the existing order-engine and Cron paths unchanged.
- Inspect workflow logs and confirm the exact branch SHA and all required checks before claiming success.
- Only after Stage C passes, prepare a separate read-only schema/RPC parity proposal. Stop before any Production migration, RPC replacement, engine/Cron change, pair activation, merge, or deployment.

## Hard stops

No provider order-entry clients, credentials, network dispatch, Supabase client, Production RPC invocation, Production connection string, secrets, migrations, grants, or writes are permitted in Stage C. A passing fixture is not Production readiness and does not authorize pair activation.
