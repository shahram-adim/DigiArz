# Day 13 — Canonical order backend acceptance gate

Date: 2026-12-04
Branch: `port/canonical-pair-mainline-2026-12-04`
Status: acceptance specification only; prototype RPCs exist in draft SQL, but no Production changes.

## Verified baseline

- The browser adapter requires UUID `idempotency_key` on all five placement entrypoints and forwards it as `p_idempotency_key`.
- The draft order table has `UNIQUE (user_id, idempotency_key)`; the ledger has a unique idempotency key and trades have a unique idempotency key.
- The draft RPC file currently defines four functions: `get_my_demo_wallet_summary()`, `place_canonical_market_order(uuid,text,text,uuid)`, `place_canonical_limit_order(uuid,text,text,text,uuid)`, and `cancel_canonical_limit_order(uuid)`.
- Of the adapter's eight write/cancel RPC calls, three are present (Market placement, Limit placement, and Limit cancellation). Five are still absent: `place_canonical_conditional_exit`, `place_canonical_stop_limit_order`, `place_canonical_stop_limit_sell`, `cancel_canonical_conditional_order`, and `cancel_canonical_stop_limit_order`. Those adapter paths cannot work until matching server RPCs are implemented and tested.
- The canonical market worker is not implemented. The worker acceptance contract is design/test criteria only; execution policy values remain an explicit owner decision.
- Source review found the dormant Market intake prototype hard-codes `v_max_slippage_bps := 100` and uses it to calculate the buy reservation buffer. This is an unapproved placeholder, not an owner-approved execution/risk policy. It must not be treated as an approved bound or activated; revise it only after the owner explicitly selects the policy and align the worker enforcement with that decision.
- Canonical schema/RPC objects are absent from the live Production catalog (0/8 relations and 0/9 RPCs in the read-only fingerprint). The adapter must remain dormant.
- CI snapshots recorded in earlier revisions refer to earlier PR heads and are historical, not evidence for the current head. Check the exact current PR head and its workflow runs before relying on CI status.

## Mandatory server-side idempotency tests

1. Same owner + same UUID + same canonical payload: return the original order/result; create no second order, reservation, child, trade, or ledger effect.
2. Same owner + same UUID + different pair, side, order type, amount, trigger, or limit price: reject with a stable conflict error; preserve the original order and all balances/reservations.
3. Different owners + same UUID: remain isolated; one owner's key must not reveal or block another owner's order.
4. Two concurrent requests from the same owner with the same UUID and payload: serialize on the owner/key uniqueness boundary; exactly one order and one reservation lifecycle may be created; both callers receive the same canonical result.
5. Retry after transaction rollback: no partial order, reservation, child, trade, or ledger rows survive; a subsequent retry can create exactly one complete result.
6. Replays after cancellation or terminal status: return the original terminal order; never silently recreate or reopen it.

## Atomic accounting and ownership acceptance tests

- Buy reservation is quote-asset (USDT) scoped; sell reservation is canonical base-asset-ID scoped.
- The shared USDT wallet is not partitioned by pair. Reservations across two pairs consume the same owner's quote availability.
- For every order: reserved = consumed + released + still-reserved; no negative remainder and no over-reservation.
- Partial fills conserve each asset exactly at the chosen decimal scale; trade, fee, consume and release ledger entries are atomic with the order lifecycle.
- Ledger is append-only; all financial rows and child relations remain owner- and pair-consistent.
- A child conditional/stop-limit order is created at most once, linked to the same owner and pair, and cancellation/trigger/retry transitions are atomic.
- Cross-owner reads, writes, replay responses, cancellation and child access fail closed.

## Market execution policy — explicit owner decision required

Do not implement Market placement until one execution model is approved:
- pending order handed to a separately specified canonical worker; or
- immediate execution against a server-locked fresh quote.

The approved contract must also define maximum quote age, price-movement/slippage bound, buy-side quote reservation including fees/buffer, sell-side base reservation, partial-fill behavior, and exact fee/gross rounding. No value or policy is inferred here from the legacy engine or UI.

## Implementation gate

Only after the above contract is approved:
1. Implement missing write/cancel RPCs in a disposable PostgreSQL 17 prototype, never in `supabase/migrations/` initially.
2. Specify and implement the canonical worker only after the owner approves its execution and risk policy.
3. Add deterministic single-session, two-session concurrency, rollback, replay, ledger-conservation and owner-isolation tests.
4. Run the exact PR-head CI and inspect all job steps.
5. Obtain independent review and explicit owner authorization before any Production migration/deployment.

## Safety

PR #77 remains Draft/open/unmerged. Do not load the adapter in the live UI. No Production SQL, migration, schema/data, Auth/RLS/ACL, Cron/Worker, order-engine, wallet, balance, permission, deployment, merge or release changes are authorized by this document.
