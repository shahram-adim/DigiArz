# Venue Execution Gate Contract (Design Only)

Status: design contract; not an implementation or production authorization.

## Why this gate is required

The read-only Kifpool preflight found public exchange markets with preliminary live order-book evidence. That result does not make an asset executable inside DigiArz. The current demo execution path is known to require an enabled `demo_trading_pairs` row and a recent `market_prices.price` value, but it does not establish that the price belongs to the venue whose order book and trading rules were checked. A generic reference price (including CoinGecko) or a Toman reference value is not an executable venue quote.

## Non-negotiable fail-closed rules

A demo order must be rejected unless all checks pass for one explicitly selected venue and one exact market symbol:

1. **Venue identity:** the quote, order book, market status, and rule metadata resolve to the same provider + venue market. Never infer a venue from the base symbol alone.
2. **Market status:** provider reports the exact market as enabled for spot trading at the time of the check.
3. **Freshness:** provider event timestamp (not collector fetch time) is present, valid, not in the future, and no older than 60 seconds at execution.
4. **Executable side:** buy uses the venue ask side; sell uses the venue bid side. A midpoint, last price, aggregate index, or Toman reference is not an execution price.
5. **Depth:** available levels on the relevant side cover the requested quantity/notional under the configured slippage policy. Top-of-book presence alone is insufficient.
6. **Spread/slippage:** spread and expected depth-weighted execution price satisfy explicit configured limits. Missing limits must fail closed, not silently default to permissive values.
7. **Venue rules:** minimum/maximum quantity or funds, amount increment, price increment, precision, and any other provider constraints are known and validated before reservation.
8. **Exact arithmetic:** quantity, price, fee, reservation, and cumulative partial-fill calculations use the existing exact-decimal path; no binary floating-point arithmetic for money.
9. **Atomicity/idempotency:** validate the selected venue snapshot and reserve funds in the same transaction boundary as the existing order lifecycle; preserve current idempotency and cancellation/race protections.
10. **Auditability:** persist enough non-secret provenance to identify provider, market symbol, provider event timestamp, quote/book snapshot version or hash, and the applied rule values for each fill.

## Safe rollout sequence

- Keep the existing order engine and Cron untouched while designing and testing.
- Implement an isolated adapter/contract test fixture first; do not activate pairs.
- Test stale/future timestamps, missing timestamps, crossed/empty books, insufficient depth, excessive spread, disabled markets, unknown rules, increments, partial fills, duplicate requests, and cancellation races.
- Run tests against captured provider fixtures and disposable PostgreSQL only.
- Review the actual schema and execution RPC call graph before proposing any migration or production change.
- Only after isolated tests pass, present a separate explicit approval request for any production migration, engine switch, or pair activation.

## Current decision

The 509 assets that passed the public preflight remain **candidates only**. No pair is approved for activation by this document. No database writes, migrations, secrets, production permissions, Cron changes, merges, or deployments are authorized.

## Known integration blocker

The audited execution RPC currently checks an enabled demo pair and a fresh `market_prices.price`, but does not validate venue identity, provider bid/ask, order-book depth, spread, market status, or venue trading rules. The adapter must close this gap before a preflight pass can be treated as tradability.
