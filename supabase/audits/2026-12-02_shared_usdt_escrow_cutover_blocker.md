# Shared USDT escrow cutover audit — 2026-12-02

Status: BLOCKED — draft-only; no Production SQL or worker changes are authorized.

## Verified source state

- PR: #75, branch `audit/56-asset-reconciliation-clean-2026-12-02`.
- Audited head before this note: `705824769cb407e061f05ca408cec6f8924e2515`.
- Canonical schema has a separate `canonical_order_reservations` ledger.
- The legacy engine uses `order_reservations`.
- Both engines debit the same `wallets.balance_usdt` column when fills execute.
- Canonical Limit entry calculates available USDT from canonical reservations only.
- Legacy Limit entry calculates available USDT from legacy reservations only.
- Canonical Limit worker debits `wallets.balance_usdt` without subtracting other-engine outstanding reservations.
- The captured legacy Limit worker likewise debits the same wallet without subtracting canonical outstanding reservations.
- The current UI remains on legacy order-entry, cancellation, wallet, open-order, and history paths. The UI cutover guard intentionally prevents a partial switch.

## Concrete double-spend scenario

With wallet balance 100 USDT:
1. Legacy Limit order reserves 80 USDT in `order_reservations` (wallet balance remains 100).
2. Canonical Limit order reserves 80 USDT in `canonical_order_reservations`; its independent availability calculation also sees 100 USDT.
3. Both orders are now open against a single 100 USDT wallet.
4. Either worker can debit funds reserved by the other engine because each worker validates only its own reservation ledger plus the current wallet balance.

This is a cross-ledger reservation isolation defect. The fact that both isolated test suites pass does not prove shared-wallet safety.

## Required implementation before any UI cutover

1. Introduce one authoritative USDT reservation/escrow accounting path shared by both engines. Do not merely duplicate a SUM query in one entry RPC.
2. Make legacy and canonical order placement atomically reserve against the same available amount while holding the same wallet/escrow lock.
3. Make both workers consume only their own reservation and preserve all other engines' reserved funds.
4. Make both cancellation paths release exactly the unconsumed amount once; repeated cancellation must be idempotently rejected.
5. Include Market buy/sell, Limit partial/final fills, TP/SL child creation, Stop-Limit parent-to-child transfer, and concurrent placement/fill/cancel races.
6. Keep all existing fee rounding, 25% partial-fill policy, freshness checks, and current Cron cadence unchanged.
7. Only after database tests pass, atomically switch UI order entry, cancellation, open orders, wallet summary, trades/history, and reservation display to canonical pair_id RPCs.
8. Keep Production migration, Cron/worker changes, merge, and publication blocked until explicit owner approval.

## Required regression matrix

- Legacy reserve then canonical reserve: second request must reject when combined reservations exceed the wallet.
- Canonical reserve then legacy reserve: same result in reverse order.
- Concurrent legacy/canonical placement at the same time: at most one reservation succeeds when combined funds are insufficient.
- Legacy worker fill while canonical funds are reserved: canonical reserved amount remains spendable only by canonical orders.
- Canonical worker fill while legacy funds are reserved: legacy reserved amount remains spendable only by legacy orders.
- Partial fill then cancel on both engines: consumed + released never exceeds original reserve; no amount is released twice.
- Stop-Limit parent-to-child transfer: no interval with duplicate spendable reservation and no interval with missing protection.
- TP/SL execution and cancellation races preserve the same shared escrow invariant.
- Wallet and escrow reconciliation equals the sum of available funds, active reservations, and completed ledger movements.

## Release gate

Do not merge or deploy this PR based solely on green isolated tests. The release gate is the shared-wallet concurrency matrix above plus independent review. The existing UI fail-closed guard must remain enabled until every item passes.


## Verification update — 2026-12-02

- Commit `10577a478df5da1887e23223d91eaabc7df475b8` completed GitHub Actions run #3269 (`exact-decimal`) with **SUCCESS**; all 35 substantive test steps and cleanup completed.
- The run covers canonical lifecycle, isolated Limit worker/cancel tests, two-session races, Stop-Limit and TP/SL paths, source-pinned quote refresh, and the captured legacy function collision harness.
- Run #3269 does **not** contain the cross-ledger shared-USDT escrow concurrency matrix specified above. Therefore this green run is supporting evidence for the existing Draft tests, not evidence that the double-spend blocker is fixed. The UI cutover guard and Draft-only release gate remain in force.


## Status update — final-head disposable verification (2026-12-02)

The earlier statement above that the recorded CI did not include cross-ledger coverage is historical and is superseded by the final-head evidence:

- GitHub Actions run #3330 (46939194976), tested code commit f502164303fca4d13a39a62812fad55f841bc2b6, completed SUCCESS.
- The successful job includes the shared USDT escrow integration across legacy entry and worker, plus a two-session legacy-vs-canonical placement race held behind the common wallet-row lock. It also includes canonical worker protection of legacy holds.
- Therefore the previously identified double-spend scenario has been addressed in the Draft shared-aggregate candidate and its covered disposable regressions pass. Do not describe that specific test gap as still untested.

This is not Production approval or proof of full release readiness. The candidate SQL remains Draft-only. Remaining blockers are the unresolved Production migration replay-set mismatch, absence of independent final SQL/ACL/RLS/dependency review, incomplete atomic pair_id UI lifecycle cutover, and unresolved legacy-to-canonical base-asset balance reconciliation. Production canonical tables are still absent. Keep the UI fail-closed guard enabled; do not activate pairs, run migrations, alter Cron/Worker/Auth permissions, merge, or publish based on this test result alone.


## 2026-12-03 — latest exact-head regression result

- The shared-escrow compatibility candidate remains Draft-only and the UI fail-closed guard remains enabled.
- The current PR head `bc7b1d9576d1d5caaf8a2204c66cbe8bee2a03e5` completed both Push run `47037010632` and Pull Request run `47037018585` successfully. The exact-head workflow completed all recorded substantive steps; no failures were reported.
- The prior cross-ledger tests remain disposable-PostgreSQL evidence only. They do not replace full source-faithful Production DDL/ACL/RLS dependency parity, canonical base-balance reconciliation, atomic pair_id UI lifecycle, independent review, or migration replay rehearsal.
- Fresh read-only Production inventory confirms no canonical relations are installed. No Production mutation, migration, pair activation, Cron/Worker change, merge, or deployment was performed.
