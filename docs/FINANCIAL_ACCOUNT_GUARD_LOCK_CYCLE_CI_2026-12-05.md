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


## Read-only Recovery-Test catalog extraction — 2026-12-05

A bounded catalog-only extraction was performed against the isolated Recovery-Test project `zrriqwyolcjhbappocuw`. No application rows, balances, orders, trades, transactions, reservations, user records or other table data were selected. No DDL or writes were issued. This is recovery-snapshot evidence only, **not current Production evidence**, and the restored project is not being used as a financial test environment.

### Recovered financial dependency metadata

The ten core public relations inspected were:

- `profiles`, `wallets`, `asset_balances`
- `orders`, `order_reservations`
- `trades`, `transactions`
- `conditional_orders`
- `demo_trading_pairs`, `market_prices`

The catalog returned column names/types/defaults/nullability, constraints, indexes, non-system triggers, policies and RLS flags for these relations. All ten had RLS enabled and FORCE RLS disabled in this snapshot. The three account guard triggers are present on INSERT to `orders`, `trades` and `transactions`, each calling `private.guard_active_account_writes()`.

Important recovered constraints include:
- `orders`: amount positive; filled and remaining ranges; `filled_amount + remaining_amount = amount`; valid side/type/status; Limit requires price; unique `(id,user_id)`.
- `order_reservations`: positive reserved amount; nonnegative released/consumed; `consumed_amount + released_amount <= reserved_amount`; composite FK `(order_id,user_id) -> orders(id,user_id)`; one reservation per order.
- `conditional_orders`: unique parent order; parent FK cascade; execution-order FK set-null; allowed kinds/statuses/sides; positive amount/trigger; Stop-Limit-only positive `limit_price` invariant.
- `asset_balances`: unique `(user_id,asset)`, uppercase asset and nonnegative balance.
- `wallets`: unique user and nonnegative USDT/IRR balances.

### Function-source fingerprints recovered

The snapshot's function bodies and MD5 fingerprints match the previously recorded Recovery-Test snapshot values for:
- `private.guard_active_account_writes()`: `29b8e23c1de8eb4762a8cf1a9c9343ce`
- `public.current_account_is_active()`: `d932cd1d0da21bb96bdc0a381f7dcbc3`
- `public.get_demo_trading_fee_rate(text,text)`: `546d80d7105228ed97da26c5ed0c7b7f`
- `public.deactivate_my_account()`: `2081e024a2b815aa2c6ebf6470fa2bce`
- `public.process_limit_orders()`: `00ab429596fb99392666632967cde9c0`

The first four agree with the earlier Recovery-Test catalog inventory; the Limit worker fingerprint agrees with the captured worker fingerprint already documented in the Stop-Limit QA evidence. These matches establish internal consistency of the snapshot/captured artifacts, **not freshness or parity with today's Production**.

### Blocking discrepancies and ACL caveat

- The Recovery-Test snapshot reports `orders.amount/price` and `trades.amount/price` as `numeric(24,8)`, `asset_balances.balance` as `numeric(28,8)`, and `wallets.balance_usdt` as `numeric(24,8)`. The exact-decimal test candidate widens selected financial values (for example order/trade values to `numeric(34,18)`, reservation and market values to wider precision). The snapshot therefore represents an earlier schema state and must **not** be blindly installed as the PR's final target schema.
- `conditional_orders` and Stop-Limit metadata are present in the snapshot, but the authoritative base DDL for every core relation is still not recovered from a complete ordered migration chain in this branch.
- Recovery restore used `pg_restore --no-owner --no-acl`; function `proacl` values are NULL here. They cannot establish Production EXECUTE grants, ownership or role boundaries. Restore ACLs from authoritative migration/catalog evidence only.
- The snapshot's schema inventory is useful for dependency discovery, but it is not a substitute for a fresh schema-only dump or a current Production catalog comparison. The encrypted backup artifact remains inaccessible without the pre-existing secure decryption environment/key; no secret was requested or exposed.

### Revised next gate

