# Venue ledger Stage C — isolated PostgreSQL fixture

Date: 2026-12-11
Status: implementation submitted for CI validation; no Production integration.

## Scope
This stage adds a dedicated `venue_fixture` schema created only inside a fresh PostgreSQL 17 GitHub Actions service. It is independent of the captured Production-shaped RPC schema and does not import or invoke `execute_demo_trade`, `process_limit_orders`, Supabase clients, secrets, or provider order-entry APIs.

## Assertions
- Immutable canonical intent identity and unique idempotency key.
- Provider/symbol identity, provider event and observation timestamps, SHA-256 format, explicit policy ID, and known quantity/price increments.
- Reject stale/future snapshots and missing/invalid identity or rules.
- Exact numeric reservation conservation across consumed, released, and remaining amounts.
- Buy and sell-side partial fills with quote-denominated fees and provider-fill idempotency.
- Reject duplicate fill indexes, snapshot-hash mismatch, and fills exceeding remaining intent/reservation.
- Verify a failed fill leaves both fill count and reservation accounting unchanged.
- Concurrent duplicate intent submissions admit exactly one row.

## Safety
The CI workflow starts a disposable `postgres:17` service and connects only to its local `venue_stage_c_test` database. No Supabase URL, Production credentials, RPC, migration, grant, Cron, order engine, asset activation, deployment, or merge is involved. A green Stage C fixture is test evidence only; it is not Production readiness or permission to dispatch orders.
