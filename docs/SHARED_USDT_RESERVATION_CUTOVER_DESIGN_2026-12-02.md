# Shared USDT reservation cutover design — 2026-12-02

**Status: design only. No migration or Production change is authorized by this file.**

## Live facts verified from Production

Read-only pg_get_functiondef snapshots confirm:

- Legacy place_limit_order locks the user's wallets row, calculates available USDT as wallets.balance_usdt minus SUM(order_reservations remaining USDT), then creates a row in order_reservations. It does not debit the wallet at placement.
- Legacy execute_demo_trade locks the same wallet row, subtracts only active legacy order_reservations from available USDT, and debits the wallet for a market buy.
- Legacy process_limit_orders locks the wallet and debits it on each buy fill, then updates the legacy reservation's consumed/released amounts.
- Canonical Draft place_canonical_limit_order calculates availability from canonical_order_reservations only and does not account for legacy order_reservations.
- Canonical Draft process_canonical_limit_orders debits the same wallets.balance_usdt on each buy fill.
- Canonical Draft Stop-Limit buy creates a USDT reservation in the canonical ledger; the reservation is transferred to a child Limit order after trigger.

This proves that the two ledgers are not currently a safe shared reservation system. A legacy order and a canonical order can each consider the same USDT available.

## Candidate design to validate (not yet implemented)

A viable bridge for quote-currency reservations is **wallet escrow for canonical USDT orders**:

1. All canonical USDT-reserving entrypoints (Limit buy and Stop-Limit buy) lock the wallet first, subtract all still-open legacy USDT reservations, then debit the full canonical reserve from wallets.balance_usdt immediately when creating the canonical reservation.
2. Because escrowed canonical USDT is no longer in the wallet's spendable balance, legacy market buys and legacy Limit placement automatically see the reduced balance without needing to understand canonical reservation rows.
3. Canonical Limit workers consume the already-escrowed reserve; they must not debit the wallet a second time on each fill.
4. After each partial fill, calculate the remaining required reserve from the unfilled quantity and limit price plus maker fee. Refund only the newly releasable surplus to the wallet; track consumed and released amounts monotonically.
5. On cancellation/rejection, refund exactly reserved_amount - consumed_amount - released_amount once, under the same wallet/order/reservation lock discipline.
6. Stop-Limit buy trigger must transfer the escrow-backed reservation to its child Limit order without crediting or debiting the wallet during the transfer. Parent and child cancellation/retry paths must not double-refund.
7. Canonical market buys (which do not create an open reservation) must continue to lock the wallet and subtract active legacy USDT reservations before debiting.

This approach is only a candidate until all entrypoints, worker retries, cancellation races, and transaction rollback behavior are proven. It must not be partially deployed.

## Required disposable PostgreSQL 17 tests

- Legacy Limit reservation exists, then canonical market buy: canonical buy must reject if legacy-held funds leave insufficient availability.
- Legacy Limit reservation exists, then canonical Limit buy: only unreserved funds may be escrowed.
- Canonical Limit escrow exists, then legacy market buy and legacy Limit placement: both must see the lower wallet balance and reject overspend.
- Canonical Stop-Limit buy escrow transfers parent -> child with no wallet delta.
- Four partial fills consume exact quote amount and refund only excess reserve; final balance equals initial balance minus actual gross and fees.
- Cancel before first fill refunds the full reserve exactly once.
- Cancel after partial fill refunds only the remaining escrow; consumed amount remains unchanged.
- Worker-vs-cancel and trigger-vs-cancel two-session races never produce negative wallet, double refund, or duplicate fill.
- Invalid reservation, stale quote, inactive account, and injected mid-transaction failure leave wallet, order, trade, and reservation state atomic.
- Run the same tests with exact current Production legacy function snapshots and their actual table constraints/triggers; fail CI if snapshot fingerprints drift.

## Separate base-asset ledger problem

USDT escrow does not solve base-asset identity. Legacy asset_balances and canonical canonical_asset_balances are separate, and legacy balances are ticker-keyed. A ticker can refer to multiple CoinGecko IDs, so historical ticker-only balances cannot be guessed into a canonical asset. Before UI cutover, define a provable one-to-one backfill rule for unique tickers and quarantine ambiguous balances. Market, Limit, TP/SL, Stop-Limit, open orders, cancel, wallet and history must then switch as one pair_id lifecycle.

## Release gate

- Do not expose canonical order-entry UI while any cross-ledger reservation test is missing.
- Do not activate candidate pairs, apply Draft SQL, run migrations, change Cron/Worker/Auth/RLS, merge, or deploy as part of this design task.
- Keep the existing production limit engine untouched.
- Require independent review and a separate explicit release decision after all disposable tests and source-fidelity checks pass.
