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
