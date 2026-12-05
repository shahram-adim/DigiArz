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


## 2026-12-05 — exact-head CI and expanded catalog-only capture

- Exact PR head `093fdd4f7c2d5aa1ccc224c34f796993c316180b` is verified by both workflows:
  - Exact Decimal run `47497676690`: completed SUCCESS; all 35 substantive steps passed, including the two-session financial worker/deactivation lock-cycle detection and the synthetic account-guard replay.
  - Day 12 Stop-Limit lock-scope run `47497676706`: completed SUCCESS.
- A further catalog-only Production SELECT captured the full current definitions of `process_limit_orders()`, `deactivate_my_account()`, `guard_active_account_writes()`, and the worker's `get_demo_trading_fee_rate(text,text)` dependency. The fee routine reads `public.demo_trading_fees`; this relation and fee routine are now explicit dependencies for the next isolated replay.
- Captured the three account-guard BEFORE INSERT trigger definitions and enumerated additional FK/constraint triggers on the relevant financial tables. The targeted relation snapshot includes columns/types/defaults, constraints, indexes, RLS flags, owners and table grants for profiles, orders, reservations, conditional orders, wallets, asset balances, trades, transactions, market prices and demo trading pairs.
- Captured routine ownership/ACLs: the three guarded routines and fee routine are owned by `postgres`; `process_limit_orders()` execute ACL is postgres/service_role; `deactivate_my_account()` is postgres/authenticated/service_role; private guard is postgres-only; fee routine is postgres/service_role/authenticated. No grants or permissions were changed.
- PostgreSQL catalog dependency rows alone do not fully enumerate SQL object references embedded in PL/pgSQL bodies; manual source-reference inventory remains necessary. This capture is still targeted, not a complete schema-only dump of every transitive relation, policy, role attribute, extension, or worker dependency.
- No user/financial rows were read. No Production write, migration, permission/ACL/RLS/Auth/Cron/Worker/order-engine change, merge, deployment or paid service was performed.
- PR #77 remains open, Draft and unmerged. The synthetic deadlock reproduction remains evidence of a reproducible fixture cycle, not proof of a Production deadlock occurrence.
