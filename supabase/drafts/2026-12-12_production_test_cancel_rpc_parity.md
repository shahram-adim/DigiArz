# Production vs isolated-test cancellation RPC parity — 2026-12-12

Read-only inspection of Production project `gfoaubfilhttnwjykaox` compared with isolated Test project `zrriqwyolcjhbappocuw`. Both projects reported ACTIVE_HEALTHY before inspection. No RPC was invoked and no data/configuration was changed.

## Findings

The ownership predicates are present in Production definitions:
- `cancel_limit_order(uuid)`: selects order by `id = p_order_id AND user_id = auth.uid()`; reservation update also scopes by caller.
- `cancel_conditional_exit_order(uuid)`: selects conditional order and reservation by both order id and caller user id; parent order update also scopes by caller.
- `cancel_stop_limit_order(uuid)`: conditional row, parent order, child order and reservation are scoped by caller user id.
- `get_my_order_reservations(uuid[])`: filters rows by `r.user_id = auth.uid()`.

All four Production functions are SECURITY DEFINER and configured with empty search_path.

## Important environment drift: inactive-account guard
- Production `cancel_limit_order`: no explicit `current_account_is_active()` guard.
- Test `cancel_limit_order`: explicit inactive-account guard.
- Production `cancel_stop_limit_order`: no explicit inactive-account guard.
- Test `cancel_stop_limit_order`: explicit inactive-account guard.
- Production and Test `cancel_conditional_exit_order`: explicit inactive-account guard.

This means the prior isolated test result “inactive user cannot cancel own limit order” does NOT establish Production behavior. Production allows the cancellation path to proceed past the inactive-account check (there is no such check); actual result still depends on order state and valid reservation. This inconsistency should be treated as a product/security policy decision, not silently fixed.

## Safe conclusion
- Production source-level ownership scoping is present in all four reviewed RPCs.
- Runtime cross-user denial was exercised only in Test, not Production.
- Do not claim Production runtime parity.
- Recommend deciding whether deactivated users should retain the ability to cancel/release their own open orders. If yes, Production limit/stop-limit behavior may be intentional and Test should be aligned in a separately approved test-only change. If no, a reviewed Production migration is needed, but none was applied.

No Production writes, RPC execution, schema/grant/policy/Auth/Cron/worker/order-engine changes, merges, deployments, or publishing.