1. Obtain an authorized, unencrypted schema-only export from the existing secure backup/operations environment, or a current Production catalog-only manifest through an approved read-only path. Do not expose secrets in chat, repository files or CI logs.
2. Reconcile the schema snapshot with the exact migration order and exact-decimal candidate state, explicitly documenting each changed typmod, constraint, index, trigger, function and role grant.
3. Build a fresh PostgreSQL 17 disposable database from the reconciled schema-only manifest; seed synthetic rows only.
4. Install the captured `process_limit_orders()` and deactivation/guard bodies without business-logic edits, verify body digests and role/security properties, then run both lock winners and all required invariants.

No Recovery-Test rows were read or modified. No Production SQL, Migration, Auth/RLS/ACL change, Cron/Worker invocation, order-engine modification, merge, deployment or paid resource was used.


### Exact-decimal schema dependency reconciliation — 2026-12-05

Repository inspection of the current PR branch and matching migrations/tests establishes the following dependency map. This is a source review, not a claim that the ordered migration chain has been replayed.

| Object / property | Recovered catalog snapshot | Existing source / candidate evidence | Reconciliation status |
|---|---|---|---|
| `orders` amount, price, filled, remaining | `numeric(24,8)` for amount/price; catalog snapshot includes the current columns/constraints | Exact-decimal candidate widens all four to `numeric(34,18)`; worker fixture defines only a reduced set of columns and omits the production constraints | Target typmod is explicit; full table DDL and dependencies still unproven |
| `trades` amount, price | `numeric(24,8)` | Candidate widens to `numeric(34,18)`; worker fixture omits production FK/check/index/RLS details | Target typmod explicit; full relation parity unproven |
| `asset_balances.balance` | `numeric(28,8)` | Candidate widens to `numeric(38,18)`; worker fixture keeps only key and balance fields | Target typmod explicit; full relation parity unproven |
| `order_reservations` amounts | Snapshot uses the pre-rollout definitions | Candidate widens reserved/released/consumed to `numeric(38,18)`; type-widening fixture contains accounting check, composite order/user FK and unique order index, while worker fixture is reduced | Constraints are evidenced in one fixture, not established as complete source schema |
| `conditional_orders` prices/amount | Snapshot contains Stop-Limit relation and metadata | Candidate widens amount/trigger/limit/executed prices to `numeric(34,18)`; source migrations add conditional exits and later Stop-Limit columns/checks | Requires ordered application of both feature migrations before candidate; no complete base schema replay yet |
| `market_prices.price` | Recovery-Test catalog snapshot was older than the precision expansion | Migration `20261115125926_expand_market_price_precision_for_micro_assets.sql` changes price to `numeric(38,18)`; exact-decimal candidate assumes this already exists and does not widen it | Explicit prerequisite migration identified; verify its view/dependent-object effects in disposable replay |
| `wallets.balance_usdt`, `transactions.amount` | `numeric(24,8)` | Candidate postflight preserves both at `numeric(24,8)`; worker fixture uses the same settlement precision | Intentional 8-place quote/ledger boundary |
| Account guard, worker and deactivation functions | Recovery-Test fingerprints match the previously captured snapshot only | Source migration `20261113161641...` contains `process_limit_orders()`; later conditional and Stop-Limit migrations replace deactivation/worker functions; candidate contains updated worker bodies and explicit grants | Must capture exact final ordered function bodies and compare digests in a disposable schema; no Production parity claim |

#### Findings that change the test plan

1. The exact-decimal candidate is not standalone. It depends on the earlier market-price precision migration and on conditional/Stop-Limit schema evolution. Rehearsal order must include the relevant preceding migrations before applying the candidate.
2. `exact_decimal_type_widening_setup.sql` is a hand-authored test snapshot. It inserts synthetic rows and models selected constraints, indexes, RLS policies and grants; it is not an authoritative dump of all ten relations.
3. `exact_decimal_limit_worker_setup.sql` and `exact_decimal_stop_limit_setup.sql` are narrower worker fixtures. Their reduced table definitions do not reproduce every production constraint, trigger, policy, index, ownership or ACL.
4. GitHub code search on this branch found no complete base `CREATE TABLE public.orders`, `wallets` or `order_reservations` migration in the indexed results. Feature migrations alter existing relations, but do not supply their full original definitions.
5. The source feature migrations contain `cron.schedule` / `cron.unschedule` statements. They must not be executed as part of any test setup that might touch a shared Supabase project. Disposable PostgreSQL replay must neutralize/exclude scheduler statements while preserving the function/table DDL under review.

