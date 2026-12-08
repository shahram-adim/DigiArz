# Exact captured routine-to-candidate comparison — 2026-12-08

## Result

**56/56 routine definitions matched exactly after conservative formatting normalization.**

Compared:
- Live source: `docs/schema-baseline/LIVE_FUNCTION_DEFINITIONS_2026-12-08.json`
- Candidate: `docs/schema-baseline/CANDIDATE_APPLICATION_SCHEMA_2026-12-08.sql`
- 56 captured live routines; 56 candidate routine declarations parsed.
- Matched by lowercased schema-qualified routine name and normalized argument declaration text.
- For every match, the routine body and routine header (return type, language, security mode, configuration and other header clauses) were identical after removing SQL comments and normalizing whitespace/case.
- Result: 56 exact normalized header matches; 56 exact normalized body matches; 0 missing; 0 ambiguous; 0 differences.

## Method and interpretation

A small structural text parser located each `CREATE OR REPLACE FUNCTION` declaration, its argument list, `AS $tag$` body delimiter and matching closing delimiter. It compared each live definition with its candidate counterpart. The normalization removes comments, collapses whitespace and compares case-insensitively. It does not rewrite SQL tokens or reorder clauses.

This is stronger than checking function names alone, but it is **not a PostgreSQL parser or semantic-equivalence proof**. In particular:
- It does not prove that dependencies resolve, objects can be created in the proposed order, or PL/pgSQL statements compile on the target.
- It does not validate ownership, grants, ACLs, extension versions, Auth context, pg_net worker behavior, RLS execution, trigger behavior or runtime outcomes.
- Comment-only differences are intentionally ignored.
- The captured snapshot and candidate are the exact branch files listed above; future edits require rerunning the comparison.

## Safety boundary

No SQL was executed. No Production objects, migrations, roles, grants, Auth, Cron, Worker or order-engine settings were changed. No merge or deploy. The candidate remains non-executable until disposable PostgreSQL/Supabase-compatible validation and external dependency prerequisites are addressed.
