# Size-specific execution gate — isolated Stage D

## Scope
Adds a pure offline function to evaluate a requested base-asset size against a captured two-sided order book. It calculates spread against the top-of-book midpoint, consumes the relevant ask levels for buys or bid levels for sells, computes size-specific VWAP/slippage, and blocks insufficient depth.

## Safety
- Explicit policy is mandatory; no thresholds or provider ranking are defaulted.
- Decimal inputs are represented as strings and compared/calculated with BigInt fixed-point arithmetic.
- Requires active market, valid identity and a known book age no greater than 60 seconds.
- Rejects malformed, non-positive, unordered, locked, or crossed order-book levels instead of silently skipping invalid levels.
- No network, credentials, database, Supabase, order engine, Cron, pair activation, migration, deployment or order submission.
- A pass is a diagnostic gate result only, not authorization to place or route an order.

## Files
- `scripts/size-specific-execution-gate.mjs`
- `scripts/size-specific-execution-gate.test.mjs`

## Tests
14 deterministic offline Node.js tests pass on Node v22.16.0, including fail-closed missing policy, buy/sell, spread limit, requested-size depth, VWAP slippage, stale books, inactive/invalid identity, tiny exact decimal quantities, malformed policy, crossed/locked books, malformed levels, and unordered asks.

## CI status
GitHub Actions for the earlier PR head ended with `startup_failure` and no jobs; the latest commit currently has zero check runs/statuses. Local test success is confirmed, but CI is not confirmed. The PR remains Draft and unmerged.