#### Current gate

The repository now provides enough evidence to define the intended typmod transition and the required migration ordering, but not enough to claim a source-faithful, production-equivalent database. The next safe engineering step is a disposable PostgreSQL 17 harness built from an authoritative schema-only manifest (or a fully recovered migration baseline), followed by ordered DDL replay with scheduler statements excluded, exact worker/deactivation body capture, and parity assertions for constraints, indexes, triggers, RLS policies, ownership and grants. Until then, exact-decimal rollout and lock-cycle safety remain **not approved for Production**.

No migration, scheduler statement, worker, Production SQL, Recovery-Test row access, merge, deployment or paid resource was executed in this reconciliation.


### Captured worker source availability and CI coverage check — 2026-12-05

A further branch inspection located `supabase/tests/stop_limit_production_process_limit_orders_snapshot.sql` (333 lines). It is explicitly marked TEST FIXTURE ONLY and records the captured Production function definition and fingerprint `00ab429596fb99392666632967cde9c0`, with metadata owner=`postgres`, SECURITY DEFINER, empty search_path, EXECUTE denied to anon/authenticated and granted to service_role. This resolves the earlier uncertainty about whether the worker body itself is available as a captured source artifact.

However, the current `.github/workflows/exact-decimal-tests.yml` Limit-worker integration step installs `exact_decimal_limit_worker_setup.sql` followed by the **draft exact-decimal worker candidate** `supabase/drafts/2026-11-15_exact_decimal_process_limit_orders.sql`, then runs `exact_decimal_limit_worker_integration.sql`. It does not install the captured Production snapshot. The captured snapshot is therefore source evidence, not yet proof that the existing integration suite executes that exact Production body.

The captured Production worker also performs `v_gross := v_qty * v_market_price` and `v_fee := v_gross * v_fee_rate` directly before settlement accounting. It does not visibly quantize those values to the 8-decimal wallet/transaction precision at those assignments. This is a separate accounting correctness gate; do not silently alter the captured snapshot or mark exact-decimal accounting approved.

#### Updated next test gate

1. In a new disposable PostgreSQL 17 database, install the existing synthetic worker fixture, then install the captured Production worker snapshot (not the draft candidate) and execute controlled synthetic buy/sell cases. This is a bounded source-execution test, not a claim of full production-schema parity.
2. Assert wallet, asset balance, reservation, trade and transaction arithmetic, including values whose gross/fee are not exactly representable at 8 decimals. Record whether database typmod rounding creates a mismatch between consumed reservation, wallet delta and ledger amount.
3. Separately compare the candidate worker and captured Production worker; keep their evidence labeled independently.
4. Retain the full-schema/ACL/trigger/RLS parity gate described above. Do not run any scheduler statements or touch shared Supabase projects.

No workflow was dispatched by this documentation-only pass. No Production or Recovery-Test SQL was executed.


### Captured Production Limit worker disposable execution — CI rerun 2026-12-05

The PR-head workflow was updated to create a dedicated disposable PostgreSQL database, install the reduced synthetic worker fixture, then install the captured function from `supabase/tests/stop_limit_production_process_limit_orders_snapshot.sql` and execute `supabase/tests/stop_limit_production_limit_worker_accounting.sql`. The captured function is therefore actually invoked by this step; the separate exact-decimal candidate integration remains a distinct test.

