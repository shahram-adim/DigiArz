# Canonical Market depth-walk — policy-neutral pure calculation

Date: 2026-12-08
PR: #77
Scope: isolated deterministic calculation and unit tests only.

## Added

- `src/canonical-market-depth.js` provides a pure exact-decimal depth walk.
- BUY consumes asks in ascending price order; SELL consumes bids in descending price order.
- Both book sides are required and validated before calculation.
- Inputs must be positive decimal strings with at most 24 fractional digits; exponent notation and JavaScript floating-point inputs are rejected.
- The result exposes consumed base quantities and the gross quote numerator at scale 48, plus an exact VWAP ratio (numerator/denominator). It does not round the ratio or choose a settlement quantum.
- Insufficient depth is returned as `insufficient_depth`; the other result status is `depth_sufficient`, not a fill or execution status.
- `tests/canonical-market-depth.test.js` covers side ordering, exact arithmetic, tiny values, insufficient depth, and malformed/two-sided book rejection.

## Explicit non-goals

This is not a worker, quote provider, outbox consumer, fill writer, reservation mutator, or ledger implementation. It creates no order/trade/fill and performs no database access. It does not decide quote freshness, slippage/price-impact limits, fees, settlement rounding, minimum fill size, reservation policy, partial-fill release, or retry behavior. Those remain explicit owner-approved policy inputs under the Day 13 worker acceptance contract.

## Safety

No Production access/write, SQL, migration, schema/permission change, Cron/Worker deployment, order-engine change, pair activation, merge, or publish was performed. PR #77 remains Draft and unmerged.
