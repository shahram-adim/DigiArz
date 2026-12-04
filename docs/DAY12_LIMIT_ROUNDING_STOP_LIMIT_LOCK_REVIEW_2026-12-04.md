# DigiArz — Day 12 semantic blocker review (2026-12-04)

Status: **review recorded; both rollout decisions remain blocked**.
Scope: source-faithful audit and isolated test planning only. This document does not authorize SQL execution, Production changes, migration creation, worker replacement, or UI activation.

## Verified source evidence

The following sources were fetched from PR #77 branch `port/canonical-pair-mainline-2026-12-04`:

- Captured Production Limit worker: `supabase/tests/stop_limit_production_process_limit_orders_snapshot.sql`.
- Draft Limit worker: `supabase/drafts/2026-11-15_exact_decimal_process_limit_orders.sql`.
- Captured Production Stop-Limit worker: `supabase/tests/stop_limit_production_worker_snapshot.sql`.
- Applied Stop-Limit base migration: `supabase/migrations/20261113181827_add_stop_limit_order_engine.sql`.
- Applied bounded retry patch: `supabase/migrations/20261115143827_bound_stop_limit_invalid_reservation_retries.sql`.
- Draft Stop-Limit candidate: `supabase/drafts/2026-11-16_exact_decimal_process_stop_limit_orders.sql`.
- Existing source-contract tests: `tests/exact-decimal-sql-drafts.test.js` and `tests/stop-limit-worker-source-parity.test.js`.

### Blocker A — Limit quote gross and fee precision

- Captured Production worker computes `v_gross := v_qty * v_market_price` and `v_fee := v_gross * v_fee_rate` without explicit intermediate rounding.
- Draft exact-decimal worker rounds both gross and fee to 8 USDT decimal places.
- Existing Node source-contract test deliberately asserts this divergence; it is a release blocker, not a resolved defect.
- The distinction can affect tiny fills, fee amounts, available reservation consumption, remaining-reserve release, and whether a quote notional rounds to zero.
- Do not silently choose either implementation. Before choosing, rehearse both policies against identical PostgreSQL 17 fixtures, including: values exactly on half-way rounding boundaries; sub-1e-8 gross; positive gross that rounds to zero; fee values below and above 1e-8; partial fills followed by final fill; and buy/sell reservation conservation.
- Acceptance requires a documented policy for the 8-place USDT ledger, explicit conservation assertions, exact stored wallet/transaction values, and source-faithful comparison with the captured Production behavior. Any changed behavior needs a separately reviewed rollout decision.

### Blocker B — Stop-Limit child-row locking

- Captured Production worker and applied migration use `FOR UPDATE OF c,parent SKIP LOCKED`.
- Draft candidate uses `FOR UPDATE OF c,parent,child SKIP LOCKED`.
- Adding `child` changes the rows locked by the query and therefore may change concurrency, blocking, and child-row lifecycle behavior. It is not automatically safer merely because it locks more rows.
- Existing parity tests intentionally pin the difference.
- Before choosing, build a disposable PostgreSQL 17 two-session matrix covering: concurrent parent claim; concurrent child update; cancellation racing trigger; parent/child state transition; two workers contending for sibling children; and SKIP LOCKED progress/no-starvation. Capture blocking/lock observations and final parent/child invariants.
- Acceptance requires no duplicate child execution, no lost child update, no parent/child status mismatch, cancellation/trigger race safety, bounded worker progress, and explicit confirmation of the intended lock set.

## Day 12 result

1. Both differences are confirmed against the checked-in source snapshots and applied migration source.
2. Existing tests already detect both differences; no duplicate test was added.
3. No authoritative evidence in this repository establishes which changed semantics the owner wants for a future rollout. Therefore neither draft behavior is promoted or rewritten in this review.
4. Next safe action: add isolated PostgreSQL 17 differential fixtures for the two policy matrices, then record results and request owner decision only if the evidence leaves a genuine product-policy choice.

## Safety boundary

- PR #77 stays Draft/open/unmerged.
- No Production SQL, migration, schema, data, grant, RLS, Auth, Cron, Worker, order-engine, or UI activation changes.
- No deployment, publishing, paid service, or new infrastructure.


## Isolated lock-scope differential added

- Added `supabase/tests/day12_stop_limit_lock_scope_setup.sql` and `supabase/tests/day12_stop_limit_lock_scope_race.sh`, plus dedicated workflow `.github/workflows/day12-stop-limit-lock-differential.yml`.
- The two-session test holds the parent and conditional row locks, then attempts a concurrent child update with a short lock timeout. It runs both query shapes: `FOR UPDATE OF c,parent SKIP LOCKED` and `FOR UPDATE OF c,parent,child SKIP LOCKED`.
- Expected and intentionally different outcomes: the parent-only lock set permits the independent child update; including the child row blocks that update until the worker transaction releases it. This demonstrates the concrete concurrency effect; it does not declare either policy correct.
- Dedicated CI for this new workflow is pending verification. Day 12 remains in progress until its exact-head run passes and the broader six-case worker matrix is adequately covered.
- This test uses disposable PostgreSQL 17 tables only. It does not invoke either Production or draft worker, and makes no live changes.
