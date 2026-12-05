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
