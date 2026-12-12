# Routine dependency and creation-order audit — 2026-12-08

Status: static dependency characterization only. No SQL executed.

## Captured live routine inventory

Source: `docs/schema-baseline/LIVE_FUNCTION_DEFINITIONS_2026-12-08.json`.
- 56 routines captured.
- 50 are SECURITY DEFINER.
- 54 carry `search_path=""`; 2 carry `search_path=pg_catalog`.
- External namespace references occur in routine bodies:
  - `auth.*`: 23 routine-body references/occurrences across identity and JWT context.
  - `net.*`: 21 references/occurrences across HTTP queue/response and HTTP request functions.
  - `extensions.digest`: 1 reference.
- These counts are text-scan occurrence counts, not unique object counts or a complete dependency graph.

## Application routine-call graph: important limitation

A conservative scan for schema-qualified calls of the form `public.name(...)` or `private.name(...)` did not detect any internal routine-call edges. This **does not mean the routines are independent**: many PL/pgSQL calls are unqualified, dynamic, trigger-driven, policy-driven, or resolved at runtime. PostgreSQL catalog dependencies do not fully capture these cases. No reliable total topological order can be asserted from this snapshot alone.

## Confirmed creation-order constraints

1. **Schemas and roles first:** create only disposable local schemas and non-login test roles. Do not copy Production role memberships, passwords, ACLs or ownership.
2. **External contracts before dependent objects:** Auth fixtures must precede Auth foreign keys/policies/routines; provider extension types and functions must exist before dependent columns/routines. Auth stubs are not security-equivalent. pg_net requires actual compatible objects and worker semantics; without them, dependent objects are blocked from behavioral replay.
3. **Tables and constraints:** create base tables first, then foreign keys after all referenced tables exist. Create indexes and sequence ownership after their relations/columns.
4. **Routine groups:** identify exact signatures and extract dependencies from each body. Create leaf helpers before callers; use iterative create/replace only where PostgreSQL permits unresolved PL/pgSQL body references. Validate each function signature, owner/security attributes, volatility, configuration, and grants separately.
5. **Views:** create after all referenced relations and functions. The two captured views are `public.market_prices_with_toman` and `public.market_toman_performance`.
6. **Policies and triggers:** create RLS policies after referenced roles, tables and helper routines exist; create triggers after their trigger functions exist. The five application triggers reference trigger functions that must be resolved first.
7. **Platform event triggers:** exclude all six Supabase-owned event triggers; do not recreate or disable them.

## Hard behavioral blockers identified

- Auth identity and JWT context (`auth.uid()`, `auth.jwt()`, `auth.users`) require a Supabase-compatible context not supplied by a bare PostgreSQL cluster.
- pg_net queue/response types, functions, and worker semantics are provider-specific; no empty stub may be treated as equivalent.
- `extensions.digest` requires the captured pgcrypto-compatible function/schema to exist.
- The captured snapshot does not contain a complete dependency graph for dynamic SQL, unqualified routine calls, trigger execution, RLS policy evaluation, extension internals, or worker scheduling.
- The local runtime still lacks PostgreSQL server/client binaries and Docker; therefore no parser, create-order, or replay validation has occurred.

## Recommended next validation artifact

Build a per-routine dependency worksheet with exact signature, language, security-definer flag, config, referenced schemas/relations, trigger/policy attachment, external calls, and unresolved dynamic references. Review high-risk SECURITY DEFINER routines before attempting even a disposable replay. Do not generate an automatic replay script from heuristic edges.

## Safety boundary

No Production SQL, DDL, migration, grants, Auth, Cron, Worker, role, or order-engine changes. No merge or deploy. This report is not a restore or release-readiness certification.
