# Shared reservation lock-order audit — 2026-12-05

Status: source-level audit only; no SQL, migration, worker, Cron, Production data, or permissions changed.
Target: PR #77 branch port/canonical-pair-mainline-2026-12-04.
Evidence is the checked-in migration source on this branch, not a fresh Production fingerprint.

## Executive finding

The existing race suite proves several pairwise worker/cancel interleavings, but it does not yet establish one global lock-order contract across all paths that can mutate a user's shared wallet, asset balance, order, conditional parent/child, and reservation rows.

The clearest inversion is account deactivation versus financial workers:

- Limit worker candidate locks order → reservation → wallet.
- Account deactivation updates reservation rows before it updates their order rows.
- Conditional worker locks conditional/order rows before reservation; conditional deactivation updates reservation rows before order and conditional rows.

A concurrent worker/deactivation transaction can therefore acquire the same two row classes in opposite order. PostgreSQL deadlock detection preserves atomicity by aborting one transaction, but this can cause retries/failures and must be explicitly tested and handled. This is not evidence that a deadlock has occurred in Production.

## Source-observed lock paths

| Path | Observed acquisition / mutation order | Source |
|---|---|---|
| Limit worker | order row (FOR UPDATE SKIP LOCKED) → reservation row (FOR UPDATE) → wallet row (FOR UPDATE); sell settlement also updates asset balance | supabase/drafts/2026-11-15_exact_decimal_process_limit_orders.sql |
| Limit cancellation | order row → reservation row (documented by the Limit worker's shared-prefix comment and the cancellation lifecycle fixture) | Limit cancellation fixture and worker candidate |
| Limit placement | wallet row → for sell, asset-balance row; then reads aggregate reservations and inserts order/reservation | supabase/migrations/20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql |
| Market execution | wallet row → for sell, asset-balance row; quote rows are read with share locks | same Market/Limit migration |
| Conditional worker | conditional + parent order rows (FOR UPDATE OF c,o SKIP LOCKED) → reservation row → releases its reservation → invokes Market execution (wallet / asset balance) | supabase/migrations/20261113162051_add_demo_take_profit_stop_loss_engine.sql |
| Conditional cancellation | conditional row → reservation row → parent order row → conditional status update | same TP/SL migration |
| Stop-Limit pending cancellation | conditional row → parent order row → reservation row | supabase/migrations/20261113181827_add_stop_limit_order_engine.sql |
| Stop-Limit triggered cancellation | conditional → parent → child order; delegates child cancellation to Limit cancellation (child → reservation) | same Stop-Limit migration |
| Stop-Limit trigger worker | conditional + parent order rows → reservation row → calls Limit placement (wallet / asset balance) | same Stop-Limit migration |
| Stop-Limit parent sync | conditional + parent rows only in the migration source; child is read but not locked | same Stop-Limit migration, sync loop |
| Account deactivation — Limit | updates matching reservation rows first, then updates open Limit order rows | TP/SL migration's deactivate_my_account() |
| Account deactivation — conditional | updates conditional reservation rows first, then conditional order rows, then conditional rows | same TP/SL migration |

## High-priority concurrency gaps

1. **Worker ↔ deactivation inversion.** Limit worker is order → reservation, while deactivation is reservation → order. Conditional worker is conditional/order → reservation, while deactivation is reservation → order → conditional. Add real two-session tests against the exact captured function bodies, with one session holding the first lock while the other enters the opposing path. Assert bounded completion, one coherent terminal state, and reservation conservation regardless of which transaction is chosen as deadlock victim.
2. **Cross-engine wallet contention.** Limit worker, Market execution, conditional execution, and Stop-Limit trigger all converge on wallet/asset-balance settlement, but their earlier order/conditional/reservation locks differ. Exercise mixed Market/Limit/TP-SL/Stop-Limit operations for the same owner and shared USDT wallet, not only same-order worker/cancel races.
3. **Conditional cancellation versus conditional worker.** The worker query locks both conditional and parent order rows in one query; cancellation locks conditional first and later updates the parent. The query's physical row-lock acquisition order must not be inferred from SQL text alone. Test both lock winners with captured source and assert no partial release or double execution.
4. **Stop-Limit child synchronization parity.** The checked-in migration sync query uses FOR UPDATE OF c,parent SKIP LOCKED; the draft worker candidate uses FOR UPDATE OF c,parent,child SKIP LOCKED. The latter protects the child from concurrent Limit fill while syncing the parent, but the passing candidate test is not proof of migration parity. Resolve the source/candidate difference only in a separately reviewed draft and test it against the captured migration source.
5. **Retry semantics.** If deadlock/serialization errors are expected under the chosen lock protocol, document which outer worker invocation retries, ensure retries are bounded, and prove that the entire failed transaction rolls back without leaking reservation or ledger effects.

## Required next disposable-PostgreSQL test matrix

- Limit worker ↔ account deactivation (worker-first and deactivation-first).
- Conditional worker ↔ account deactivation (both winners).
- Stop-Limit trigger ↔ account deactivation (both winners).
- Limit worker ↔ Market/Limit placement for the same owner and same wallet.
- Conditional execution ↔ Limit worker with different orders but same owner/wallet/base asset.
- Stop-Limit child Limit fill ↔ parent synchronization ↔ cancellation.
- Three-session contention: one worker, one cancellation/deactivation path, and one new placement; assert no over-reservation, duplicate fill, orphan child, or ledger imbalance.
- Inject deadlock victim/transaction retry and assert idempotent terminal outcome and exact reservation conservation.

Every test must use independent PostgreSQL sessions and the exact captured SQL bodies plus faithful schema/constraints. Avoid no-op stubs for financial entrypoints. Report deadlock victim, SQLSTATE, retry behavior, final order/parent/child states, reservation consumed/released totals, wallet, asset balance, and ledger/trade counts.

## Safety boundary

- This document is a review artifact only.
- Do not apply migrations, alter Production, invoke or reschedule any live worker/Cron, or touch live order/account data.
- Keep PR #77 Draft and unmerged.
- Do not implement or activate the canonical order worker until the cross-path locking, accounting policies, and independent review gates are closed.


## Fixture-fidelity inspection — 2026-12-05 follow-up

The existing CI race fixtures were inspected by blob SHA on this branch before deciding whether they can safely be extended into the deactivation matrix:

| Fixture/source | Inspected blob SHA | What it actually provides | Limitation for the proposed deactivation race |
|---|---|---|---|
| `supabase/tests/exact_decimal_conditional_exit_setup.sql` | `8e2b8a8cda3f77c4bbebd18b444c1acbd9c99b95` | Hand-built minimal tables for profiles, orders, wallets, asset balances, reservations, trades, transactions and conditional orders; local auth.uid/current_account_is_active helpers | This is a purpose-built test schema, not a replay of the full production schema, constraints, triggers, grants or RLS policies |
| `supabase/tests/exact_decimal_conditional_cancel_race_setup.sql` | `c268533c5629acd3a6e1e0e3afc2e87536501d4f` | Inserts two conditional orders/reservations and replaces `cancel_conditional_exit_order` with a fixture-local body; installs a sleep trigger on trade insert | The cancellation body is a copied test implementation and the sleep trigger deliberately pauses a fill; neither reproduces account deactivation |
| `supabase/tests/exact_decimal_limit_worker_setup.sql` | `d4ee3de4500047ad73b387228d5f170e7e8ca9a5` | Minimal Limit worker tables and a fee helper | No account-deactivation function or canonical schema provenance |
| `supabase/tests/exact_decimal_cancel_setup.sql` | `755c88f49e575231bd2a35df5563b40f81249e1a` | Fixture-local `cancel_limit_order` function | The function is test-defined; it is not itself proof of byte-for-byte migration parity |
| `supabase/migrations/20261113162051_add_demo_take_profit_stop_loss_engine.sql` | `3360c21a69b7fae83a7f2494428367d1b7658e81` | Contains the checked-in `deactivate_my_account()` implementation and conditional worker/cancellation bodies | It alters an assumed pre-existing schema and references Supabase auth/cron objects; this migration alone is not a self-contained schema bootstrap |

The migration's deactivation function first changes the profile to inactive, then updates Limit reservations before Limit order rows; it next updates conditional reservations before conditional order rows and finally conditional rows. The conditional worker, in contrast, locks conditional and parent order rows before it locks the reservation. This supports the source-level inversion hypothesis, but it does not prove a live deadlock.

The existing conditional race test deliberately tests worker-vs-cancel in both winners; it does not test worker-vs-deactivation. Reusing its local cancellation function or its delayed-trade trigger as a deactivation substitute would not test the identified lock inversion.

### Safe next implementation gate

Before adding a worker/deactivation race script, build a disposable fixture that:
1. starts from the same base DDL and constraints used by the captured migration chain (including the exact profile, order, reservation and conditional-order relationships);
2. installs the exact checked-in `deactivate_my_account()` and worker function bodies from the migration/candidate under test, without replacing them with no-op stubs;
3. runs both lock winners in independent PostgreSQL sessions and explicitly waits until each transaction owns its intended first lock before starting the opposing transaction;
4. records SQLSTATE/deadlock victim and verifies full rollback, terminal parent/conditional/order states, reservation consumed-plus-released conservation, and wallet/asset/ledger/trade invariants;
5. labels any test against draft candidate functions separately from tests against the captured migration functions.

Until the base-schema provenance is established, do not claim a source-faithful end-to-end deactivation race and do not manufacture a green test from a partial schema. This follow-up remains documentation-only and does not change Production, migrations, live Cron, workers, order-engine behavior, or permissions.


## CI verification follow-up — 2026-12-05

The exact-decimal workflow associated with head `568472b03a9e3699333923eb503d5380e69e0bfa` completed successfully:

- Workflow run: [47483648717](https://github.com/shahram-adim/DigiArz/actions/runs/47483648717) — job `exact-decimal`, conclusion `success`.
- The run completed the disposable PostgreSQL 17 exact-decimal rollout rehearsal, atomic preflight/lock-timeout/rollback checks, isolated Market/Limit/Stop-Limit/TP-SL lifecycle integrations, two-session worker/cancel and conditional execution races, canonical pair/RLS rehearsal, Market idempotency races, quote-freshness-after-wallet-lock check, provider-native identity mapping rehearsal, and Toman history concurrency regression.
- Independent lock-scope run: [47483648647](https://github.com/shahram-adim/DigiArz/actions/runs/47483648647) — conclusion `success`.

These successful CI checks validate the workflows and disposable fixtures actually executed; they do not establish that the separate account-deactivation-vs-financial-entrypoint race has a source-faithful base-schema fixture. That gate remains open until authoritative DDL and dependency provenance are recovered. No Production database, migration, live Cron/Worker, permission, or deployment action was performed. PR #77 remains Draft and unmerged.


## Additional schema-provenance evidence and current CI — 2026-12-05 follow-up

A targeted re-read of the existing bootstrap plan and Stop-Limit QA record refines the earlier source-recovery status:

- A prior catalog-only inspection in the data-bearing Recovery-Test restore recorded 32 tables, 239 columns, 116 constraints, 63 indexes, five non-system triggers and 21 policies across public/private schemas. It also recorded three account-guard triggers on INSERT for `orders`, `trades`, and `transactions`, all invoking `private.guard_active_account_writes()`.
- Snapshot fingerprints recorded there: `current_account_is_active()` = `d932cd1d0da21bb96bdc0a381f7dcbc3`; `get_demo_trading_fee_rate(text,text)` = `546d80d7105228ed97da26c5ed0c7b7f`; `deactivate_my_account()` = `2081e024a2b815aa2c6ebf6470fa2bce`; `private.guard_active_account_writes()` = `29b8e23c1de8eb4762a8cf1a9c9343ce`. These are snapshot fingerprints, not current Production proof and not function definitions suitable for installation.
- Recovery-Test was restored from a backup containing user data. The earlier inspection read metadata only; it is expressly not an authorized financial test harness. Do not query business rows, run races, or derive a test database from it. Its restore also omitted ACLs via `pg_restore --no-owner --no-acl`.
- This evidence narrows the uncertainty: account-guard trigger names and object fingerprints were observed in a historical restored snapshot, but the exact trigger/function definitions, complete source DDL, ACLs and applied-migration ledger still require safe, source-backed reconciliation. Do not treat fingerprints as source parity.

CI for documentation head `ae5254a9fa094b40150672f7d95472b2a6f6de1a` is running:
- [Exact decimal tests, run 47483852706](https://github.com/shahram-adim/DigiArz/actions/runs/47483852706): in progress; 8 of 34 steps completed at this check, no failures observed.
- [Day 12 Stop-Limit lock scope differential, run 47483852678](https://github.com/shahram-adim/DigiArz/actions/runs/47483852678): in progress; 4 of 7 steps completed at this check, no failures observed.

No new race harness was added because the historical fingerprints are not a substitute for the actual DDL/function bodies. No Production/Recovery-Test data, migration, Cron, Worker, ACL, or deployment was changed.


## Repository-wide base-schema provenance search — 2026-12-05

A complete recursive Git tree inspection was performed against both the current PR head tree and `main` (same tree SHA `7f8935901d7944f3818c471aefc626401d1e2d66`). The tracked SQL files include the engine migrations, test fixtures, draft rollout SQL and read-only audit queries; no base-schema dump, initial financial-table creation migration, or schema-only bootstrap artifact is present in that tree. The migration-path history endpoint returned 44 commits; its earliest returned migration-path commit is `71e162128844551b2a801a1df15c6215a8688040` on 2026-11-13 16:16 UTC, titled “Track active-account enforcement database migration”. The checked-in migration chain therefore begins with incremental engine/security changes rather than the original definitions of profiles, orders, wallets, asset_balances, order_reservations, helper functions, and all triggers.

This is a bounded repository finding, not proof that no authoritative schema exists elsewhere (e.g. a safely supplied schema-only export or controlled database catalog capture). GitHub code search also found no checked-in `CREATE TABLE public.profiles`, `CREATE TABLE public.orders`, or definition of `private.guard_active_account_writes()` outside test scaffolding/docs. The next valid gate remains obtaining authoritative schema-only DDL and trigger/function definitions through an approved secret-safe route, then reconstructing only synthetic data in disposable PostgreSQL 17. The encrypted backup remains unusable here without its separately managed decryption key; do not ask for or print that key.

Current PR-head CI at the time of this repository search: Exact Decimal run `47483940948` and Lock Scope run `47483940961` were still in progress (10/34 and 4/7 steps respectively at the latest poll; no failures observed). These runs belong to head `323026d3c28b4e8adef2c2e794a3cea378749fb8`; no test result is inferred from progress.


## PR-head CI and artifact inventory follow-up — 2026-12-05

For PR #77 head `eba479c4896fe5eabcbb52c2292b5aa18e8fbe11`, both currently associated checks have now completed successfully:

- [Exact Decimal workflow run 47484074814 (run 3809)](https://github.com/shahram-adim/DigiArz/actions/runs/47484074814): success, 35/35 steps. The two-session owner-scoped idempotency race step completed successfully.
- [Lock Scope workflow run 47484074784 (run 141)](https://github.com/shahram-adim/DigiArz/actions/runs/47484074784): success, 8/8 steps. The parent-only and parent-plus-child row-lock rehearsal completed successfully.

These are positive results for the exact-decimal and lock-scope checks that ran. They do not execute or prove the outstanding source-faithful financial-worker-vs-account-deactivation matrix, and they do not prove absence of a Production deadlock.

A read-only inventory of the repository's GitHub Actions artifact listing covered all 615 artifact records (pagination at 100 records/page). No artifact name indicated a schema-only export, PostgreSQL schema bootstrap, recovery schema, or database dump. This is only an artifact-name inventory: it does not inspect artifact contents or prove that no usable schema source exists under another name or location. The historical encrypted database-backup artifact referenced above is expired; its decryption key remains separately managed and was neither requested nor accessed.

The base-schema provenance gate therefore remains open. Do not construct a parity claim from existing test fixtures, historical fingerprints, artifact names, or the data-bearing Recovery-Test project. Continue only after a separately authorized, secret-safe source of authoritative schema-only DDL and trigger/function definitions is available. PR #77 remains Draft and unmerged; no Production, Recovery-Test, migration, live Cron/Worker, permission, or deployment action was performed.


## Conditional worker source-to-fixture comparison — 2026-12-05

A direct read-only comparison was made between the checked-in migration definition of `public.process_conditional_orders()` (migration blob `3360c21a69b7fae83a7f2494428367d1b7658e81`) and `supabase/tests/exact_decimal_conditional_exit_worker.sql` (fixture blob `60e479b0d01530166c8e642d3ea1f29c58ee0241`).

Both contain the conditional-plus-parent `FOR UPDATE OF c,o SKIP LOCKED` selection, reservation row locking, and a call to `execute_demo_trade()`. However, the fixture explicitly labels its function as pinned from a read-only Production definition dated 2026-11-15, while the checked-in migration is a later source artifact. The fixture is therefore not automatically interchangeable with the migration body for a current source-parity claim. The migration's deactivation function is a separate body and has not been exercised by the existing worker-vs-cancel race script.

The existing race shell script invokes `process_conditional_orders()` against the fixture and `cancel_conditional_exit_order()` implemented locally in its setup; it does not invoke `deactivate_my_account()`. Consequently, neither the successful conditional worker/cancel race nor the newly successful Lock Scope workflow covers worker-vs-deactivation.

No new race test was added: the current base fixture also omits migration-required profile metadata such as `deactivated_at`, and the repository does not contain authoritative base-schema provenance for a complete faithful bootstrap. Adding a local deactivation stub or silently substituting the 2026-11-15 pinned worker would produce a misleading green result. The next safe action remains to obtain and reconcile source-authoritative schema DDL, trigger definitions, and the exact migration/worker bodies before constructing synthetic-only two-session tests.


## Concrete lock-inversion graph from checked-in migration bodies — 2026-12-05

A focused source-level lock-order trace of migration `20261113162051_add_demo_take_profit_stop_loss_engine.sql` establishes a concrete potential cycle for conditional orders (and the same ordering pattern exists in the limit worker/deactivation path):

- Conditional worker: its cursor uses `FOR UPDATE OF c,o SKIP LOCKED`, retaining locks on the conditional row and parent order; it then selects the matching `order_reservations` row `FOR UPDATE`.
- Account deactivation: it updates the matching reservation rows first; afterward it updates the parent `orders` rows, and then the `conditional_orders` rows.
- If the worker owns the parent order and waits for the reservation while deactivation owns the reservation and waits for the parent order, the wait-for graph is cyclic: worker `orders → reservation`; deactivation `reservation → orders`. PostgreSQL may detect and abort one transaction as a deadlock victim. This is a source-derived risk, not an observed Production incident.
- The worker's initial profile join is a read, not a row lock; it does not by itself serialize the worker against deactivation's profile update. The account-active check inside `execute_demo_trade()` also cannot be assumed to provide that serialization without a matching lock protocol.

This makes the outstanding worker-vs-deactivation test a high-priority correctness gate, not merely a fixture-maintenance task. Do not patch live SQL or change the scheduled worker. Before proposing a fix, obtain authoritative base schema/trigger provenance and test alternative consistent lock orders in disposable PostgreSQL. Candidate approaches must be checked for all paths (limit and conditional, cancellation, placement, worker, and deactivation), not just this single pair. No Production change was made.


## Synthetic two-session deadlock detector added to CI — 2026-12-05

Added `supabase/tests/financial_lock_inversion_probe_setup.sql` and `supabase/tests/financial_lock_inversion_probe.sh`, and wired them into the PostgreSQL 17 Exact Decimal workflow. The probe creates two disposable synthetic rows and starts two independent PostgreSQL sessions:
- worker-shaped session: lock parent order, then request reservation;
- deactivation-shaped session: lock reservation, then request parent order.

The harness requires PostgreSQL to report `deadlock detected` and one session to be aborted. It is intentionally labelled a **synthetic lock-order primitive test**, not a replay of `process_conditional_orders()` or `deactivate_my_account()`, and does not close the source-faithful RPC/schema parity gate. It establishes that PostgreSQL detects the exact two-row inversion pattern inferred from the migration source; it does not establish occurrence frequency or impact in Production.

The workflow YAML and file contents were re-read after commit. CI run discovery for the latest head returned no associated run yet; result is pending/unverified. All changes remain on the existing Draft PR branch. No merge, Production, Recovery-Test, migration, live Cron/Worker, permissions, or deployment action was performed.


## Limit-worker/deactivation source trace — 2026-12-05

A second direct read of the checked-in source bodies confirms that the same inversion is present in the Limit path, independently of the conditional path:

- `process_limit_orders()` selects each pending Limit parent from `public.orders` with `FOR UPDATE SKIP LOCKED`; it then selects the matching `order_reservations` row `FOR UPDATE`; only after that does it lock the owner's `wallets` row `FOR UPDATE`. For sell settlement it subsequently updates `asset_balances`.
- `deactivate_my_account()` in migration `20261113162051_add_demo_take_profit_stop_loss_engine.sql` updates matching Limit `order_reservations` first, then updates open Limit `orders`.
- Therefore the concrete shared-row cycle is Limit worker `orders → order_reservations` versus deactivation `order_reservations → orders`. The wallet lock acquired later by the worker is not needed for this cycle.
- The conditional worker has the analogous parent-order/reservation ordering, while deactivation updates conditional reservations before parent orders and conditional rows.
- The exact source files inspected are `supabase/migrations/20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql` (Limit worker) and `supabase/migrations/20261113162051_add_demo_take_profit_stop_loss_engine.sql` (deactivation and conditional worker). This is a source-derived deadlock possibility, not evidence of an observed Production incident.

The newly wired synthetic two-session probe validates PostgreSQL's deadlock detection for the two-row inversion primitive. It does not execute either financial RPC and must not be described as a full Limit/conditional worker-versus-deactivation regression. The source-faithful test remains blocked on authoritative base-schema, trigger, and dependency provenance. No live SQL, migration, worker, Cron, Production data, or permission was changed.


## Final CI verification and remediation design gate — 2026-12-05

The latest head `88895e9194ef9dfef6caf2c6eb5582aa12296d8b` completed both associated GitHub Actions checks successfully:

- Exact Decimal run 3817, [run 47485025279](https://github.com/shahram-adim/DigiArz/actions/runs/47485025279): success. All 35 steps completed, including disposable PostgreSQL 17 exact-decimal widening/rollback checks, isolated entrypoint and lifecycle integrations, two-session Limit/TP-SL/Stop-Limit races, canonical-pair intake idempotency, owner-scoped idempotency, atomic Toman-history concurrency, and the synthetic two-session lock-inversion detector.
- Lock Scope run 149, [run 47485025430](https://github.com/shahram-adim/DigiArz/actions/runs/47485025430): success. The parent-only and parent-plus-child row-lock rehearsal passed.

These results validate the tests that actually ran. In particular, the lock-inversion detector is a synthetic two-row PostgreSQL primitive test; it is not a replay of the financial RPCs and does not establish a Production deadlock occurrence or resolve the worker/deactivation lock-order risk.

### Remediation candidate to validate before any SQL change

The checked-in source shows that account deactivation already updates the account's `profiles` row first, thereby taking a transaction-held row lock on that profile before touching reservations and orders. A plausible common serialization point is therefore the account profile row: each worker would have to identify candidate `user_id` values without taking financial row locks, lock/revalidate the corresponding active profile row first, and only then lock and process that account's order/conditional/reservation rows. Deactivation would continue to take the same profile lock first. This could serialize deactivation against workers without requiring deactivation to invert the worker's financial-row order.

This is a design candidate, not an approved or proven patch. It must be checked against every writer and lifecycle path (Market/Limit placement and execution, conditional and Stop-Limit workers, cancellation, reservation release, and deactivation), account-state revalidation, `SKIP LOCKED` behavior, fairness/throughput, and transaction scope. Any worker that takes an order, conditional, or reservation lock before acquiring the profile mutex would reintroduce a possible inversion. The existing source and fixture provenance gaps prevent a trustworthy end-to-end proof at this point.

Next gate: obtain authorized, secret-safe, schema-only DDL plus trigger and dependent-function definitions; compare them with the checked-in migrations; then implement and test the common account-lock protocol only in disposable PostgreSQL. Do not patch migrations, live workers, Cron, Production permissions, or Production data before that proof and explicit owner approval. PR #77 remains Draft and unmerged.


## PR-head CI completion — 2026-12-05

The two GitHub Actions workflows associated with PR #77 head `690bbe1c7a8b3ac9b6187ed8c6d42b148d466964` have now both completed successfully:

- [Exact Decimal run 47489449462](https://github.com/shahram-adim/DigiArz/actions/runs/47489449462): success, 37/37 steps, zero failed steps. This includes the disposable PostgreSQL tests and the configured two-session lifecycle/race checks.
- [Day 12 Stop-Limit lock scope run 47489449525](https://github.com/shahram-adim/DigiArz/actions/runs/47489449525): success, 8/8 steps, zero failed steps.

These results apply to the exact PR head above. They do not close the separate source-faithful worker-versus-account-deactivation gate: the synthetic lock-inversion test is not a replay of the actual financial RPCs, and authoritative base-schema plus account-guard trigger/function definitions remain unavailable in the repository. No Production or Recovery-Test data, migration, live Cron/Worker, permission, or deployment action was performed. PR #77 remains Draft and unmerged.


## PR-head CI completion — 2026-12-05 (head b7fbd1f)

Both workflows associated with PR #77 head `b7fbd1fcd747af70dc3999d9f68c0b38de8b635a` have now completed successfully:

- [Exact Decimal run 47489668421](https://github.com/shahram-adim/DigiArz/actions/runs/47489668421): success, 37/37 steps completed, zero failed steps. This includes the PostgreSQL arithmetic/Toman regressions, atomic schema-widening rehearsals, isolated Market/Limit/Stop-Limit/TP-SL lifecycle integrations, two-session worker/cancel races, owner-scoped idempotency races, and the synthetic two-session financial worker/deactivation lock-inversion detector.
- [Lock Scope run 47489668194](https://github.com/shahram-adim/DigiArz/actions/runs/47489668194): success, 8/8 steps completed, zero failed steps. Parent-only and parent-plus-child row-lock behavior rehearsal passed.

The lock-inversion detector remains a synthetic PostgreSQL two-row primitive test; it is not a source-faithful replay of the financial RPCs or account-deactivation trigger/function stack. Authoritative base-schema DDL and account-guard trigger/function definitions remain unavailable in the checked-in repository, so the worker-versus-deactivation correctness gate remains open. Do not interpret these CI successes as Production safety certification.

PR #77 was rechecked as open, Draft, and unmerged. No Production or Recovery-Test data, migration, live Cron/Worker, order-engine, permission, or deployment action was performed.


## PR-head CI completion — 2026-12-05 (head 30818ae)

Both workflows associated with PR #77 head `30818ae2968060e414a1200b73929fff2f9cb7a8` have now completed successfully:

- [Exact Decimal run 47489882853](https://github.com/shahram-adim/DigiArz/actions/runs/47489882853): success, 37/37 steps completed, zero failed steps. This includes the configured disposable PostgreSQL arithmetic, schema-widening, lifecycle, two-session cancellation/worker races, Toman-history concurrency, provider-native identity rehearsal, and synthetic lock-inversion checks.
- [Day 12 Stop-Limit lock scope run 47489882868](https://github.com/shahram-adim/DigiArz/actions/runs/47489882868): success, 8/8 steps completed, zero failed steps.

A fresh default-branch code search for `guard_active_account_writes`, `CREATE TABLE public.profiles`, and `deactivate_my_account` found only the existing audit/handoff documents, incremental engine migrations, and test fixtures. The only checked-in definition of `private.guard_active_account_writes()` remains the no-op test fixture; no authoritative base-schema DDL or Production account-guard function body was located. Historical Recovery-Test fingerprints are not a substitute and were not used as source.

These CI results do not close the source-faithful worker-versus-deactivation gate and are not Production safety certification. PR #77 remains open, Draft, and unmerged. No Production or Recovery-Test data, migration, live Cron/Worker, order-engine, permission, or deployment action was performed.


## Live Production catalog verification — 2026-12-05

A read-only catalog-only inspection of the configured Supabase Production project succeeded. No business-table rows, wallet balances, orders, trades, transactions, backup contents, or user records were queried. The inspection returned table definitions/constraints/indexes/RLS metadata and the exact relevant function/trigger definitions.

### Production definitions verified

- `private.guard_active_account_writes()` is **not** the no-op fixture. Its live body selects `public.profiles.is_active` for `NEW.user_id` **FOR SHARE**, then rejects writes unless the account is active.
- Three live BEFORE INSERT triggers invoke that function:
  - `guard_active_account_orders` on `public.orders`;
  - `guard_active_account_trades` on `public.trades`;
  - `guard_active_account_transactions` on `public.transactions`.
- Live `public.deactivate_my_account()` first updates the caller's `profiles` row to inactive, then releases Limit reservations, then cancels Limit orders; it next releases conditional reservations, cancels conditional orders, and updates Stop-Limit parent/conditional state.
- Live `public.process_limit_orders()` locks a candidate `orders` row with `FOR UPDATE SKIP LOCKED`, then its `order_reservations` row `FOR UPDATE`, then the wallet; after settlement it inserts a `trades` row and a `transactions` row, invoking the account guard trigger.
- Live `public.process_conditional_orders()` locks conditional + parent order rows, then the reservation, and on execution inserts a trade via `execute_demo_trade()`; the trade insert invokes the same account guard.
- Live `public.process_stop_limit_orders()` locks conditional + parent rows before reservation and calls `place_limit_order()` when triggering a child.

### Stronger, live-source deadlock cycle

The exact Production guard body supplies the missing edge in the wait-for graph:

1. A Limit worker can hold its parent order and reservation locks, then attempt to insert a trade/transaction. The BEFORE INSERT guard requests a **share lock on the user's profile row**.
2. Account deactivation first updates that same profile row, retaining its row lock, and then attempts to update the reservation/order rows.
3. If deactivation owns the profile row and waits on a reservation/order held by the worker, while the worker owns that reservation/order and waits for the profile row through the trigger, the wait-for graph is cyclic. PostgreSQL can detect a deadlock and abort one transaction.
4. The conditional path has the same potential shape: worker holds conditional/parent and reservation, then its trade insert guard waits for profile; deactivation holds profile and updates reservation/parent/conditional rows.

This is now a **Production-source-confirmed potential deadlock**, not merely an inference from repository fixtures. It is still **not evidence that a deadlock has actually occurred** in Production: no live worker was invoked, no lock wait/deadlock logs were queried, and no business rows were read.

### Production catalog schema snapshot scope and limitations

The read-only catalog inspection confirmed current columns, constraints, indexes, RLS flags/policies, and trigger definitions for the relevant financial tables. It is sufficient to replace the previous claim that the live account-guard body was unavailable. It is **not yet a complete portable bootstrap**: role grants/ownership, all dependent functions and extension/auth dependencies, and the complete schema dependency graph still need a separate schema-only capture before a disposable PostgreSQL replay can be called source-faithful.

### Separate Supabase security advisory

The same read-only table inventory returned a **CRITICAL RLS-disabled advisory** for:
- `private.digiarz_pg_net_queue_backup_20261121`
- `private.digiarz_pg_net_response_backup_20261121`

Both were reported with RLS disabled. The tool's advisory states that these tables may be exposed to `anon`/`authenticated` roles. Because they are in the `private` schema, actual Data API exposure depends on schema exposure and grants; this inventory alone does not prove public reachability. This must be reviewed by the owner/security reviewer. **No automatic remediation was applied**: enabling RLS without an access-policy decision could break legitimate internal access. No rows or backup contents were read.

### Updated next gate

- Preserve the confirmed lock cycle as a high-priority correctness/security issue.
- Build a disposable PostgreSQL 17 replay from the newly captured live schema metadata plus complete role/function/trigger dependencies; seed only synthetic identities and balances.
- Reproduce both Limit-worker/deactivation and conditional-worker/deactivation races using the exact live function/trigger bodies, then test a common profile-first serialization protocol across every writer/lifecycle path.
- Do not modify Production, live RPCs, triggers, RLS, grants, Cron, workers, or order-engine until a source-faithful test passes and the owner explicitly authorizes a separate change.


## Focused Production worker dependency capture — 2026-12-05 (catalog-only)

A second read-only catalog query captured current definitions of `process_limit_orders()`, `process_conditional_orders()`, `execute_demo_trade(text,text,numeric,numeric)`, and `place_limit_order(text,text,numeric,numeric)`, plus the exact fee-table shape and routine ACL.

### Confirmed transitive dependencies

- `get_demo_trading_fee_rate(text,text)` is SECURITY DEFINER, STABLE, owned by `postgres`, with an empty search_path. Its execute ACL includes `postgres`, `service_role`, and `authenticated`. It reads `public.demo_trading_fees`.
- `public.demo_trading_fees`: owner `postgres`; RLS enabled (FORCE RLS false); columns `quote_asset text NOT NULL`, `maker_fee_rate numeric(10,8) NOT NULL`, `taker_fee_rate numeric(10,8) NOT NULL`, `is_enabled boolean NOT NULL DEFAULT true`, `updated_at timestamptz NOT NULL DEFAULT now()`; primary key on quote_asset; fee-rate range checks 0..0.05 and uppercase-symbol format check. Table grants observed: postgres full owner privileges; service_role CRUD plus reference/trigger-related table privileges; no authenticated table grant was returned.
- `execute_demo_trade()` reads enabled `demo_trading_pairs`, fresh `market_prices`, fee configuration, wallet, `order_reservations`, and `asset_balances`; it writes wallets, asset balances, orders, trades, and transactions. It calls `current_account_is_active()` and `get_demo_trading_fee_rate()`.
- `place_limit_order()` reads enabled pairs and fee config; locks wallet and, for sells, asset balance; reads reservations; writes orders and order_reservations.
- `process_conditional_orders()` reads profiles, conditional/order rows, market prices and reservations; it invokes `execute_demo_trade()`, then updates reservation, parent order and conditional order lifecycle state.
- `process_limit_orders()` locks order → reservation → wallet, reads pair/market/fee data, updates wallet or asset balance, order and reservation, and inserts trade and transaction rows. The guard triggers on the ledger inserts add the profile `FOR SHARE` lock edge described in the source replay report.

### Replay boundary

This narrows the dependency inventory but does not yet constitute a complete transitive schema bootstrap. In particular, the full definitions/ACLs and all trigger/policy dependencies of `current_account_is_active()`, `demo_trading_pairs`, `market_prices`, `wallets`, `asset_balances`, `order_reservations`, `orders`, `conditional_orders`, `trades`, and `transactions` still need reconciliation with authoritative schema DDL. Catalog dependency rows do not reliably expose every PL/pgSQL body reference. Do not claim a complete source-faithful replay until those objects and referenced auth/extension dependencies are captured and reconciled.

No user or financial rows were queried; only function definitions and schema/catalog metadata were read. No Production changes, permission changes, live worker/Cron actions, merge, or deployment were performed.

### CI status at this capture

- Exact Decimal run [47498107470](https://github.com/shahram-adim/DigiArz/actions/runs/47498107470): in progress at step 11; prior completed steps 1–10 succeeded. The two account-guard replay steps (34–35) had not yet run at capture time.
- Stop-Limit lock-scope run [47498107471](https://github.com/shahram-adim/DigiArz/actions/runs/47498107471): completed SUCCESS, all 8 substantive steps succeeded.


## Follow-up: active-account, fee and RLS policy dependencies — 2026-12-05

Catalog-only read confirmed:

- `public.current_account_is_active()` is SQL STABLE SECURITY DEFINER, empty search_path, owned by postgres; it reads `public.profiles.is_active` for `auth.uid()`. Execute ACL: postgres, authenticated, service_role.
- `public.get_demo_trading_fee_rate(text,text)` is PL/pgSQL STABLE SECURITY DEFINER, empty search_path, owned by postgres; it accepts maker/taker only and reads enabled `demo_trading_fees`. Execute ACL: postgres, authenticated, service_role.
- Captured existing RLS policies for the target financial relations. Orders, trades, transactions, wallets and asset_balances own-row reads call `current_account_is_active()`; profile own-row reads use auth.uid(); reservations and conditional-order own-row reads use auth.uid(); market prices and enabled pair metadata have public/anon/authenticated read policies.
- Role flags observed: authenticated and anon do not BYPASSRLS; service_role does BYPASSRLS; postgres is not marked superuser in this catalog but does BYPASSRLS and can create roles/databases. This is an inventory only; no role or policy mutation.
- These policy expressions are important for an exact replay but are not themselves evidence of an exposure or defect. No user/financial records were read.

Remaining replay work: capture authoritative DDL and complete trigger/function/policy inventory for every transitive relation, plus extension/auth dependencies and exact schema ownership/grants; then assemble and test only in disposable PostgreSQL. No Production writes, permissions, RLS, Auth, Cron, Worker, order-engine, merge or deployment changes were made.


## Follow-up: financial table DDL, constraints, RLS and trigger inventory — 2026-12-05

A read-only catalog extraction captured column types/defaults, nullability, constraints/FKs, table owners, RLS flags, table grants and user-defined triggers for profiles, orders, order_reservations, conditional_orders, wallets, asset_balances, trades, transactions, market_prices, demo_trading_pairs and demo_trading_fees.

Key lock/replay details:
- `orders`, `trades` and `transactions` have enabled BEFORE INSERT triggers invoking `private.guard_active_account_writes()`; the other listed tables had no user-defined trigger returned by this inventory.
- All eleven listed tables have RLS enabled and FORCE RLS disabled; owners are postgres. Authenticated table grants observed are SELECT-only on the user-facing financial tables; service_role has table DML/maintenance privileges; anon/authenticated SELECT is present on public market/pair metadata. This is catalog evidence only, not a security conclusion.
- The reservation table has a composite FK to `orders(id,user_id)`, accounting checks enforcing consumed+released not above reserved, and status checks; the order table has amount accounting checks and a unique (id,user_id) key. These are important exact replay invariants.
- `wallets.balance_irr` currently has catalog default `1000000000` (1,000,000,000 IRR = 100,000,000 toman), while the approved product requirement recorded for DigiArz is a 50,000,000 toman initial IRR balance. This is a schema-default discrepancy worth reconciling in a future approved change; no data was read and no schema/default was changed.
- The catalog output includes the full column/constraint/trigger/grant inventory for the listed relations; dependencies such as the referenced `crypto_assets`, auth schema, extension functions and remaining private-schema routines still need to be captured before a complete schema-only replay is claimed.

No Production writes, migrations, grants, RLS/policy changes, Auth, Cron, Worker or order-engine actions were performed.


## Follow-up: private guard, crypto asset FK, schemas and extensions — 2026-12-05

Catalog-only capture added:
- Exact `private.guard_active_account_writes()` definition: SECURITY DEFINER, empty search_path, postgres owner, execute ACL postgres only; it reads `profiles.is_active` for NEW.user_id using `FOR SHARE`, rejects inactive/missing profiles, then returns NEW.
- `demo_trading_pairs.base_coingecko_id` references `public.crypto_assets(coingecko_id)`. The referenced table's captured columns, PK, owner and RLS flag are now recorded; no user/financial rows queried.
- Schema owner/ACL snapshots captured for public, private, auth and extensions; extension/version inventory captured for pg_cron, pg_net, pg_stat_statements, pgcrypto, plpgsql, supabase_vault and uuid-ossp.
- These catalog snapshots improve a source-faithful disposable replay but do not constitute a complete database backup or schema dump. Auth internals, extension-owned objects, remaining referenced tables/functions and full role memberships/default privileges still need controlled inventory before claiming replay completeness.

No Production mutation, migration, grant, policy, Auth, Cron, Worker or order-engine operation was performed.


## Follow-up: FK closure and callable routine inventory — 2026-12-05

Read-only catalog inspection expanded the dependency closure:
- Financial user-owned rows reference `auth.users(id)`; `profiles` also references auth.users. The replay must model this identity dependency without copying production identities or auth records.
- `conditional_orders` references `orders` for parent and execution order; `order_reservations` references the composite `orders(id,user_id)`; trades reference orders; asset and pair metadata reference `crypto_assets`.
- Additional callable SECURITY DEFINER routines found in the dependency scan include admin market listing controls, conditional/limit/Stop-Limit placement and cancellation, exchange sync workers, price/asset refresh and recovery functions. Their names, signatures, owners and execute ACLs have been inventoried. No function was invoked; in particular no sync worker, refresh routine, trading entrypoint, cron or order engine was run.
- No matching views/materialized views were returned by this targeted scan.
- The FK closure is now clearer, but a complete replay still requires exact DDL/policies/grants for referenced `auth.users` (or a safe disposable stub), `admin_market_listings`, `exchange_asset_observations`, plus full definitions and dependency closure of all listed SECURITY DEFINER routines and extension-owned objects. Catalog-only capture is not a full schema dump.

No production data rows were selected, and no Production state or permissions were changed.
