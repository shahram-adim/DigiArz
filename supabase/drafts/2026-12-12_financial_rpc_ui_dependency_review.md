# Financial RPC and reservation UI dependency review — 2026-12-12

Scope: read-only comparison of selected Production/Test public financial RPCs and inspection of the current default-branch `index.html` call sites for `get_my_order_reservations(uuid[])`. No financial RPC was executed; no orders, reservations, balances, wallets, trades, or transactions were written. No database grants, policies, schema, Auth, Cron, worker, or order-engine settings were changed.

## RPC security surface

- The eight inspected entrypoints (`execute_demo_trade`, `place_limit_order`, `cancel_limit_order`, `place_stop_limit_order`, `cancel_stop_limit_order`, `get_my_order_reservations`, `place_conditional_exit_order`, `cancel_conditional_exit_order`) are SECURITY DEFINER in Production and Test; EXECUTE is available to authenticated and not anon in both environments.
- All reviewed order/reservation cancellation and read paths scope the target order/reservation by the caller identity (`auth.uid()`). The reservation read RPC also constrains its result to the caller's rows and rejects null/empty or more than 100 IDs.
- Production `cancel_limit_order(uuid)` and `cancel_stop_limit_order(uuid)` lack an explicit active-account guard; Test versions include one. `cancel_conditional_exit_order(uuid)` checks active account in both. This is environment drift, not automatically a vulnerability: permitting a deactivated user to cancel their own open order may be necessary to release funds. Product behavior must be decided before any alignment.
- No mutating RPCs were invoked and no live financial rows were inspected.

## UI dependency and 100-ID RPC boundary

Current default-branch `index.html` (blob `bf1f944e4a92c35b912a0007a21b352a1e1996e2`) contains four reservation RPC call paths:

1. `loadQuickTradeReservations()` can gather up to 500 regular order IDs plus 500 conditional order IDs. It calls `getMyOrderReservations()`, which deduplicates and splits requests into sequential batches of at most 100, aggregating returned rows. The previously identified 100-ID boundary mismatch is already fixed in the current default-branch code. The repository QA note records static parsing, unique-ID checks, and a mocked 250-ID test yielding 100/100/50 batches; that mock did not contact Production.
2. `loadConditionalOrders()` limits its source query to 100 rows before the RPC call.
3. `loadStopLimitOrders()` limits its source query to 100 rows; only pending rows are passed to the reservation RPC.
4. `loadOpenOrders()` limits its source query to 100 rows before the RPC call.

Thus, the inspected UI call sites respect the RPC's 100-ID maximum. The batching helper is present on the current default branch; this review did not modify application code.

## Safe disposition

- Keep direct authenticated SELECT on `order_reservations` unavailable in Production; the UI has an owner-scoped RPC contract and does not need broad table grants.
- Do not align cancellation active-account guards until the intended deactivated-account cancellation policy is explicitly decided.
- Remaining validation: isolated Test runtime lifecycle/worker interaction and regression coverage for each bounded UI path. No Production financial writes or migration are authorized by this review.