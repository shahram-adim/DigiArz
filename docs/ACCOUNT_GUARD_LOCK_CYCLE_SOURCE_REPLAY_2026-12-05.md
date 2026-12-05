# Account-guard lock-cycle source replay — 2026-12-05

## Read-only Production source capture

A catalog-only SELECT against Supabase Production re-read:
- `private.guard_active_account_writes()` exact body, including `SELECT ... FROM public.profiles ... FOR SHARE`.
- All three live BEFORE INSERT trigger definitions: `guard_active_account_orders`, `guard_active_account_trades`, and `guard_active_account_transactions`.
- Full current definitions of `public.deactivate_my_account()` and `public.process_limit_orders()`.

No user rows, balances, orders, trades, transactions, secrets, or auth records were queried. No Production writes were made.

## Disposable replay improvements

- The account-guard setup now installs the exact captured guard function and all three Production trigger targets.
- It installs the exact captured `public.deactivate_my_account()` function body, with only `auth.uid()` stubbed to a fixed synthetic UUID.
- The worker session holds order, reservation, and wallet locks in the order reflected by the live Limit worker, then inserts a trade and transaction, invoking the real captured BEFORE INSERT guard triggers.
- The post-deadlock assertion accepts only either atomic outcome: worker commits both trade+transaction while deactivation rolls back; or deactivation commits profile/order/reservation state while worker rolls back. Mixed ledger writes and inconsistent order/reservation state fail the test.

## Scope boundary

This is a source-faithful replay of the captured deactivation function and guard triggers plus the relevant worker lock sequence, not a full replay of every dependency and production schema/ACL. The full schema-only dependency graph and worker function replay remain open. This CI test demonstrates a reproducible lock-order deadlock in the synthetic fixture; it does not establish that a Production deadlock occurred.

## CI

- Earlier synthetic fixture passed in Exact Decimal run 47496706763.
- Expanded replay code head: `3d54dff98ac15e15cade84789451b98da2cef00b`.
- Exact Decimal run 47497156061 and Stop-Limit differential run 47497156085 were queued/in progress when this note was written. Do not mark the expanded replay passed until the exact-head run reports SUCCESS.

## Safety

PR #77 remains Draft/open/unmerged. No Production SQL write, migration, deploy, merge, Auth/RLS/ACL/grant, Cron/Worker, order-engine, or asset import changes. No paid services.

## CI feedback and correction

- Expanded replay run `47497204217` produced the intended PostgreSQL deadlock, with the trace showing the trade INSERT's `guard_active_account_writes()` waiting on the profile row while `deactivate_my_account()` was the opposing transaction.
- That run failed because the test's wait predicate incorrectly searched `pg_stat_activity.query` for an inner UPDATE statement; PostgreSQL reports the outer `SELECT public.deactivate_my_account()` call for a PL/pgSQL function. This was a test-observation bug, not evidence against the deadlock reproduction.
- Corrected the predicate to wait for the deactivation application session with `state='active'`, `wait_event_type='Lock'`, and the outer function-call query. Correction commit: `8b96eacc855de9fe80b151b388b153521a17f2dd`.
- Exact Decimal rerun `47497421861` and Stop-Limit differential rerun `47497421877` were queued/in progress after this correction. The corrected replay remains unverified until the run finishes SUCCESS.
