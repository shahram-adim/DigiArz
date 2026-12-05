# Financial account-guard lock-cycle CI verification — 2026-12-05

Status: disposable PostgreSQL 17 regression passed; source-parity scope is intentionally limited. No Production or Recovery-Test action.

## Exact PR-head workflow evidence

PR #77 branch: `port/canonical-pair-mainline-2026-12-04`
Tested commit: `922b0571ca1c259fadb674e35ce86a3bcc56b33f`

- Exact Decimal workflow run [47498334097](https://github.com/shahram-adim/DigiArz/actions/runs/47498334097): SUCCESS; all 35 substantive test steps passed (job completion included).
- Stop-Limit lock-scope workflow run [47498334120](https://github.com/shahram-adim/DigiArz/actions/runs/47498334120): SUCCESS; all 8 substantive steps passed.
- Exact Decimal steps 34–35 completed:
  - PostgreSQL detected the synthetic parent-order/reservation lock inversion.
  - The focused account-guard test reproduced a profile-trigger/reservation lock cycle and passed its post-deadlock atomicity checks.

## What the focused test establishes

The disposable fixture installs the captured `public.deactivate_my_account()` body and captured `private.guard_active_account_writes()` trigger body, including all three INSERT guard triggers on orders, trades and transactions. With synthetic rows and two independent PostgreSQL sessions, it constructs the relevant ordering:

1. Worker-shaped session locks order → reservation → wallet.
2. Deactivation executes and locks the profile, then waits while updating the reservation.
3. Worker-shaped session inserts a trade/transaction; the guard trigger requests profile FOR SHARE.
4. PostgreSQL detects the cycle and aborts one transaction.

The test verifies atomic rollback: either the worker ledger pair commits with the account still active and reservation unchanged, or the worker inserts are both absent while deactivation commits the inactive account, released reservation and cancelled order.

## Important scope limitation

This is a focused lock-mechanism regression, **not** a complete source-faithful replay of `process_limit_orders()` or the full Production schema. The worker side deliberately mirrors the relevant lock sequence with explicit SQL and a controlled sleep; it does not invoke the complete Limit worker function. The deactivation and account-guard function bodies are the captured bodies described in the test. The fixture is synthetic and minimal, without the complete Production DDL, all constraints, ACLs, RLS policies, extensions and transitive dependencies.

Therefore:
- The lock cycle is reproducible under the captured lock/trigger mechanism.
- PostgreSQL transaction atomicity is verified for the tested synthetic interleaving.
- This does not establish how often the interleaving occurs in Production, prove a Production deadlock has occurred, or validate every worker/deactivation interleaving.
- A full source-faithful replay remains blocked until authoritative schema-only DDL and complete dependency definitions are reconciled.

## Next safe gate

1. Preserve the passing focused regression; do not weaken it or describe it as a full worker replay.
2. Recover/reconcile authoritative schema-only DDL, constraints, indexes, triggers, functions, policies, grants, auth/extension dependencies and ownership for the full dependency closure.
3. In disposable PostgreSQL only, replace the worker-shaped SQL with the exact captured `process_limit_orders()` body and run both lock winners, then extend to conditional and Stop-Limit worker/deactivation interleavings.
4. Assert bounded completion, SQLSTATE/deadlock victim, whole-transaction rollback, order/conditional terminal states, reservation conservation, wallet/asset balances and ledger/trade counts.

No Production writes, migration, permission/RLS/Auth change, Cron/Worker invocation or reschedule, order-engine change, merge or deployment was performed. Keep PR #77 Draft and unmerged.
