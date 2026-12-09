# Schema Baseline Reconstruction Gate — 2026-12-08

## Decision

**RECONSTRUCTION BLOCKED — evidence bundle is not yet a safe executable restore package.**

The captured catalog evidence is sufficient for structural validation and for designing a reconstruction plan, but it is not sufficient to replay the complete live Supabase application schema with behavioral equivalence. Do not generate or run a production migration from these snapshots.

## Captured application evidence

The point-in-time files under `docs/schema-baseline/` contain:

| Area | Captured |
|---|---:|
| Application tables (public/private) | 36 |
| Columns, defaults, NOT NULL, constraints, indexes, owner and RLS flags | 36 table definitions |
| RLS policies | 21 |
| Non-internal application triggers | 5 |
| Function definitions with owner, SECURITY DEFINER and config | 56 |
| Named user-defined types | 38 |
| Views with definitions/options/owners | 2 |
| Extensions with version/schema | 7 |
| Sequences with settings/ownership | 4 |
| Relation dependencies (partial) | 49 |
| Relation ACL rows | 42 |
| Function ACL rows | 56 |
| Default ACL rows | 6 |
| Non-built-in role metadata | 15 |
| Membership edges | 21 |
| Expanded relation/function/schema/type grants | 611 / 136 / 10 / 76 |
| Platform event triggers | 6 |

The snapshot validator is `tests/live-schema-baseline.test.js`. It validates expected inventory counts, wallet defaults (200 USDT and 500,000,000 IRR), and the platform event-trigger ownership/enabled state.

## Why a full replay is not yet safe

1. **Provider-owned objects are not application DDL.** The six event triggers are owned by `supabase_admin` and implement Supabase-managed GraphQL, pg_cron, pg_net and PostgREST behavior. Do not recreate, disable, or replace them.
2. **External schemas are referenced but not reconstructed.** The application snapshot is limited to `public` and `private`; routines and constraints can reference `auth`, `extensions`, `vault`, `net`, and provider-managed objects. For example, the wallet FK references `auth.users(id)`. Those schemas and their ownership/ACLs cannot be safely synthesized from this app-only snapshot.
3. **Routine dependencies are incomplete.** PostgreSQL catalogs do not provide a complete dependency graph for PL/pgSQL static references or dynamic SQL. The 49 relation-to-relation edges are partial evidence, not a valid topological restore order.
4. **Role and ACL replay is unsafe.** The 15 role records and 21 memberships include Supabase-managed identities. Expanded grants are evidence only; do not replay roles, memberships, default privileges, or grants as a bulk script.
5. **Extension availability is not established.** Captured versions and schemas do not prove that the same extension versions are available or installable in a disposable PostgreSQL instance.
6. **Migration history is unresolved.** Production has 61 ledger rows, while the repository has 40 local SQL files; exact version-prefix matching found 18 matches, 43 applied versions without exact local source, and 22 local files not present in the ledger. Some may be timestamp-renamed counterparts, but names alone do not prove equivalence. The first applied migration source `20261113153808_approved_wallet_defaults_fees_and_coin_reviews.sql` is absent from the repository's `main` branch.
7. **Local replay runtime is unavailable; a scoped disposable CI replay now passes.** The local environment lacks PostgreSQL server/client binaries and Docker. A separate GitHub Actions PostgreSQL 17.12 service now successfully replays the application-only candidate using explicitly test-only Auth/pg_net contracts. It validates DDL creation and inventory counts, not real Auth/JWT or pg_net worker behavior.

## Safe next reconstruction sequence

1. Obtain authoritative original SQL sources for all 61 applied migration ledger entries from trusted deployment artifacts or backups; record unavailable sources explicitly.
2. Build an application-only DDL candidate for `public` and `private`, excluding provider-owned schemas, roles, event triggers, and platform extensions.
3. Create disposable PostgreSQL 17 test fixtures for external dependencies (e.g. minimal `auth.users` and required extension stubs) only where their contract is understood; clearly label stubs as test-only.
4. Replay the candidate in a fresh disposable database, then compare table/type/view/function/trigger/policy/index/constraint signatures against the captured evidence.
5. Run application regression tests and dependency checks; record every unsupported provider behavior as a blocker rather than silently stubbing it.
6. Only after a complete diff and separate owner review may a deployment plan be proposed. Any Production DDL, migration execution, `db push`, migration-ledger edits, role/ACL/Auth/Cron/Worker changes remain prohibited without separate explicit approval.

## Safety boundary

This document is a readiness assessment and replay plan only. No Production writes, migration execution, schema changes, role/grant changes, Auth changes, Cron/Worker changes, or new paid infrastructure were performed.


## Disposable DDL replay result — 2026-12-09

The scoped CI replay (run 48287088212) succeeded on PostgreSQL 17.12. It reconstructed 36 tables, 56 routines, 21 policies, 5 application triggers, 2 views, and 4 owned sequences; both views retained `security_invoker=true`. The replay is intentionally limited to DDL and catalog inventory using non-equivalent test fixtures for external Auth/pg_net contracts.

The first replay exposed FK ordering and duplicated constraint-backed indexes. A subsequent replay exposed SQL-language routine dependency ordering. These defects were corrected in the candidate and the final replay passed.

**Gate remains BLOCKED for Production or behavioral restore.** Remaining blockers include the unresolved 61-row Production migration history (43 applied versions lack exact local source), provider-managed pg_net worker semantics, real Auth/JWT behavior, extension/version parity, Production roles/ACLs, and uncaptured live sequence counters. No Production migration or schema action is authorized by this CI result.
