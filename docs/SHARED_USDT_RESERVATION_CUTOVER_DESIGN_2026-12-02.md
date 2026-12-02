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


## Shared aggregate implementation candidate — 2026-12-02 (Draft only)

A second implementation path has now been authored in the existing PR branch. Unlike the earlier wallet-debit escrow proposal above, this candidate keeps the established reservation semantics (wallet balance is not debited at Limit placement) and introduces one private aggregate function as the shared availability authority:

- `private.demo_usdt_outstanding_reservations(user_id)` sums remaining active USDT holds from both `public.order_reservations` and `public.canonical_order_reservations`.
- The helper is `VOLATILE` so a worker processing multiple fills in one transaction can observe reservation changes made by earlier loop iterations.
- It is private, SECURITY DEFINER, and not executable by `authenticated`; only trusted service role and owning security-definer functions can invoke it.
- Both legacy and canonical entrypoints take the same `wallets` row `FOR UPDATE` lock before reading the aggregate. Legacy Market buy, Limit buy and Stop-Limit buy; canonical Market buy, Limit buy and Stop-Limit buy all use the same helper.
- Both legacy and canonical Limit workers take that same wallet lock and fail closed if the wallet is below the aggregate of all outstanding USDT reservations before debiting their own fill. A fill then decreases wallet balance and its own reservation by the same quote amount.
- No Cron schedule or Production Worker is changed by this Draft patch. The compatibility SQL was explicitly narrowed to the captured legacy Market/Limit entrypoints, legacy Limit worker, and legacy Stop-Limit placement function only.

### Draft files and regression coverage

- `supabase/drafts/2026-12-02_canonical_demo_order_entry_v1.sql`
- `supabase/drafts/2026-12-02_canonical_limit_worker_v1.sql`
- `supabase/drafts/2026-12-02_canonical_stop_limit_buy_v2.sql`
- `supabase/drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql`
- `supabase/tests/shared_usdt_escrow_legacy_setup.sql`
- `supabase/tests/shared_usdt_escrow_legacy_integration.sql`
- `supabase/tests/shared_usdt_escrow_race_setup.sql`
- `supabase/tests/shared_usdt_escrow_entry_race.sh`
- `tests/shared-usdt-escrow-guard.test.js`

The new tests exercise cross-ledger aggregate arithmetic, canonical entry rejection against a legacy hold, legacy entry rejection against a canonical hold, both workers preserving the opposite ledger, and a two-session placement race queued behind the same wallet row lock. CI is being run against disposable PostgreSQL 17; no success claim is made until the latest head completes all new steps.

### Remaining release blockers

- The new aggregate approach is a Draft candidate, not an applied schema change. It must be independently reviewed for all live entrypoints, transaction isolation, worker/cancel/Stop-Limit races, grants, and exact Production function drift.
- The two-session test must pass on the final head; isolated test success is not a substitute for Production source-fidelity review.
- Canonical wallet, open orders, cancel, TP/SL, Stop-Limit parent/child, and history UI are still not switched as one `pair_id` lifecycle. The fail-closed UI guard remains required.
- No candidate asset is enabled or declared tradable in Production. No migration, Production write, Cron schedule, Worker, Auth, merge, or deployment change has been performed.


### CI result — shared aggregate candidate (2026-12-02)

- GitHub Actions run **#3297** on code commit `0d1f8b5cd3e8a5695bbc24878610a2d91413e316` completed **SUCCESS**, with all 41 job steps successful.
- This includes the new disposable PostgreSQL checks for cross-ledger aggregate math, legacy entry and worker behavior, canonical worker protection of legacy holds, and the two-session legacy-vs-canonical placement race under a held wallet-row lock.
- A follow-up run for the current documentation-only head is still being checked. No Production migration, live database write, Cron/Worker change, merge, or deployment was performed.

## Authenticated wallet summary adapter — 2026-12-02

The shared escrow draft now also defines `public.get_my_demo_wallet_summary()`.
It is a user-scoped, read-only `SECURITY DEFINER` RPC: it derives the subject
from `auth.uid()`, reads the wallet total, calls the private cross-ledger
reservation aggregate internally, and returns `balance_usdt`,
`reserved_usdt`, `available_usdt`, and `over_reserved`. Execute is revoked
from `PUBLIC` and `anon`, and granted to `authenticated`; the private
aggregate remains unavailable to authenticated browser clients.

The canonical browser adapter exposes `getWalletSummary()` and validates
all three decimal fields using exact 18-place integer arithmetic. It rejects
inconsistent arithmetic and any over-reserved response rather than displaying
a misleading available balance. Node tests cover exact precision, arithmetic
mismatch, and over-reservation.

**Cutover remains blocked:** the live UI must not call this draft-only RPC
until the reviewed SQL is deployed through an explicitly approved release.
The UI still uses the legacy wallet/order/history lifecycle. The next atomic
UI cutover must migrate pair selection, order entry, cancellation, open and
conditional orders, history/trades, wallet summary, and asset balances
together, preserving legacy history and ambiguous ticker isolation.


## Final-head verification update — 2026-12-02

The earlier statement that the shared-aggregate candidate's CI was still pending is superseded by the final code-head run:

- GitHub Actions run #3330 (46939194976) on code commit f502164303fca4d13a39a62812fad55f841bc2b6 completed **SUCCESS**.
- The exact-decimal job completed all substantive steps, including shared USDT escrow integration across legacy entry and worker; the two-session legacy-vs-canonical placement race under the same wallet-row lock; canonical worker protection of legacy holds; canonical pair identity, duplicate-ticker protections, order lifecycle and Stop-Limit/TP-SL regressions; the Production function-snapshot collision harness; and exact-decimal rollback/lock-timeout rehearsals.
- The latest documented branch head adds only the CI-result record; the passing CI is attached to the tested code commit, not a Production deployment.

This changes the status of the shared USDT aggregate candidate: its disposable PostgreSQL integration and placement-race checks have passed. It does not prove the entire release safe.

### Still-blocking independent release gates

1. Production migration replay-set reconciliation remains unresolved: 55 applied versions, 17 archived entries absent from the live migration directory, two live migrations without same-named archive entries, and 0/38 logical filename matches with identical Git blobs. Do not replay, rename, copy, or edit the migration ledger to force alignment.
2. Independent review of the final SQL bundle, live function fingerprints, grants/RLS, and dependency graph is not recorded.
3. Full pair_id UI lifecycle cutover remains incomplete: order entry, cancellation, wallet, assets, open/all orders, conditional/Stop-Limit states, chart identity and history are not yet switched atomically.
4. Legacy ticker-keyed balances and reservations still require a provable one-to-one mapping to CoinGecko IDs; ambiguous balances must be quarantined, not guessed.
5. The current Production schema still has no canonical tables; all canonical SQL remains Draft-only.

No Production migration, Production write, pair activation, Cron/Worker/Auth permission change, merge, or publication was performed by this verification update. The existing UI cutover guard remains mandatory.
