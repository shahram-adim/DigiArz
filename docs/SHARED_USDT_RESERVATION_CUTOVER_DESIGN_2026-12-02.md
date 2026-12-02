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


## Source-backed gap analysis — 2026-12-02 (read-only live function snapshots)

The live PostgreSQL function definitions were re-read after reviewing this design. They establish additional requirements that must be addressed before any escrow implementation is considered safe:

1. **Legacy reservation contract.** The live `order_reservations` table is read by `place_limit_order`, `execute_demo_trade`, and `process_limit_orders` using `asset='USDT'`, `status='reserved'`, and the remaining amount `reserved_amount - consumed_amount - released_amount`. Canonical entrypoints must account for this legacy held amount whenever they spend the shared wallet.
2. **Canonical Limit placement is not escrowed.** `place_canonical_limit_order` currently checks only `canonical_order_reservations` and inserts a reservation without reducing `wallets.balance_usdt`. It therefore does not make legacy wallet readers see the canonical hold.
3. **Canonical Market buy is not cross-ledger safe.** `place_canonical_market_order` currently subtracts canonical USDT reservations, but does not subtract live legacy `order_reservations`. A legacy Limit hold can therefore be spent by a canonical Market buy unless this is corrected.
4. **Canonical Stop-Limit buy has the same gap.** `place_canonical_stop_limit_order` currently checks only canonical reservations and does not debit/escrow the wallet at placement.
5. **The current canonical Limit worker is not an escrow worker.** It debits `wallets.balance_usdt` on every buy fill. It advances reservation consumed/released counters, but does not credit the wallet for newly released surplus after a partial fill. If entrypoints begin escrow without replacing this worker in the same atomic Draft bundle, the wallet will be debited twice.
6. **Current cancellation only releases bookkeeping.** `cancel_canonical_limit_order` marks the reservation released but does not refund any wallet escrow. It must be changed in the same bundle as escrow placement and worker settlement.
7. **Stop-Limit transfer needs explicit escrow continuity.** The current Stop-Limit processor releases the parent reservation and inserts a child reservation. A future escrow-aware version must transfer the remaining escrow claim parent-to-child without a wallet delta, and cancellation/rejection of either state must refund exactly once.
8. **Current integration assertions do not prove cross-ledger safety.** The existing Limit and Stop-Limit buy tests assert eventual wallet settlement, but they do not prove wallet debit at placement, legacy-market rejection against canonical escrow, canonical-market rejection against legacy holds, partial-fill surplus refunds, or cancel-before/after-fill refunds.

### Mandatory acceptance tests for the escrow bundle

The disposable PostgreSQL 17 harness must include the exact live legacy reservation table shape and the captured legacy RPC/worker definitions, then assert all of the following with numeric wallet snapshots:

- legacy Limit hold -> canonical Market buy cannot spend held funds;
- legacy Limit hold -> canonical Limit/Stop-Limit placement can escrow only the genuinely free amount;
- canonical escrow -> legacy Market buy and legacy Limit placement cannot spend it;
- canonical escrow -> canonical Market buy does not subtract the same escrow a second time;
- each partial buy fill consumes only actual gross plus fee and refunds newly releasable surplus exactly once;
- cancel before first fill refunds the full remaining escrow;
- cancel after partial fill refunds only the unconsumed, unreleased escrow;
- Stop-Limit parent-to-child transfer leaves wallet unchanged and preserves one escrow claim;
- concurrent fill/cancel and trigger/cancel sessions cannot double-consume, double-refund, or make the wallet negative;
- transaction rollback after injected failure restores wallet, order, trade, and reservation state together.

Until this bundle and its source-fingerprint checks pass, canonical order-entry UI must remain disabled and no candidate pair may be enabled. This addendum is an audit/design record only; it does not change SQL execution, Production data, or permissions.


## UI call-path verification — 2026-12-02

A fresh read of the current branch's `index.html` confirms the canonical adapter is currently used only to enrich market rows:

- `loadMarkets()` calls `DigiArzCanonicalTrading.create(supabaseClient).listEnabledPairs()` and `attachCanonicalPairIdentity()`.
- `attachCanonicalPairIdentity()` attaches `canonical_pair_id` and canonical quote metadata to a uniquely mapped market row, and nulls the canonical identity for ambiguous tickers.
- The existing Limit form still calls legacy `place_limit_order` with `p_symbol`; the Conditional form calls legacy `place_conditional_exit_order` with `p_symbol`; and the Stop-Limit form continues through the legacy symbol RPC. The adapter's `placeLimitOrder`, `placeConditionalExit`, and `placeStopLimitOrder` methods are not used by these entrypoints.
- The current adapter has a `cancelOrder` method, but the inspected main UI does not call it; current cancel flows remain on legacy paths.
- The canonical adapter's read methods are not yet the unified source for the live wallet, open-order, and history views.

Therefore `pair_id` is presently a market-display identity bridge, not an end-to-end trading lifecycle. A safe UI conversion must be atomic across market selection, all four order-entry types, order cancellation, wallet balances/reservations, open orders, conditional/Stop-Limit parent-child states, and history. The existing UI cutover guard should remain enabled until that entire set is switched and integration-tested together.
