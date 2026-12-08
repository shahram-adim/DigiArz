# Exact table, constraint, index, RLS, policy and trigger comparison — 2026-12-08

## Result

**All captured application object definitions in the compared categories match the candidate at normalized text/metadata level.** This remains a static comparison, not a PostgreSQL parse or replay.

Source snapshots:
- `docs/schema-baseline/LIVE_TABLES_POLICIES_TRIGGERS_2026-12-08.json`
- Candidate: `docs/schema-baseline/CANDIDATE_APPLICATION_SCHEMA_2026-12-08.sql`

| Category | Captured live | Candidate parsed | Comparison |
|---|---:|---:|---|
| Tables | 36 | 36 | 36/36 names and all columns match |
| Columns | 241 | 241 | 241/241 type, default and NOT NULL match |
| Constraints | 136 | 136 | 136/136 name and normalized definition match |
| Indexes | 66 | 66 | 66/66 normalized definitions match |
| RLS enabled tables | 34 | 34 | 34/34 |
| RLS policies | 21 | 21 | 21/21 command, roles, USING and WITH CHECK match |
| Application triggers | 5 | 5 | 5/5 normalized definitions match |

The two captured pg_net backup tables have no indexes; all 66 non-null captured index definitions were found.

## Comparison method

- SQL statements were split while respecting quoted strings, dollar-quoted routine bodies and nested parentheses.
- Table columns were parsed from each CREATE TABLE statement and compared by schema/table/column name, type, default expression and nullability.
- Constraints were extracted from ALTER TABLE ADD CONSTRAINT statements and compared by name and normalized definition.
- Index and trigger statements were compared after removing identifier quotes, collapsing whitespace and ignoring the terminal semicolon.
- Policies were compared by name, command, target roles, USING expression and WITH CHECK expression; expression comparison normalizes redundant outer parentheses and whitespace.
- RLS ENABLE statements were counted and matched against the captured tables with RLS enabled.

## What this does not prove

- No PostgreSQL parser or database accepted these statements; local PostgreSQL/Docker tooling remains unavailable.
- It does not validate FK creation order, external Auth/pg_net types and functions, extensions, ownership, grants/ACLs, platform-managed objects, runtime RLS behavior, or trigger behavior.
- It does not prove semantic equivalence for expressions whose parsing depends on PostgreSQL's grammar or runtime name resolution.
- Candidate deliberately excludes roles, grants, extensions, platform schemas/event triggers, data and migration history. Owner and ACL reconstruction are not covered by this comparison.
- A successful static match is not a restore certification or release approval.

## Safety boundary

No SQL was executed. No Production objects, migrations, roles, grants, Auth, Cron, Worker or order-engine settings were changed. No merge or deploy. Candidate remains non-executable pending disposable target validation and external dependency prerequisites.
