# Exact-head CI verification and next gate — 2026-12-05

## Live verification

Verified directly against GitHub at 2026-12-05:

- PR #77: https://github.com/shahram-adim/DigiArz/pull/77
- Branch: `port/canonical-pair-mainline-2026-12-04`
- Verified head before this documentation-only commit: `e8577ccd542356e38f1fa44e10a89bd4705612a0`
- PR state: open, Draft, unmerged.
- Exact Decimal workflow run [47485312879](https://github.com/shahram-adim/DigiArz/actions/runs/47485312879): completed successfully. The job's substantive steps all passed, including disposable PostgreSQL arithmetic/Toman regressions, schema-widening preflight and rollback rehearsals, isolated Market/Limit/Stop-Limit/TP-SL lifecycle integrations, two-session worker/cancel/trigger races, canonical Market intake idempotency, provider-native mapping, and synthetic lock-inversion detection.
- Day 12 Stop-Limit lock-scope differential run [47485312832](https://github.com/shahram-adim/DigiArz/actions/runs/47485312832): completed successfully; all 8 job steps passed.

## Interpretation and limits

These are successful CI results for the tested commit and the test suites that actually ran. The financial lock-inversion probe uses two synthetic rows and independent PostgreSQL sessions; it validates PostgreSQL's deadlock detection for the inferred two-row lock cycle, not execution of the real financial RPCs and not a Production incident.

The canonical adapter/UI bridge remains dormant. The PR description explicitly gates activation on complete canonical schema, shared ledger, UI lifecycle, and source-faithful migration/security rehearsals. The repository evidence audit still identifies missing authoritative base-schema, trigger, and dependent-function provenance. The candidate shared profile-row serialization protocol remains a design hypothesis until every writer/lifecycle path is proven against authoritative schema in disposable PostgreSQL.

## Next gate

1. Obtain authorized, secret-safe schema-only DDL plus trigger and dependent-function definitions and reconcile them with the migration archive and applied-version evidence.
2. In disposable PostgreSQL only, validate one consistent account-level lock protocol across Market/Limit placement and execution, conditional/Stop-Limit workers, cancellation, reservation release, and deactivation. Include active-account revalidation, transaction scope, SKIP LOCKED behavior, and concurrency/fairness checks.
3. Continue the canonical Market worker contract only where execution/slippage and fee/settlement rounding policies are already explicit. Do not invent unresolved financial policy.

## Safety boundary

This entry records CI evidence and the next validation gate only. No merge, publish, Production SQL/migration/DML, Production permissions/Auth/RLS/ACL change, live Cron/Worker/order-engine change, or paid service/infrastructure was performed. Keep PR #77 Draft and unmerged; do not activate the adapter.


## Checkpoint «شهرام ۴۱۱» — live exact-head recheck, 2026-12-05

### GitHub verification
- Rechecked PR #77 directly: open, Draft, unmerged; branch `port/canonical-pair-mainline-2026-12-04`; exact head `e0884f66225dec47e0bb5663a18bbf87fd74e406`; 272 commits, 46 changed files; mergeable=true. Mergeability is metadata only and is not approval to merge.
- Exact-head Exact Decimal workflow [47486210087](https://github.com/shahram-adim/DigiArz/actions/runs/47486210087): completed SUCCESS.
- Exact-head Day 12 Stop-Limit lock-scope differential [47486210107](https://github.com/shahram-adim/DigiArz/actions/runs/47486210107): completed SUCCESS.
- Both runs were fetched for the exact current PR head, not inferred from an earlier commit.

### Focused source audit
- Re-read the checked-in Limit worker, conditional/TP-SL migration, and Stop-Limit migration.
- Confirmed the source-level lock-order concern remains: Limit and conditional workers lock order/conditional rows before reservation rows, while account deactivation updates reservation rows before the related order rows. Stop-Limit has additional parent/child lock paths that must be included in any common protocol.
- The profile-row serialization idea remains a candidate only. This source review does not prove it safe across placement, execution, cancellation, child synchronization, and deactivation; no SQL fix was applied.
- The repository still lacks an authoritative base-schema bootstrap and complete trigger/dependent-function provenance needed for a source-faithful disposable replay. Existing minimal fixtures and synthetic deadlock probe are not substitutes.

### Next safe gate
1. Obtain authorized, secret-safe schema-only DDL plus trigger and dependent-function definitions and reconcile them with migration history.
2. Build the disposable PostgreSQL replay from that verified schema and exact function bodies.
3. Test both lock winners across Limit/conditional/Stop-Limit worker versus deactivation, then mixed placement/cancel/child-sync contention; assert bounded completion, no double fill, reservation conservation, and ledger/wallet invariants.
4. Only after those tests pass, consider a separately reviewed draft-only common account-lock implementation.

### Safety
No Production/Recovery-Test data, SQL, migration, Auth/RLS/ACL, live Cron/Worker/order engine, merge, publish, or paid infrastructure was touched. PR #77 remains Draft and unmerged; adapter remains dormant.


## Checkpoint «شهرام ۴۱۲» — exact-head CI and read-only schema evidence, 2026-12-05

### Exact-head CI
- PR #77 remains open, Draft, and unmerged at head `8c37d03435962424775c25077501416dc49a3a24`.
- Exact Decimal run [47488339921](https://github.com/shahram-adim/DigiArz/actions/runs/47488339921) completed SUCCESS: all 37 reported job steps completed successfully; no failed steps. This includes the two-session Stop-Limit trigger-versus-cancel replay against captured function bodies and the later disposable PostgreSQL quote-freshness-after-wallet-lock check.
- Day 12 Stop-Limit lock-scope differential run [47488339924](https://github.com/shahram-adim/DigiArz/actions/runs/47488339924) completed SUCCESS: all 8 job steps passed.
- These results apply to the exact PR head above. They do not prove the missing cross-path worker/deactivation matrix.

### Newly obtained read-only Supabase schema evidence
- Confirmed project metadata only: DigiArz project `gfoaubfilhttnwjykaox`, ACTIVE_HEALTHY, PostgreSQL 17.11.0.018.
- Read-only metadata inspection retrieved public table columns, primary/foreign keys and check constraints, the applied migration-version list, public trigger definitions, and live function definitions for key financial paths (including Limit placement/worker, conditional worker/cancellation, Stop-Limit placement/cancellation, and account deactivation).
- Trigger definitions include the active-account write guards on orders, trades, and transactions; the guard function takes a profile-row `FOR SHARE` lock. This is relevant to the global lock protocol and must be represented in the disposable replay.
- The live deactivation body confirms the reservation-before-order update sequence; the live conditional worker locks conditional/order rows before reservation. This strengthens the source-level inversion finding, but is not evidence of a Production deadlock.
- Inspection was limited to schema/catalog metadata and function/trigger definitions. No business rows, user records, wallet/order/trade contents, or Recovery-Test data were queried. No SQL writes, migrations, permissions, RLS/Auth changes, Cron/Worker changes, or other Production modifications were made.

### Updated next gate
1. Finish a complete schema-only export/reconciliation: all relevant schemas, table DDL, indexes, constraints, RLS policies, grants, triggers, dependent functions, and applied migration provenance. Current introspection is valuable but is not yet a complete portable bootstrap.
2. Build the disposable PostgreSQL 17 fixture from that reconciled schema and exact live function bodies, including the active-account guard trigger and its profile-row lock.
3. Execute both lock winners for worker/deactivation across Limit, conditional, and Stop-Limit, then mixed placement/cancel/child-sync contention; verify bounded completion, SQLSTATE/retry behavior, no double fill, reservation conservation, and wallet/asset/ledger invariants.
4. Keep any implementation in a separately reviewed Draft-only branch. Do not activate the canonical adapter.

### Safety
No Production writes or business-row reads were performed. PR #77 remains Draft and unmerged; no publish, paid service, live Cron/Worker/order-engine change, or permission/security change was made.


## Checkpoint «شهرام ۴۱۳» — expanded schema/RLS inventory, 2026-12-05

### Exact-head verification
- PR #77 head before this documentation commit: `ac71acb9eb4575a343c6fc2f508cc8b41b5286c1`; PR remains Draft and unmerged.
- Exact Decimal run [47488575013](https://github.com/shahram-adim/DigiArz/actions/runs/47488575013): still running at last poll; 8 steps succeeded, no failures; active step was atomic lock-timeout rehearsal for widening migration.
- Day 12 Stop-Limit lock scope differential [47488575004](https://github.com/shahram-adim/DigiArz/actions/runs/47488575004): still running at last poll; 4 steps succeeded, no failures; active step was parent-only vs parent-plus-child row-lock behavior.
- Do not report either run as passed until GitHub reports completed/success.

### Additional read-only catalog inventory
- Read-only Supabase catalog review expanded to all non-system schemas for table/column metadata, keys and constraints; generated current TypeScript database types for `public` and `private`; inspected installed extensions, public/private RLS policies and RLS/force-RLS flags.
- Public/private policy inventory currently shows RLS enabled on all listed application tables except two legacy private backup tables named `digiarz_pg_net_queue_backup_20261121` and `digiarz_pg_net_response_backup_20261121`; these two have RLS disabled. Their contents were NOT queried. Record as a separate access-boundary review item; do not alter policy or inspect backup data without explicit authorization.
- The active-account guard remains a critical concurrency participant: its trigger function reads the profile row `FOR SHARE`. Any test model must include this profile lock alongside the order/reservation/wallet locks.
- Generated TypeScript types and catalog metadata are useful inventories, not a portable authoritative DDL export: they do not fully encode function bodies, triggers, grants, ownership, extension configuration, all dependency ordering, or every PostgreSQL object needed for a faithful bootstrap.

### Remaining work / safety
1. Reconcile complete schema-only DDL and dependency provenance from migrations plus catalog definitions, including indexes, policies, grants, trigger/function dependencies and extension requirements.
2. Build the disposable PostgreSQL 17 schema from verified source and exact function/trigger bodies, without copying any Production business rows or backup contents.
3. Rehearse both lock winners for worker/deactivation and mixed placement/cancel/child-sync contention; include profile `FOR SHARE`, wallet locks, row-lock scopes, SKIP LOCKED, bounded retries and financial invariants.
4. Keep PR #77 Draft/unmerged and adapter dormant. No production policy or schema remediation was applied.

No business-row contents were read; no Production SQL writes, migrations, policy/grant/Auth/RLS changes, Cron/Worker changes, merge, publish, or paid infrastructure were performed.


## Checkpoint «شهرام ۴۱۴» — exact-head CI completion, 2026-12-05

### Exact-head GitHub verification
- PR #77 remains open, Draft, and unmerged on `port/canonical-pair-mainline-2026-12-04`.
- Verified tested head: `8e988768af4c11d4926b3b9e4dad28f14153dc43`.
- Exact Decimal workflow [47488664248](https://github.com/shahram-adim/DigiArz/actions/runs/47488664248): completed SUCCESS. All 36 reported job steps completed successfully; zero failed steps.
- Day 12 Stop-Limit lock-scope differential [47488664528](https://github.com/shahram-adim/DigiArz/actions/runs/47488664528): completed SUCCESS.
- Exact Decimal run includes disposable PostgreSQL schema-widening preflight/timeout/rollback rehearsals; isolated Market/Limit/Stop-Limit/TP-SL lifecycle tests; two-session worker/cancel/trigger races; captured-function Stop-Limit trigger-versus-cancel; canonical Market intake idempotency; quote freshness after wallet-lock wait; owner-scoped idempotency; provider-native mapping; Toman history concurrency; and synthetic lock-inversion detection.

### Interpretation and remaining gap
- These results establish that the listed tests passed on the exact tested head. They do not establish that a shared account/profile lock protocol is correct across every Production financial path.
- The lock-inversion detector is still a synthetic two-row PostgreSQL probe, not a complete replay of the real worker/deactivation functions with all actual trigger dependencies. Do not interpret it as proof of a Production deadlock or as a validated fix.
- The source-faithful disposable replay remains the next correctness gate. It must include the active-account guard trigger and profile `FOR SHARE` lock, actual function/trigger bodies, order/reservation/wallet locks, parent/child Stop-Limit synchronization, cancellation, and deactivation. Use synthetic data only.

### Next actions
1. Reconcile authoritative schema-only DDL and dependency provenance; do not read business rows or backup contents.
2. Build the disposable PostgreSQL 17 replay from verified DDL and captured function/trigger bodies.
3. Exercise both lock winners and mixed worker/placement/cancel/child-sync/deactivation races; assert bounded completion, no double fill, reservation conservation, and wallet/asset/ledger invariants.
4. Keep any implementation in Draft-only review. Do not activate the canonical adapter pending the full acceptance gate.

### Safety
This checkpoint records CI evidence only. No Production SQL write, migration, business-row read, Auth/RLS/ACL/permission change, Cron/Worker/order-engine change, merge, publish, or paid service/infrastructure was performed. PR #77 remains Draft and unmerged.


### Source-archive refinement — «شهرام ۴۱۴» follow-up
- Located the existing 59-entry applied-migration evidence archive on PR #75 branch `audit/56-asset-reconciliation-clean-2026-12-02`, with manifest and README. The archive states that its first 55 SQL bodies were recovered read-only from the applied migration ledger; four later Toman files are rollout-branch snapshots whose exact deployed SQL parity is explicitly unverified.
- The archive is expressly labelled **evidence archive only — never replay these files** and sits outside `supabase/migrations/`. It is not a disposable bootstrap and must not be copied into the live migration path or passed to `supabase db push`.
- This improves provenance for specific incremental migration bodies (including the Limit, conditional, and Stop-Limit engine migrations), but it does not supply the missing original base-table DDL, complete schema bootstrap, grants/ownership, or a complete dependency-ordered replay. The source-faithful test gate therefore remains open.
- No archive SQL was executed or copied. No Production or Recovery-Test data was read or modified. No migration, live worker/Cron/order engine, permission, merge, or publish action was performed.


## Checkpoint «شهرام ۴۱۵» — exact-head CI recheck, 2026-12-05

### Verified CI on commit `c898141feec069fb083069132d3a27f33d422a04`
- Exact Decimal workflow [47488924033](https://github.com/shahram-adim/DigiArz/actions/runs/47488924033): completed `success`; job `exact-decimal` reports 37 steps and zero failed steps.
- Stop-Limit Lock Scope workflow [47488924123](https://github.com/shahram-adim/DigiArz/actions/runs/47488924123): completed `success`; job `lock-scope` reports 8 steps and zero failed steps.
- These are disposable GitHub Actions PostgreSQL/CI results. They do not prove complete Production schema/ACL parity or resolve account-deactivation lock ordering.

### Source-faithful replay gate remains open
- Reconfirmed that the checked-in widening fixture defines `private.guard_active_account_writes()` as a no-op; it is not the authoritative Production trigger body.
- Existing audit evidence identifies the active-account guard as a critical lock participant and records a recovery-snapshot fingerprint, but that fingerprint is not a verified current Production definition and recovery ACLs were not preserved.
- Do not use the synthetic two-table lock-inversion probe or reduced Stop-Limit fixtures as proof of the complete Production worker/deactivation interleaving.
- Next technical gate: assemble a fresh disposable PostgreSQL 17 bootstrap from authoritative schema-only DDL and verified function/trigger bodies, including profile `FOR SHARE`, then exercise both lock winners with synthetic rows only. If any dependency cannot be sourced authoritatively, document the exact gap rather than stubbing it and claiming parity.

### Safety / branch state
- PR #77 was rechecked as open and Draft; keep it unmerged and the adapter dormant.
- No Production SQL/data access, migration, Auth/RLS/ACL/permission change, Cron/Worker/order-engine change, merge, publish, deployment, or paid infrastructure was performed.


## Checkpoint «شهرام ۴۱۶» — exact-head CI completion and lock-target correction, 2026-12-05

### Exact-head CI
- PR #77 head: `5a4ca505709b7dc6d139264d71a57f8d7798f4fd`; open, Draft, unmerged.
- Exact Decimal run [47489194735](https://github.com/shahram-adim/DigiArz/actions/runs/47489194735): completed SUCCESS; 37 job steps, zero failed steps.
- Day 12 Stop-Limit Lock Scope run [47489194740](https://github.com/shahram-adim/DigiArz/actions/runs/47489194740): completed SUCCESS; 8 job steps, zero failed steps.

### Focused migration-source correction
- Re-read the exact checked-in migration bodies for Market/Limit, conditional execution, and Stop-Limit.
- In `20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql`, the explicit `FOR SHARE` clauses lock the enabled `demo_trading_pairs` row and the fresh `market_prices` row. They do not lock `profiles`.
- In the conditional and Stop-Limit worker queries, `profiles` is joined/checked with `p.is_active IS TRUE`, while the explicit `FOR UPDATE OF c,o SKIP LOCKED` locks the conditional/order rows. Their `FOR SHARE` clause is on `market_prices`, not profiles.
- The Limit worker similarly filters through `EXISTS (SELECT ... profiles ... is_active)` and locks candidate orders with `FOR UPDATE SKIP LOCKED`; the migration source does not show a profile-row lock there.
- This is a source-level observation only. Earlier read-only catalog notes describe a live account-guard trigger that takes a profile `FOR SHARE` lock, but its authoritative function body is not present in the repository source archive and must not be inferred from the no-op test fixture or stale recovery-snapshot fingerprint. Preserve that as separate live-catalog evidence with unresolved source parity.
- The potential lock-order/deactivation race remains unproven either way until the exact trigger body and dependency-complete schema are replayed in fresh disposable PostgreSQL 17 with synthetic data.

### Next gate and safety
1. Keep the two successful CI runs tied to this exact head; do not generalize them into proof of Production parity.
2. Obtain/verify the exact trigger body and complete schema-only dependency set, then build a fresh disposable PostgreSQL 17 bootstrap and deterministic two-session race harness.
3. Keep PR #77 Draft/unmerged and adapter dormant. No Production SQL/data access or writes, migration, permission/Auth/RLS/ACL change, live Cron/Worker/order-engine change, merge, publish, deployment, or paid infrastructure was performed.

## Checkpoint «شهرام ۴۵۸» — CI completion and source-provenance recheck, 2026-12-05

### Completed CI runs
- Exact Decimal workflow [47524088979](https://github.com/shahram-adim/DigiArz/actions/runs/47524088979), tested commit `ddb94de5fae32ec115f275250e6906c2a81f1007`: completed SUCCESS; job `exact-decimal` completed successfully.
- Day 12 Stop-Limit lock-scope differential [47524088964](https://github.com/shahram-adim/DigiArz/actions/runs/47524088964): completed SUCCESS; job `lock-scope` completed successfully.
- Both runs were re-fetched after completion; neither is still in progress.

### Source provenance recheck
- Repeated repository code search for authoritative base DDL of `profiles`, `orders`, `wallets`, `transactions`, and `order_reservations`. Search results continue to locate the reduced test fixtures and incremental migrations, not a complete authoritative base-schema source.
- Existing source audit records that the Market/Limit, TP/SL, and Stop-Limit migrations define RPC bodies and incremental changes but do not constitute a complete dependency-ordered base-schema bootstrap. The Recovery-Test catalog remains a historical snapshot, not current Production parity.
- No fixture was promoted to authoritative schema, no guessed DDL was introduced, and no new SQL replay was claimed.

### State and next gate
- PR #77 rechecked: open, Draft, unmerged. Keep the canonical adapter dormant.
- Next gate remains an authorized schema-only DDL + trigger/function/grant provenance reconciliation, followed by a fresh disposable PostgreSQL 17 replay using only synthetic rows.
- Exact Decimal CI success is limited to the tests that ran; it does not resolve the outstanding source-faithful schema/trigger parity gate.

### Safety
No Production or Recovery-Test business rows were read; no Production SQL, migration, Auth/RLS/ACL/permission, Cron/Worker/order-engine, merge, publish, deployment, or paid infrastructure action was performed.
