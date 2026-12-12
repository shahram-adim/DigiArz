# 2026-12-12 test-project RLS query-plan and advisor follow-up

Scope: read-only inspection of Supabase test project `zrriqwyolcjhbappocuw`. No schema, policy, data, index, Auth, Cron, worker, or order-engine changes.

## Query plans under authenticated role

All EXPLAIN statements were run in a transaction with a synthetic JWT subject and ended with ROLLBACK.

- `public.orders WHERE user_id = auth.uid()`: Index Scan using `orders_id_user_id_unique`; owner equality is an Index Cond; active-account predicate remains a Filter.
- `public.asset_balances WHERE user_id = auth.uid()`: Bitmap Heap Scan using `asset_balances_user_asset_unique`; owner equality is an Index Cond; active-account predicate remains a Filter.
- `public.wallets WHERE user_id = auth.uid()`: Seq Scan; current table estimate is cost 0.00..1.31 for one estimated row. This is not evidence that a new index is warranted; relation size and production query workload must be assessed before proposing one.

These plans show the planner can use existing owner indexes for orders and asset balances. They do not measure runtime latency and do not prove a before/after improvement from the proposed initplan rewrite.

## Current test-project Performance Advisor snapshot

- `auth_rls_initplan`: 11 findings remain. This is expected because no persistent policy rewrite has been applied; the rollback-only rehearsal cannot change a separate Advisor session's view.
- `unindexed_foreign_keys`: 2 findings remain: `exchange_asset_observations(coingecko_id)` and composite `order_reservations(order_id,user_id)`.
- `unused_index`: 19 notices. No index was dropped; order-engine and market indexes are intentionally untouched.

## Decision

Do not create indexes based solely on this snapshot. Next safe step is to compare relation sizes, existing index definitions, and representative workload/query statistics in the test project, then propose narrowly scoped candidates. Persistent RLS policy changes still require explicit approval and separate post-change Advisor verification.
