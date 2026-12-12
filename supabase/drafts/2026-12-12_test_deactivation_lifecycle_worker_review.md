# Test-only deactivation lifecycle rehearsal and worker boundary review — 2026-12-12

## Execution boundary

All executable fixture work was limited to the isolated Test project `zrriqwyolcjhbappocuw`. One transaction created a synthetic profile, five synthetic orders (Limit, Take-Profit, triggered Stop-Limit parent/child, and pending Stop-Limit), four synthetic reservations, and three conditional-order rows; it invoked `public.deactivate_my_account()` and asserted the resulting states. The transaction was explicitly rolled back. A subsequent read-only check confirmed zero remaining synthetic profiles, orders, reservations, or conditional rows. Production was not accessed for writes and no production financial RPC was executed.

## Lifecycle rehearsal

The transaction completed without SQL error, meaning all 12 explicit assertions passed:

1. Deactivation returned success and the synthetic profile became inactive.
2. Partially filled Limit order was cancelled; its remaining reservation amount (8 of 10, after 2 consumed) was released.
3. Pending Take-Profit parent and conditional row were cancelled; its reservation was released.
4. Triggered Stop-Limit child Limit order was cancelled and its remaining reservation amount (3 of 4, after 1 consumed) was released.
5. Triggered Stop-Limit parent order and conditional row were synchronized to cancelled.
6. Pending Stop-Limit parent and conditional row were cancelled; its reservation was released.
7. A subsequent `cancel_limit_order` call for the inactive synthetic user was rejected with the expected `Account is inactive` guard in Test.

Post-rollback counts: synthetic profiles=0, orders=0, reservations=0, conditional rows=0.

## Worker boundary review (source/catalog only)

- Test contains `process_limit_orders()`, `process_conditional_orders()`, and `process_stop_limit_orders()` as SECURITY DEFINER functions with empty search_path.
- Source review shows limit/conditional trigger loops select only active profiles for new executions; order processing uses row locks / SKIP LOCKED, and cycle-level advisory locks are present.
- Stop-Limit processing has a separate synchronization pass for already-triggered parent/child state before it selects new pending Stop-Limit orders for active profiles.
- The Test database does not expose a `cron.job` relation (`cron` schema/catalog absent), so scheduler registration or actual scheduled invocation cannot be verified here. Worker functions were deliberately not invoked because they mutate orders, reservations, wallets, balances, trades, and transactions.
- Function EXECUTE privilege checks returned false for anon, authenticated, and service_role on these worker entrypoints. Their actual scheduler/owner invocation path remains unverified; do not grant privileges or alter scheduling based on this inspection.

## Remaining risk / disposition

- Test cancellation guards reject inactive-account cancellation for Limit and Stop-Limit; Production currently differs for those two RPCs. No alignment was made. Product policy still needs to decide whether deactivated users must be allowed to cancel their own open orders to release funds.
- This rehearsal validates the Test deactivation function's transactional state changes, not the Production implementation, external scheduler delivery, or worker concurrency under live load.
- No Production writes, migrations, grants, Auth changes, Cron changes, worker changes, order-engine changes, merges, or deployments were performed.