- Exact Decimal workflow run [47518447761](https://github.com/shahram-adim/DigiArz/actions/runs/47518447761): SUCCESS; all 37 numbered substantive steps completed successfully. This includes the captured Production Limit worker disposable execution, quote freshness after wallet-lock wait, shared-wallet Market/Limit races, owner-scoped idempotency races, provider-native asset identity rehearsal, atomic Toman history concurrency, and both synthetic account-guard lock-cycle checks.
- Stop-Limit lock-scope workflow run [47518447744](https://github.com/shahram-adim/DigiArz/actions/runs/47518447744): SUCCESS; all 6 numbered substantive steps completed successfully.

The accounting fixture verifies the exact 8-place buy/sell scenario encoded in the test: buy wallet 989.99 and BTC 1; sell wallet 9.99 and BTC 1; reservation consumption 10.01 and 1; eight trade rows and matching transaction sums 10.01 and 9.99. This is evidence for those controlled values only. It does not test non-terminating gross/fee values or prove full Production schema/ACL/RLS parity.

The workflow's disposable database creation and captured-worker execution both passed. The broader authoritative-schema reconciliation and precision-boundary accounting gates described above remain open. PR #77 remains Draft and unmerged; no Production operation was performed.


### Precision-boundary accounting discrepancy identified — 2026-12-05

A deterministic arithmetic review of the captured worker body identifies a concrete untested boundary mismatch. The function keeps `v_gross`, `v_fee`, `v_total` and reservation `consumed_amount` at unconstrained PostgreSQL `numeric` precision, but writes the wallet and transaction amounts into `numeric(24,8)` columns. For a controlled buy fill with quantity `0.25`, market price `10.123456789` and fee rate `0.001`:

- Gross: `2.53086419725` USDT.
- Fee: `0.00253086419725` USDT.
- Worker total / reservation consumption: `2.53339506144725` USDT.
- Wallet debit and transaction row after 8-place typmod rounding: `2.53339506` USDT.
- Per-fill discrepancy: `0.00000000144725` USDT; four identical fills accumulate `0.00000000578900` USDT between reservation consumption and the 8-place wallet/ledger amounts.

This is an arithmetic consequence of the captured assignments and the fixture's 8-place settlement columns; it is **not** a new live database observation and has not yet been executed as a SQL regression. The passing 8-place CI scenario does not cover it. Therefore the captured-worker accounting check is green only for its exact 8-place scenario; accounting parity at higher precision remains **blocked**. Before any rollout, add a disposable PostgreSQL regression using this boundary and define one explicit settlement quantization policy so wallet delta, reservation consumption and transaction ledger amount reconcile exactly. Do not edit the captured Production snapshot to make the test pass; any corrected candidate must be tested and reported separately.

No Production operation, migration, shared Supabase action, merge or deployment was performed.


### Captured Production worker precision-boundary execution — CI confirmation — 2026-12-05

PR #77 head `f5cfa25f3ca6b81a0103ce53aa35c8919bde66f3` now executes the captured Production `process_limit_orders()` body in disposable PostgreSQL 17 with the precision-boundary case. This supersedes the earlier statement above that the discrepancy was arithmetic-only and not yet executed as a SQL regression.

- Exact Decimal workflow run [47519799049](https://github.com/shahram-adim/DigiArz/actions/runs/47519799049): SUCCESS.
- Stop-Limit lock-scope workflow run [47519799003](https://github.com/shahram-adim/DigiArz/actions/runs/47519799003): SUCCESS.
- Captured worker 8-place buy/sell accounting regression: PASS for the controlled 8-place scenarios.
- Captured worker precision-boundary regression: PASS as a diagnostic; the expected mismatch was reproduced.

Observed in the disposable fixture for four partial fills:
- Reservation consumption: `10.133580245789000000`
- Wallet debit: `10.13358024`
- Transaction ledger: `10.13358024`
- Unreconciled difference: `0.000000005789000000`

The test's PASS means that the known discrepancy was successfully detected, **not** that accounting reconciles. This is an execution against the captured function and a reduced synthetic schema; it is not a live Production observation or full schema-parity proof.

#### Required accounting policy before any rollout

The candidate direction is a single per-fill quote-settlement quantization boundary at the wallet/ledger scale: quantize gross and fee consistently to 8 decimal places, derive the settled total from those quantized components, and use that exact settled total for wallet delta, reservation consumption and transaction ledger. Keep base-asset quantity precision separate and preserve the invariant that no positive base quantity is filled for a zero-quantized quote amount. Recompute remaining reserve/release from the same quantized policy. This is a proposed policy to validate, not an approved or deployed change.

Next disposable-CI gates:
1. Run the same non-terminating gross/fee cases against the candidate worker and prove wallet delta = reservation consumed = ledger amount after every partial fill and at final completion.
2. Cover buy and sell, one fill and multiple partial fills, tiny positive amounts, fee rounding boundaries, insufficient reservation, and concurrent workers.
3. Compare candidate and captured function outputs separately; never edit the captured snapshot.
4. Retain the authoritative schema/constraint/index/trigger/RLS/ACL/ownership parity gate. Until all gates pass, exact-decimal accounting remains BLOCKED for Production.

No Production writes, migrations, scheduler statements, worker/Cron actions, Auth/RLS/ACL changes, merge, deployment or paid resource were used. PR #77 remains Draft and unmerged.


### Candidate exact-decimal worker race and schema-parity follow-up — 2026-12-05

PR-head commit `c016174536941208e3802df38e5d6a8315e88a20` completed Exact Decimal workflow run [47523021659](https://github.com/shahram-adim/DigiArz/actions/runs/47523021659): SUCCESS. The new step, “Race draft exact-decimal worker advisory lock across two PostgreSQL sessions,” passed alongside the candidate worker settlement lifecycle integration.

The two-session test holds advisory transaction lock `739201126` in session A. Session B invokes the candidate worker and verifies `processed=0` while the lock is held. After A commits, B invokes the worker again and verifies exactly one fill, one trade row, one transaction row, and matching wallet debit, ledger amount and reservation consumption. This proves the candidate's global advisory-lock exclusion and the controlled post-release single-fill invariants. It does **not** claim overlapping worker-body execution: the global lock is specifically designed to prevent that overlap.

#### Reduced-fixture schema audit

The candidate integration and race tests both use `supabase/tests/exact_decimal_limit_worker_setup.sql`. Direct comparison with the migration fragments and the existing parity findings confirms that this fixture is intentionally reduced, not a complete schema reconstruction:

- `profiles` models only `id` and `is_active`; it omits the complete profile definition, foreign-key relationships, account-guard trigger and associated function dependencies.
- `orders` models the columns read/written by the candidate worker but omits production foreign keys, CHECK constraints, indexes, other columns, RLS/policies, triggers and ownership/ACL metadata.
- `order_reservations` has a minimal unique order reference but omits the authoritative FK/check/index/trigger and policy definitions.
- `wallets`, `asset_balances`, `trades` and `transactions` use selected columns/types only; ledger/ownership references and their production constraints, indexes, triggers, RLS and grants are not reproduced.
- `demo_trading_pairs` and `market_prices` likewise model only the fields needed by this worker test; freshness/index and provider/source metadata parity is not established.
- The fixture does not establish production function owner, SECURITY DEFINER metadata, search_path, execute grants, role behavior, extensions, or the full transitive dependency closure.

These are deliberate fixture limitations, not newly discovered defects in Production. The CI result is valid for the tested candidate logic and synthetic schema only.

#### Next safe gate

1. Keep the passing two-session exclusion regression unchanged.
2. Obtain/reconcile an authoritative schema-only baseline for the full financial dependency closure; do not infer missing DDL from these reduced fixtures.
3. Replay the authoritative DDL in disposable PostgreSQL 17 with scheduler statements excluded, then assert columns/typmods, constraints, indexes, foreign keys, triggers, RLS/policies, owners and grants against the approved metadata manifest.
4. Re-run the candidate lifecycle and race tests against that reconciled schema; retain captured Production worker tests as a separately labeled control.
5. Keep exact-decimal rollout BLOCKED until schema parity and accounting quantization policy are both accepted.

PR #77 remains open, Draft and unmerged. No Production or Recovery-Test operation, migration, scheduler invocation, worker/Cron action, Auth/RLS/ACL change, merge, deployment or paid resource was used.


### Focused widening-fixture source audit — 2026-12-05

A direct read of `supabase/tests/exact_decimal_type_widening_setup.sql` and its schema verifier sharpens the parity blockers. This fixture is materially broader than the tiny Limit-worker fixture, but its own header describes it as a fixture mirroring only the relevant Production catalog; it is not an authoritative schema-only dump.

Observed fixture contents and concrete gaps:

| Area | Fixture evidence | Parity status |
|---|---|---|
| Core order tables | Defines orders, trades, asset_balances, order_reservations and conditional_orders with selected checks/FKs/indexes | Partial; hand-authored definitions, not authoritative baseline |
| Wallet and ledger | Defines wallets with only balance_usdt and transactions with only amount | Incomplete; missing full columns, keys, constraints, indexes, triggers and policies |
| Profiles / market | No full profiles, demo_trading_pairs or market_prices definitions in this setup | Missing from this fixture |
| Account guard | `current_account_is_active()` returns constant true; `private.guard_active_account_writes()` is a no-op | Explicit test stubs; cannot validate account-state behavior |
| Triggers | Only INSERT guards on orders and trades are installed | Missing the captured INSERT guard on transactions; no full trigger inventory |
| RLS | Enabled on orders, trades, asset_balances, order_reservations and conditional_orders | Partial; wallets/transactions and other dependency relations absent |
| Policies / grants | Hand-authored policies and table grants are captured by the fixture snapshot | Not authoritative; conditional_orders grants/policy must be reconciled against the source migration, and function ACLs are not represented |
| Ownership / function security | Snapshot table records table-object metadata, not a complete role/owner/function-security manifest | Missing owner, SECURITY DEFINER, search_path and EXECUTE ACL parity assertions |

The existing `exact_decimal_type_widening_schema_verify.sql` checks that the selected fixture catalog objects do not change during the widening rehearsal. It compares the live test catalog to `widening_schema_snapshot`, which is created from that same synthetic setup. This is a useful before/after preservation assertion; it does **not** compare the fixture to an independent authoritative Production manifest.

The source audit therefore does not justify upgrading the schema-parity status. It identifies specific next inputs needed: authoritative schema-only DDL or migration-history baseline for profiles, wallets, transactions, market_prices and demo_trading_pairs; complete trigger/function definitions including the transactions guard; table and function grants/owners; RLS and policies for every dependency relation; and the final migration ordering for those objects.

No code or fixture was promoted as authoritative, and no schema test was described as Production parity. The next action remains source-baseline recovery, followed by a separately versioned manifest and disposable PostgreSQL 17 comparison. Exact-decimal rollout remains BLOCKED.


### Recovery-catalog evidence update — 2026-12-05

A schema-only catalog pass was completed against the existing `DigiArz-Recovery-Test` project (`zrriqwyolcjhbappocuw`, PostgreSQL 17.11.0.019). Project metadata confirmed ACTIVE_HEALTHY. The pass used verbose table metadata and read-only `pg_catalog` queries; no application rows or financial records were selected, and the recovery project was not modified.

This newly recovered snapshot identifies three BEFORE INSERT triggers:
- `guard_active_account_orders` on `public.orders`
- `guard_active_account_trades` on `public.trades`
- `guard_active_account_transactions` on `public.transactions`

All call `private.guard_active_account_writes()`. Its recovered body selects the target user's `profiles.is_active` with `FOR SHARE` and rejects missing/inactive profiles. The snapshot also contains the real `current_account_is_active()` profile lookup and `get_demo_trading_fee_rate()` table-backed helper. This supersedes the earlier repository-search-only observation that the trigger name was found only in a no-op fixture. It does **not** establish current Production parity: the recovery restore is historical (handoff records 2026-11-21), and its workflow used `--no-owner --no-acl`; restored ownership/ACLs are not authoritative.

The catalog also exposes concrete widening-fixture gaps: recovered `wallets` includes id, user_id, USDT and IRR balances, timestamp, unique user key and nonnegative-balance check; recovered `transactions` includes id, user_id, currency, amount, transaction_type, description, timestamp and nonzero-amount check. The current widening fixture models each as a single-column table. The manifest `docs/EXACT_DECIMAL_SCHEMA_PARITY_MANIFEST_2026-12-05.md` records the broader core-table, index, constraint, RLS, policy, trigger and helper evidence with explicit provenance limits.

Next: reconcile these recovered definitions against current authoritative migrations or an approved current Production schema-only export, then build the disposable PostgreSQL 17 bootstrap. Do not copy this historical snapshot into a supposedly authoritative fixture until source parity is confirmed. Exact-decimal rollout remains BLOCKED.
