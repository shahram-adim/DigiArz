# Shared reservation lock-order audit — 2026-12-05

Status: source-level audit only; no SQL, migration, worker, Cron, Production data, or permissions changed.
Target: PR #77 branch port/canonical-pair-mainline-2026-12-04.
Evidence is the checked-in migration source on this branch, not a fresh Production fingerprint.

## Executive finding

The existing race suite proves several pairwise worker/cancel interleavings, but it does not yet establish one global lock-order contract across all paths that can mutate a user's shared wallet, asset balance, order, conditional parent/child, and reservation rows.

The clearest inversion is account deactivation versus financial workers:

- Limit worker candidate locks order → reservation → wallet.
- Account deactivation updates reservation rows before it updates their order rows.
- Conditional worker locks conditional/order rows before reservation; conditional deactivation updates reservation rows before order and conditional rows.

A concurrent worker/deactivation transaction can therefore acquire the same two row classes in opposite order. PostgreSQL deadlock detection preserves atomicity by aborting one transaction, but this can cause retries/failures and must be explicitly tested and handled. This is not evidence that a deadlock has occurred in Production.

## Source-observed lock paths

| Path | Observed acquisition / mutation order | Source |
|---|---|---|
| Limit worker | order row (FOR UPDATE SKIP LOCKED) → reservation row (FOR UPDATE) → wallet row (FOR UPDATE); sell settlement also updates asset balance | supabase/drafts/2026-11-15_exact_decimal_process_limit_orders.sql |
| Limit cancellation | order row → reservation row (documented by the Limit worker's shared-prefix comment and the cancellation lifecycle fixture) | Limit cancellation fixture and worker candidate |
| Limit placement | wallet row → for sell, asset-balance row; then reads aggregate reservations and inserts order/reservation | supabase/migrations/20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql |
| Market execution | wallet row → for sell, asset-balance row; quote rows are read with share locks | same Market/Limit migration |
| Conditional worker | conditional + parent order rows (FOR UPDATE OF c,o SKIP LOCKED) → reservation row → releases its reservation → invokes Market execution (wallet / asset balance) | supabase/migrations/20261113162051_add_demo_take_profit_stop_loss_engine.sql |
| Conditional cancellation | conditional row → reservation row → parent order row → conditional status update | same TP/SL migration |
| Stop-Limit pending cancellation | conditional row → parent order row → reservation row | supabase/migrations/20261113181827_add_stop_limit_order_engine.sql |
| Stop-Limit triggered cancellation | conditional → parent → child order; delegates child cancellation to Limit cancellation (child → reservation) | same Stop-Limit migration |
| Stop-Limit trigger worker | conditional + parent order rows → reservation row → calls Limit placement (wallet / asset balance) | same Stop-Limit migration |
| Stop-Limit parent sync | conditional + parent rows only in the migration source; child is read but not locked | same Stop-Limit migration, sync loop |
| Account deactivation — Limit | updates matching reservation rows first, then updates open Limit order rows | TP/SL migration's deactivate_my_account() |
| Account deactivation — conditional | updates conditional reservation rows first, then conditional order rows, then conditional rows | same TP/SL migration |

## High-priority concurrency gaps

1. **Worker ↔ deactivation inversion.** Limit worker is order → reservation, while deactivation is reservation → order. Conditional worker is conditional/order → reservation, while deactivation is reservation → order → conditional. Add real two-session tests against the exact captured function bodies, with one session holding the first lock while the other enters the opposing path. Assert bounded completion, one coherent terminal state, and reservation conservation regardless of which transaction is chosen as deadlock victim.
2. **Cross-engine wallet contention.** Limit worker, Market execution, conditional execution, and Stop-Limit trigger all converge on wallet/asset-balance settlement, but their earlier order/conditional/reservation locks differ. Exercise mixed Market/Limit/TP-SL/Stop-Limit operations for the same owner and shared USDT wallet, not only same-order worker/cancel races.
3. **Conditional cancellation versus conditional worker.** The worker query locks both conditional and parent order rows in one query; cancellation locks conditional first and later updates the parent. The query's physical row-lock acquisition order must not be inferred from SQL text alone. Test both lock winners with captured source and assert no partial release or double execution.
4. **Stop-Limit child synchronization parity.** The checked-in migration sync query uses FOR UPDATE OF c,parent SKIP LOCKED; the draft worker candidate uses FOR UPDATE OF c,parent,child SKIP LOCKED. The latter protects the child from concurrent Limit fill while syncing the parent, but the passing candidate test is not proof of migration parity. Resolve the source/candidate difference only in a separately reviewed draft and test it against the captured migration source.
5. **Retry semantics.** If deadlock/serialization errors are expected under the chosen lock protocol, document which outer worker invocation retries, ensure retries are bounded, and prove that the entire failed transaction rolls back without leaking reservation or ledger effects.

## Required next disposable-PostgreSQL test matrix

- Limit worker ↔ account deactivation (worker-first and deactivation-first).
- Conditional worker ↔ account deactivation (both winners).
- Stop-Limit trigger ↔ account deactivation (both winners).
- Limit worker ↔ Market/Limit placement for the same owner and same wallet.
- Conditional execution ↔ Limit worker with different orders but same owner/wallet/base asset.
- Stop-Limit child Limit fill ↔ parent synchronization ↔ cancellation.
- Three-session contention: one worker, one cancellation/deactivation path, and one new placement; assert no over-reservation, duplicate fill, orphan child, or ledger imbalance.
- Inject deadlock victim/transaction retry and assert idempotent terminal outcome and exact reservation conservation.

Every test must use independent PostgreSQL sessions and the exact captured SQL bodies plus faithful schema/constraints. Avoid no-op stubs for financial entrypoints. Report deadlock victim, SQLSTATE, retry behavior, final order/parent/child states, reservation consumed/released totals, wallet, asset balance, and ledger/trade counts.

## Safety boundary

- This document is a review artifact only.
- Do not apply migrations, alter Production, invoke or reschedule any live worker/Cron, or touch live order/account data.
- Keep PR #77 Draft and unmerged.
- Do not implement or activate the canonical order worker until the cross-path locking, accounting policies, and independent review gates are closed.
