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
