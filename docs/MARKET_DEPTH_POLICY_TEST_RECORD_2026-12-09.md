# Market Depth Policy Evaluator — Test Record

Date: 2026-12-09
Status: branch-only pure evaluator; no order intake or execution.

## Policy enforced by the evaluator

- Quote/order-book evidence must be timestamped, non-future and no older than 30 seconds.
- Pair identity and exact provider-native asset mapping must match and be verified.
- A complete depth walk is mandatory; insufficient quantity fails closed.
- BUY walks asks from best to worse; SELL walks bids from best to worse.
- Adverse depth VWAP is compared using integer fixed-point arithmetic (24 decimal places), without floating-point calculations.
- General slippage ceiling: 50 bps (0.50%).
- Low-depth ceiling: 30 bps (0.30%).
- Low-depth classification evidence must include reviewed status, source, threshold and review timestamp. Missing evidence fails closed.
- Result is `accepted_for_policy_review` only. It is not an order acceptance, reservation, fill, trade or settlement.

## Trust boundary

The browser-side evaluator is a deterministic preflight helper, not an authorization boundary. The classification and quote evidence must be independently sourced and revalidated server-side before any future market intake. The current SQL market RPC prototype is not approved: it still uses a last-price quote, 60-second freshness and a 100-bps reserve buffer. This test work does not repair or invoke that RPC.

## Test coverage

The Node test suite covers BUY and SELL depth walks, both slippage ceilings, stale/future timestamps, provider/pair mismatch, missing or insufficient depth, invalid book ordering, crossed books, missing classification evidence, exact decimal inputs and the absence of execution side effects.

## Remaining blockers

The trusted low-depth source/threshold, quote/depth persistence contract, fee and fee asset, settlement quantum, reservation sizing, minimum partial fill and residual release remain unresolved owner decisions. No Production migration, permission, worker, cron, deployment or merge is authorized by this record.

## Verified CI results

The branch-only CI rehearsal completed successfully on commit `84c8064624307d9320e25cd88a3c0fe8e30160d2`:

- [PostgreSQL 17 disposable rehearsal — run 13](https://github.com/shahram-adim/DigiArz/actions/runs/48323228786): passed.
- [Adapter and market policy tests — run 21](https://github.com/shahram-adim/DigiArz/actions/runs/48323228831): passed; 8 adapter contract tests and 10 market-depth policy tests.
- SQL security assertions verified pinned `search_path` for every SECURITY DEFINER prototype function, no EXECUTE privilege for `anon` or `PUBLIC`, and expected authenticated RPC grants.
- Two simultaneous authenticated Limit requests with the same idempotency key returned the same order ID; exactly one order, one reservation and one reserve-ledger entry were recorded.

These are disposable PostgreSQL 17 prototype tests with synthetic identities and balances only. They are not a Production compatibility certification and do not authorize deployment.

## Latest fail-closed regression CI

Commit `b9e65cf17a763629226ebe97ce54861609fbb0e3` passed both branch-only workflows:

- [PostgreSQL 17 disposable rehearsal — run 17](https://github.com/shahram-adim/DigiArz/actions/runs/48323622289): passed, including the new assertion that last-price-only Market intake is rejected without creating an order or reservation, plus concurrent duplicate Limit idempotency.
- [Adapter and market-depth policy — run 25](https://github.com/shahram-adim/DigiArz/actions/runs/48323623071): passed, including the 10 market-depth policy tests.

The Market SQL RPC remains intentionally disabled until the timestamped bid/ask/depth evidence, server-side low-depth classification, and separately approved fee/reservation policy are implemented and tested. These results are disposable-only; Production remains unchanged.

## Private SQL evidence contract added (branch-only)

A new disposable-only fixture, `tests/fixtures/canonical-market-depth-evidence.sql`, adds a private `canonical_private` schema with:
- Immutable order-book snapshot metadata, including exact pair/mapping/provider identity, provider market ID, USDT quote asset, source sequence/reference, payload SHA-256, observed and received timestamps.
- Immutable normalized bid/ask levels with positive exact numeric prices/quantities and ordered level indices.
- A separate private low-depth review record with reviewer, source, threshold key, review time and expiry.
- A read-only SQL depth evaluator that reads persisted evidence (not caller JSON), revalidates the currently enabled pair and verified provider mapping, checks <=30-second freshness, both-side ordering, crossed/locked books, sufficient depth, depth-walk VWAP, and the 50/30 bps cap.
- No grants to anon/authenticated, no table exposure, no writes from the evaluator, and immutable evidence triggers.

The PostgreSQL 17 rehearsal now seeds synthetic snapshots and asserts BUY/SELL depth evaluation, low-depth 30 bps rejection, stale quote rejection, insufficient-depth rejection, missing-classification rejection, private-schema access denial, immutable evidence, and zero order/reservation side effects.

Important remaining trust boundary: the fixture intentionally creates no ingestion API, provider credential, privileged ingest role, or live feed. Only the disposable database owner seeds evidence. A production-grade ingestion identity, provider authentication/signature checks, market-ID crosswalk, and operational reviewer authorization remain unimplemented and unapproved. The public Market intake RPC remains fail-closed.

## SQL evaluator correction and expanded negative coverage

The first PostgreSQL run exposed a depth-walk decrement bug in the new evaluator (it subtracted an unset variable). The evaluator now subtracts the current level quantity. The SQL rehearsal was expanded to assert rejection of crossed/locked and unsorted books in addition to the prior positive and negative cases. The initial SQL run failed as expected and was not counted as a pass; the corrected revision is awaiting CI verification.

## Exact provider market crosswalk hardening

The private evidence fixture now also requires a separately reviewed provider-market crosswalk. Each snapshot references the exact reviewed tuple of provider key, provider market ID, provider asset ID, canonical pair, quote asset and underlying verified asset mapping. The evaluator rechecks the crosswalk's verified status and reviewer evidence at evaluation time. A provider ticker or asset mapping alone can no longer stand in for an exact executable market identity.

The crosswalk is immutable and private alongside snapshots, levels and low-depth reviews. CI seeds only a synthetic reviewed BTC-USDT market identity. No real exchange market has been approved or connected.

The SQL rehearsal now seeds the exact reviewed provider-market crosswalk. Every snapshot carries the provider market ID as a distinct field from the provider asset ID; composite foreign keys bind both to the same canonical pair and mapping. The corrected crosswalk-integrated revision passed the PostgreSQL 17 rehearsal.

The first crosswalk-integrated SQL run caught an incomplete fixture edit: only the first synthetic snapshot row had the new market-mapping ID. All seven snapshot fixtures were corrected. The corrected run passed.

## Final verified CI for the private depth contract

On branch head `15ae3e62c0aecbbc75b574437c414804773b3e0d`:

- [PostgreSQL 17 disposable rehearsal — run 33](https://github.com/shahram-adim/DigiArz/actions/runs/48324924659): passed. Log markers confirm private immutable market-depth evidence and SQL evaluator, canonical schema/RPC rehearsal, and concurrent duplicate Limit idempotency.
- [Adapter and market policy — run 41](https://github.com/shahram-adim/DigiArz/actions/runs/48324924387): passed; 8 adapter contract tests and 10 market-depth policy tests.
- SQL negative cases include stale snapshots, missing low-depth review, insufficient depth, crossed/locked books and unsorted books. The evaluator created no orders or reservations.

The SQL test proves behavior only against synthetic PostgreSQL data. It does not certify any live provider feed, prove provider signatures, or establish production reviewer/ingestion authorization. Market intake remains disabled.
