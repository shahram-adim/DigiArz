# Account Deactivation / Financial Worker Lock-Order Audit — 2026-12-08

Status: **CONFIRMED PRODUCTION LOCK CYCLE; NO SAFE PATCH APPROVED**

Scope: read-only inspection of Supabase Production function definitions plus disposable PostgreSQL two-session rehearsals. No Production writes, migrations, ACL/Auth changes, Cron changes, or Worker/order-engine changes were made.

## Confirmed lock order

The live `public.process_limit_orders()` worker takes locks in this order:

1. `public.orders` row (`FOR UPDATE SKIP LOCKED`)
2. matching `public.order_reservations` row (`FOR UPDATE`)
3. `public.wallets` row (`FOR UPDATE`)
4. updates balances/order/reservation
5. inserts `public.trades` and `public.transactions`; their BEFORE INSERT trigger calls `private.guard_active_account_writes()`, which selects the owner profile `FOR SHARE`.

The live `public.deactivate_my_account()` currently does the inverse at the critical boundary:

1. updates `public.profiles` to inactive (exclusive row lock)
2. updates matching `order_reservations`
3. updates matching `orders` and conditional-order state.

This yields a concrete cycle: deactivation holds profile and waits for reservation; worker holds reservation and waits for profile through the active-account trigger. PostgreSQL detects the deadlock and aborts one transaction.

## Why the profile-lock intake candidate is blocked

Adding `profiles ... FOR UPDATE` to each order-placement RPC is not a complete repair. The current Worker still acquires order/reservation/wallet locks before the insert trigger's profile lock. The deactivation function still acquires profile before reservation. Therefore the cycle remains possible, and adding earlier profile locks to intake can introduce further lock-order interactions. The candidate file `supabase/drafts/2026-12-08_order_entrypoints_profile_lock_candidates.sql` is explicitly marked INCOMPLETE / NOT APPROVED and must not be deployed.

The shared `current_account_is_active()` helper must not be changed to lock: it is also used in RLS policies and would make ordinary row visibility checks acquire locks.

## Safer design direction for a future owner-approved change

A promising design that avoids changing the current Worker is to split deactivation from cleanup into two committed transactions:

**Transaction A — deactivate only**
- Lock/update the profile to inactive and commit.
- Do not update orders or reservations in this transaction.
- Placement RPCs should acquire a **`FOR SHARE`** lock on the profile row directly, check `is_active` while holding it, and keep that shared lock until their transaction commits. Do **not** use `FOR UPDATE` here: the Worker already reaches the profile guard after holding its wallet lock, so an exclusive profile lock in intake could create a new wallet/profile inversion. `FOR SHARE` is compatible with the Worker trigger's own `FOR SHARE`, while it conflicts with deactivation's profile UPDATE. This serializes new order intake against deactivation without serializing intake against fills.
- The existing Worker trigger's `FOR SHARE` then serializes worker fills against the profile update. If deactivation wins, the Worker resumes after commit, sees inactive, and its trade/transaction insert fails; importantly deactivation no longer waits for the worker's reservation lock.

**Transaction B — cleanup after A commits**
- A separately invoked, retryable, owner-authorized cleanup RPC locks/cancels pending orders and releases reservations only after the inactive status is committed.
- If a Worker was already processing, cleanup waits for its row locks; the Worker either commits before cleanup or aborts on the inactive guard. Cleanup must be idempotent and preserve filled amounts and reservation accounting.
- The caller must be able to retry cleanup if the second call fails. The UI/API flow and authorization for this second call require separate review.

A new disposable two-session rehearsal has been added: `supabase/tests/financial_account_deactivation_split_setup.sql` and `supabase/tests/financial_account_deactivation_split_two_session.sh`, wired into the Exact decimal CI workflow. It tests (a) a Worker holding order/reservation/wallet locks while profile-only deactivation commits, after which the real account-guard trigger fails the Worker closed; and (b) an intake transaction holding profile `FOR SHARE` while deactivation waits, then cleanup after both commits. This is a focused lock-primitive rehearsal using the captured guard trigger and synthetic placement transaction; it is **not** a full execution of all four live placement RPCs or a complete deactivation/cleanup implementation. The split design still requires reviewing all placement/cancel/conditional/Stop-Limit paths, locating and updating the frontend deactivation call sequence, and proving cleanup idempotency and accounting before it can be considered a fix. Do not silently add or alter Cron/Worker jobs.

## Additional source-level deactivation recovery risk (requires fresh live confirmation)

A repository source audit also records a separate fail-closed recovery gap in the current deactivation cleanup pattern:

- Reservation release is conditional on valid arithmetic (`0 <= consumed_amount <= reserved_amount`).
- Parent open Limit/Conditional orders may be cancelled independently of whether their reservation row matched the release update.
- The response reports released/cancelled counts but does not identify skipped invalid reservations.
- If the account is already inactive, the function can return early instead of retrying cleanup.

This means an anomalous reservation could remain marked reserved after its parent order is cancelled, and a second deactivation call may not recover it. This is a repository-source finding, **not evidence that any such Production row exists**; the live row state and exact current function behavior must be checked read-only before treating it as a live incident. Safe direction: add a read-only exception report and an explicitly authorized, audited reconciliation path; never auto-release or rewrite suspect amounts without ledger reconciliation. See the prior source audit in `docs/FINANCIAL_RPC_AUDIT_2026-11-20.md` and the handoff entry dated 2026-11-20.

## CI evidence

For commit `0de12c1f3d9be9da932a8bfa7ecee29454bc0df6`, all five associated pull-request workflow runs completed successfully (six jobs total):
- pg_net API-role ACL rehearsal — success
- Day 12 Stop-Limit lock scope differential — success
- Authenticated SECURITY DEFINER race characterization — success
- Exact decimal tests — both jobs success
- pg_net v0.20.4 real-worker ACL rehearsal — success

The new split deactivation/shared-profile intake two-session step (step 43 of the `exact-decimal` job) completed successfully in run [48128221475](https://github.com/shahram-adim/DigiArz/actions/runs/48128221475). Both jobs in that run passed. The other four runs also passed: [48128221445](https://github.com/shahram-adim/DigiArz/actions/runs/48128221445), [48128221368](https://github.com/shahram-adim/DigiArz/actions/runs/48128221368), [48128221413](https://github.com/shahram-adim/DigiArz/actions/runs/48128221413), and [48128221912](https://github.com/shahram-adim/DigiArz/actions/runs/48128221912).

These green runs validate isolated tests and the lock-primitive rehearsal using disposable PostgreSQL fixtures; they do **not** prove that the four live Production placement RPCs or the full split cleanup flow have been changed and validated end-to-end. The confirmed Production lock-order defect remains open.

## Safety status

- Supabase Production: read-only inspection only.
- No migration, function, trigger, table, row, ACL, Auth, Cron, or Worker changed.
- No merge, publish, or deploy.
- PR #77 remains Draft and unmerged.
