# Canonical Trading Cutover Readiness Audit — 2026-12-02

**Status: BLOCKED — draft-only, not production-ready.** This document records a source audit of branch `audit/56-asset-reconciliation-clean-2026-12-02`. It does not authorize or perform a migration, merge, publish, cron change, worker change, or production write.

## Verified implementation boundary

- `canonical_demo_pairs`, canonical quotes, balances, orders, reservations, trades, conditional orders and Stop-Limit records are defined in the draft schema.
- Canonical market/limit entry RPCs and cancellation exist as draft SQL; a canonical limit worker, quote writer, TP/SL + sell Stop-Limit worker, and buy Stop-Limit draft also exist.
- The canonical quote writer explicitly requires integration into the existing CoinGecko refresh response path; that integration is not established by the SQL draft itself.
- The main `index.html` market list has a canonical pair metadata bridge, but the four UI entry paths (market, limit, conditional exit, Stop-Limit) remain on legacy ticker-keyed RPCs. The wallet UI still reads the legacy `wallets.balance_usdt` path. UI order listing, history, cancel and wallet refresh have not been cut over as one canonical lifecycle.
- The pair-candidate sync trigger and seed currently admit only `bit24`, `kifpool`, and `tabdeal`. This is not yet the full requested exchange universe and cannot substantiate importing every asset from all requested Iranian exchanges.

## Blocking safety findings

1. **Mixed reservation accounting is unsafe.** Canonical buy entry/worker SQL uses `wallets.balance_usdt` while calculating held USDT from `canonical_order_reservations`. Until legacy `order_reservations` are reconciled or both engines are isolated behind a single authoritative reservation ledger, canonical and legacy open orders can compete against the same wallet balance. Do not expose canonical buy placement in the current UI.
2. **Balances are split across ledgers.** Canonical base-asset balances are in `canonical_asset_balances`; the current UI still reads legacy wallet/asset balance data. A partial RPC-only cutover could show one balance while the canonical engine reserves another. No such partial cutover is approved.
3. **Lifecycle is incomplete at the UI boundary.** Market/limit/conditional/Stop-Limit submission, wallet refresh, open orders, cancellation and trade history must switch together and be tested against one pair_id-based identity.
4. **Conditional coverage is incomplete.** The current conditional-exit draft is sell-only. Buy-side TP/SL conditional behavior needs an explicit specification and integration tests; Stop-Limit buy support is a separate draft and does not fill that gap.
5. **Quote refresh is not yet an end-to-end live path.** The CoinGecko-ID quote writer needs source-faithful integration and tests proving stale/out-of-order responses cannot refresh tradability.
6. **Exchange inventory coverage is incomplete.** Current canonical candidate sync is limited to Bit24, KifPool and Tabdeal. Other requested exchanges (including Aban Tether, Wallex, Sarmayex, Raastin and others) require source adapters, identity reconciliation and fixtures before their assets can be counted as imported or tradable.
7. **Independent review and rollout evidence are absent.** No PR reviews or review threads are recorded at this audit point. A disposable source-faithful schema/RPC harness, ACL/RLS/dependency audit, migration-ledger reconciliation, rollback rehearsal and independent review remain release gates.

## Required order of work

1. Reconcile both legacy and canonical wallet/reservation accounting, define one authoritative available-balance calculation, and add concurrency tests covering legacy and canonical orders competing for the same funds.
2. Complete canonical wallet/balance/open-order/history/cancel APIs and tests before changing any UI order-entry path.
3. Integrate CoinGecko-ID quote ingestion into the existing refresh flow without changing Cron cadence or the existing order engine; test stale and reordered responses.
4. Complete buy/sell conditional semantics and all order lifecycle workers in disposable PostgreSQL tests.
5. Expand exchange adapters and source fixtures, then reconcile every candidate by canonical asset ID; ambiguous or unmatched rows remain excluded.
6. Switch the UI atomically to pair_id-based market, order, balance, reservation, cancellation and history paths, with regression tests for duplicate tickers.
7. Obtain independent review, verify migration ledger/ACL/RLS/dependencies, rehearse rollback, and only then request separate explicit authorization for any production cutover.

## Release guard

Until every gate above passes and the owner separately authorizes it, keep PR #75 Draft and unmerged. Do not apply draft SQL, enable candidate pairs, alter production data, change Auth/RLS/roles, or modify any Cron/worker schedule. The existing limit-order engine must remain untouched.
