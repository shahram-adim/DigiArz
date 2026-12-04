# Canonical pair RPC contract matrix — 2026-12-04

Status: design evidence only; not a migration or deployment artifact.
Source of truth for this matrix: exact callsites in `src/canonical-pair-trading.js` at PR #77 head before this document was added.
Scope: parameter names and client-side expectations only. SQL types, database constraints, transaction semantics, grants, RLS, and return schema remain to be designed and independently reviewed.

## RPC inventory

| RPC | Exact argument keys sent by adapter | Client-side expectation |
|---|---|---|
| `get_my_demo_wallet_summary` | `{}` | Object with `balance_usdt`, `reserved_usdt`, `available_usdt` as exact decimal strings and `over_reserved === false`; must satisfy available = balance - reserved and reserved <= balance. |
| `place_canonical_market_order` | `p_pair_id`, `p_side`, `p_amount`, `p_idempotency_key` | `p_pair_id` is UUID; side is `buy` or `sell`; amount is positive decimal text (1–24 fractional digits). Response must explicitly include `success: true`. |
| `place_canonical_limit_order` | `p_pair_id`, `p_side`, `p_amount`, `p_limit_price`, `p_idempotency_key` | Same identity/side/amount rules; limit price is positive decimal text. Response must explicitly include `success: true`. |
| `place_canonical_conditional_exit` | `p_pair_id`, `p_order_kind`, `p_amount`, `p_trigger_price`, `p_idempotency_key` | Order kind is `take_profit` or `stop_loss`; pair UUID and positive decimal strings required. Response must explicitly include `success: true`. |
| `place_canonical_stop_limit_order` | `p_pair_id`, `p_side`, `p_amount`, `p_trigger_price`, `p_limit_price`, `p_idempotency_key` | Side is `buy` or `sell`; pair UUID and all positive decimal strings required. Response must explicitly include `success: true`. |
| `place_canonical_stop_limit_sell` | `p_pair_id`, `p_amount`, `p_trigger_price`, `p_limit_price`, `p_idempotency_key` | Dedicated sell entrypoint; pair UUID and all positive decimal strings required. Response must explicitly include `success: true`. |
| `cancel_canonical_limit_order` | `p_order_id` | Canonical order UUID required. Response must explicitly include `success: true`. |
| `cancel_canonical_conditional_order` | `p_order_id` | Canonical order UUID required. Response must explicitly include `success: true`. |
| `cancel_canonical_stop_limit_order` | `p_order_id` | Canonical order UUID required. Response must explicitly include `success: true`. |

All five order-placement RPCs require a caller-generated UUID request key. The server must persist it in an owner-scoped unique constraint; same owner/key/same payload returns the original logical order, while same owner/key/different payload fails closed. Child execution/trigger idempotency remains a separate lifecycle requirement.\n\n## Non-negotiable backend contract still to specify

1. **Identity:** every order, reservation, conditional child, stop-limit parent/child, trade and cancellation is bound to the same canonical `pair_id`; never resolve a ticker inside a financial write RPC.
2. **Authorization:** derive user identity from the authenticated database session; do not accept a client-supplied user ID as authority. Define explicit EXECUTE grants and RLS/table privileges for each object.
3. **Atomicity:** validate quote eligibility, available funds, reservation, order insertion and ledger movement in one transaction. A failed operation must leave no partial reservation or order.
4. **Shared USDT ledger:** all pairs share one USDT wallet; enforce `reserved <= balance` and `available = balance - reserved` under concurrent order placement/cancellation/fills.
5. **Base-asset reservations:** reserve only the required base quantity for sell-side paths; consume/release reservation exactly once through partial fills, cancellation and terminal states.
6. **Lifecycle parity:** conditional exits and Stop-Limit parent/child orders must be idempotent and safe under trigger-versus-cancel races, duplicate worker delivery and retry after transaction failure.
7. **Exact numerics:** use PostgreSQL `numeric` and return decimal strings; never route monetary values through floating-point JSON numbers. Define precision/scale and rounding at every fee/fill boundary.
8. **Quote integrity:** bind quote to the requested pair/base asset and provider identity; enforce freshness and reject missing, stale, future-dated, malformed or mismatched observations.
9. **Return contract:** document stable success/error shapes, generated order/trade IDs, idempotency behavior and retryability before implementing the SQL.
10. **Operational safety:** no Production DDL/DML, migration-ledger edits, grants, RLS, Cron, worker, order-engine, wallet or user-data changes as part of this design stage.

## Required verification before any deployment proposal

- Reconcile the complete 59-entry applied migration ledger and authoritative SQL provenance.
- Implement candidate SQL on disposable PostgreSQL 17 only.
- Test concurrent buy/sell, partial fills, fees, cancellation, conditional exits, Stop-Limit child creation, worker retries and trigger/cancel races using independent sessions.
- Prove ledger conservation and reservation invariants after every success, rejection, rollback and retry.
- Review RLS, grants, SECURITY DEFINER search paths, ownership and function exposure.
- Compare a separately approved read-only Production fingerprint with the rehearsed contract.
- Keep the browser adapter unloaded and PR #77 Draft/unmerged until all gates pass and the owner separately authorizes deployment.

## Evidence boundary

This matrix records what the current browser adapter sends and expects. It does **not** claim that these RPCs exist in Production, that inferred SQL types are final, or that a backend implementation has passed security/accounting review.
