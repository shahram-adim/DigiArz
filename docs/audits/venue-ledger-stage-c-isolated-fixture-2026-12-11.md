# Venue ledger Stage C — isolated PostgreSQL fixture

Date: 2026-12-11
Status: isolated fixture passed CI; no Production integration.

## Scope
This stage adds a dedicated `venue_fixture` schema created only inside a fresh PostgreSQL 17 GitHub Actions service. It is independent of the captured Production-shaped RPC schema and does not import or invoke `execute_demo_trade`, `process_limit_orders`, Supabase clients, secrets, or provider order-entry APIs.

## CI evidence
- PR #85 head: `62dda5092c180fa36407a97b2b254f14119c8c84`.
- Pull-request workflow run `48785075222`: success; all job steps completed.
- Push workflow run `48785066607`: success; all job steps completed.
- The final assertion added at this head verifies sell-side reservation release restores the fixture seller's available base balance to `1.600000000000000000 BTC`.

## Assertions actually exercised
- Intent rows carry pair/base/quote/side/quantity identity and a unique idempotency key.
- Evidence rows carry provider/symbol, provider event and observation timestamps, SHA-256 text, explicit policy ID, and quantity/price increments.
- Reject stale/future snapshots and invalid identity fields/rules.
- Exact numeric reservation conservation across consumed, released, and remaining amounts.
- Buy and sell-side partial fills with quote-denominated fees and provider-fill idempotency.
- Reject duplicate fill indexes, snapshot-hash mismatch, and fills exceeding remaining intent/reservation.
- Verify a failed fill leaves fill count and reservation accounting unchanged.
- Concurrent duplicate intent submissions admit exactly one row.
- Verify buy-side quote balance and sell-side base balance after reservation release.

## Important limits — not proven by this fixture
- The fixture stores a caller-supplied `canonical_pair_id`, asset IDs, provider, and venue symbol; it does not resolve them against an authoritative canonical asset registry or venue-instrument mapping. Arbitrary non-empty identities are not proof of official chain/contract or provider mapping.
- The SQL fixture does not consume or cryptographically verify the JavaScript review-plan artifact produced by `bindVenuePlanToLedgerReview`; the test inserts its fields as function arguments. The JS binding tests are a separate layer.
- The fixture tables do not enforce general row immutability with update/delete-blocking triggers. The identity is treated as fixed by the test workflow, not protected against arbitrary SQL mutation.
- Sell-side proceeds are not credited to the quote wallet in this fixture; it validates base-asset reservation consumption/release only. It is not a complete buy/sell settlement engine.
- It does not exercise Production RPCs, current live schema, RLS, grants, role ownership, venue order submission, or actual market execution.

## Required next stage
1. Define a canonical asset/pair registry contract with exact chain + contract/mint (or documented native-asset identity) and a first-party venue instrument ID mapping. Ticker/name alone must never authorize a mapping.
2. Bind the immutable review-plan payload/hash to the fixture intent through a single validated boundary; reject any pair, asset, side, quantity, provider, symbol, policy, timestamp, or snapshot-hash mismatch.
3. Add immutability enforcement in the disposable schema and test attempted updates/deletes.
4. Complete sell-side quote-proceeds and fee accounting in a separate explicitly scoped fixture, preserving exact-decimal conservation.
5. Keep all work disposable/offline until a separate owner-approved Production proposal exists.

## Safety
The CI workflow starts a disposable `postgres:17` service and connects only to its local `venue_stage_c_test` database. No Supabase URL, Production credentials, RPC, migration, grant, Cron, order engine, asset activation, deployment, or merge is involved. A green Stage C fixture is test evidence only; it is not Production readiness or permission to dispatch orders.
