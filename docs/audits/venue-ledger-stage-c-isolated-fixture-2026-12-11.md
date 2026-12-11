# Venue ledger Stage C — isolated PostgreSQL fixture

Date: 2026-12-11
Status: sell-proceeds fixture extension committed; CI validation pending; no Production integration.

## Scope
This stage adds a dedicated `venue_fixture` schema created only inside a fresh PostgreSQL 17 GitHub Actions service. It is independent of the captured Production-shaped RPC schema and does not import or invoke `execute_demo_trade`, `process_limit_orders`, Supabase clients, secrets, or provider order-entry APIs.

## CI evidence
- PR #85 head: `93d6c693201c286fbdf312088ac2230461f9e599`.
- Pull-request workflow run `48786092422`: success; all job steps completed.
- Push workflow run `48786086495`: success; all job steps completed.
- The tested head includes update/delete guards for intent identity, evidence, and accepted fill rows.
- The final sell-side assertion verifies reservation release restores the fixture seller's available base balance to `1.600000000000000000 BTC`.

## Assertions actually exercised
- Intent rows carry pair/base/quote/side/quantity identity and a unique idempotency key.
- Evidence rows carry provider/symbol, provider event and observation timestamps, SHA-256 text, explicit policy ID, and quantity/price increments.
- Reject stale/future snapshots and invalid identity fields/rules.
- Exact numeric reservation conservation across consumed, released, and remaining amounts.
- Buy and sell-side partial fills with quote-denominated fees and provider-fill idempotency.
- Reject duplicate fill indexes, snapshot-hash mismatch, and fills exceeding remaining intent/reservation.
- Verify a failed fill leaves fill count and reservation accounting unchanged.
- Reject updates to bound intent identity and updates/deletes of intent, evidence, and accepted fill records.
- Concurrent duplicate intent submissions admit exactly one row.
- Verify buy-side quote balance and sell-side base balance after reservation release.

## Important limits — not proven by this fixture
- The fixture stores a caller-supplied `canonical_pair_id`, asset IDs, provider, and venue symbol; it does not resolve them against an authoritative canonical asset registry or venue-instrument mapping. Arbitrary non-empty identities are not proof of official chain/contract or provider mapping.
- The SQL fixture does not consume or cryptographically verify the JavaScript review-plan artifact produced by `bindVenuePlanToLedgerReview`; the test inserts its fields as function arguments. The JS binding tests are a separate layer.
- The fixture's test-only triggers protect intent identity fields and block deletion of intents plus update/delete of evidence and accepted fills. They do not establish protection against privileged trigger disabling, table replacement, or arbitrary superuser intervention.
- The fixture now credits sell-side net quote proceeds (quote quantity less quote fee) to the seller's quote wallet. This remains a deliberately small fixture model, not a complete buy/sell settlement engine.
- It does not exercise Production RPCs, current live schema, RLS, grants, role ownership, venue order submission, or actual market execution.

## Required next stage
1. Define a canonical asset/pair registry contract with exact chain + contract/mint (or documented native-asset identity) and a first-party venue instrument ID mapping. Ticker/name alone must never authorize a mapping.
2. Bind the immutable review-plan payload/hash to the fixture intent through a single validated boundary; reject any pair, asset, side, quantity, provider, symbol, policy, timestamp, or snapshot-hash mismatch.
3. Add adversarial identity-binding tests for pair/base/quote/side/provider/symbol/policy/timestamps/increments, and bind the immutable review-plan payload/hash at one validated boundary.
4. Expand rollback and balance-conservation assertions across failed sell settlement and missing quote-wallet cases.
5. Keep all work disposable/offline until a separate owner-approved Production proposal exists.

## Safety
The CI workflow starts a disposable `postgres:17` service and connects only to its local `venue_stage_c_test` database. No Supabase URL, Production credentials, RPC, migration, grant, Cron, order engine, asset activation, deployment, or merge is involved. A green Stage C fixture is test evidence only; it is not Production readiness or permission to dispatch orders.
