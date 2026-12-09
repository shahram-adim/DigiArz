# Static audit of candidate application schema — 2026-12-08

## Result

**NOT A PRODUCTION-READY RESTORE — external provider and migration prerequisites remain unresolved.** This document began as a static text audit; a disposable PostgreSQL 17 DDL replay was subsequently added and passed (see the 2026-12-09 update below).

Candidate identity:
- Commit: `e9eedf6dd8046bba90f414ca0a12e2a30b970781`
- File: `docs/schema-baseline/CANDIDATE_APPLICATION_SCHEMA_2026-12-08.sql`
- 5,009 lines; 200,131 characters at audit time.

## Confirmed blockers

1. **External Supabase Auth dependency:** 51+ source references to `auth.` occur (including `auth.users` foreign keys and `auth.uid()` in policies/routines). A disposable target needs a clearly test-only Auth contract; this snapshot does not recreate `auth`.
2. **pg_net dependency:** 36 references to `net.` occur, including `net.http_method`, `net.http_get`, `net._http_response`, and `net.http_request_queue`. These require provider-specific extension objects and worker semantics; they cannot be replaced with empty stubs and called behaviorally equivalent.
3. **pgcrypto dependency:** the routine source calls `extensions.digest(...)`; extension installation/version/schema availability must be established in the disposable target.
4. **Type inventory interpretation corrected:** the 38 captured `kind=c` types are composite row types automatically generated for 36 tables and 2 views (verified by exact schema/name matching). They do not require standalone `CREATE TYPE` statements; the candidate's table/view DDL creates those row types implicitly. The prior audit incorrectly treated the absence of `CREATE TYPE` as a missing-type blocker. This correction removes that specific blocker. `net.http_method` remains an external provider-owned type prerequisite.
5. **Missing role bootstrap:** policies target `anon` and `authenticated` (and functions/grants assume Supabase roles), but this candidate does not create test roles. Production role/membership/grant replay remains prohibited.
6. **Function dependency order unresolved:** routines call other routines and reference provider objects. PL/pgSQL bodies and dynamic SQL are not fully represented by PostgreSQL dependency catalogs; source ordering alone is not proof of resolvability.
7. **Local runtime unavailable; disposable CI replay now available:** the local container has PostgreSQL 17.11 development metadata only (`pg_config`) and lacks server/client binaries and Docker. A GitHub Actions PostgreSQL 17.12 disposable service now replays the application-only candidate using explicitly test-only Auth/pg_net contracts. The first run exposed FK/unique-key ordering; the second exposed SQL-function dependency ordering. Both were corrected, and the final replay passed. These stubs validate DDL structure only and do not certify Auth or pg_net behavior.

## Evidence from the candidate

- Auth namespace references: 52 lines containing `auth.` (including the header note).
- pg_net namespace references: 36 lines containing `net.`.
- `extensions.digest`: present.
- All 38 captured composite row types map exactly to 36 tables + 2 views; zero unmatched types and zero table/view objects lacking a corresponding captured composite type.
- `CREATE TYPE`: absent, as expected for automatically generated table/view row types; no standalone enum/domain types were found in this 38-item inventory.
- Policies: 21 present.
- Application triggers: 5 present.
- The file includes two private pg_net queue/response backup table definitions with `net.http_method` and request/response payload-shaped columns. No row data is included. Treat these as sensitive operational structures and do not infer that the snapshot contains or restores their data.

## Correction after cross-checking the live type inventory

The type snapshot contains 38 entries and every entry has PostgreSQL type kind `c` (composite). A schema/name comparison confirms 36 entries correspond to the 36 captured tables and the remaining two correspond to the two captured views. PostgreSQL creates table row types and view row types automatically. Therefore, the lack of explicit `CREATE TYPE` statements is not a defect in this candidate. This was corrected after comparing both exact JSON snapshots; the original claim above is superseded.

## Next safe work

1. Extract the exact 38 type definitions into a separate ordered prerequisite section; distinguish application-owned types from provider-owned types.
2. Build an explicit external-dependency manifest for `auth`, `net`, `extensions`, and the required roles, marking each as a test-only fixture, provider prerequisite, or hard blocker.
3. Split replay phases: schemas/types/extensions; tables; constraints/indexes; functions in dependency groups; views; policies/triggers. Do not silently stub pg_net worker behavior.
4. Obtain a disposable PostgreSQL 17 server only through an already available free local runtime; do not create paid infrastructure or modify Supabase Production.
5. Run syntax and replay tests only after the above prerequisites are explicit, then compare catalog signatures against the captured baseline.

## Safety

No Production SQL, DDL, migration, role, grant, Auth, Cron, Worker, or order-engine changes were performed. PR #83 remains Draft and unmerged. This audit does not certify the candidate as executable.


## Disposable PostgreSQL replay update — 2026-12-09

Workflow: `.github/workflows/schema-baseline-disposable-replay.yml`
Successful run: https://github.com/shahram-adim/DigiArz/actions/runs/48287088212

The candidate was replayed on a fresh PostgreSQL 17.12 database with test-only external contracts. The verification step passed with exact counts:
- 36 application tables
- 56 routines
- 21 RLS policies
- 5 application triggers
- 2 views, both retaining `security_invoker=true`
- 4 sequences, all 4 with the captured ownership dependency

The replay uncovered and the candidate now fixes:
1. Primary/unique constraints are created before foreign keys that reference them.
2. Constraint-backed indexes are not recreated a second time as standalone indexes.
3. SQL-language wrapper routines are ordered after the internal routines they call.
4. Both captured views retain their `security_invoker=true` option.

**Scope limitation:** this is a successful application-DDL replay against test-only Auth/pg_net contracts, not a behaviorally equivalent Supabase restore. pg_net worker semantics, real Auth/JWT behavior, Production roles/ACLs, extension parity, migration history and live sequence counters remain outside the replay. Do not treat this result as authorization to deploy or execute Production SQL.
