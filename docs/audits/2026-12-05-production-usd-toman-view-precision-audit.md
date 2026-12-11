# Production schema and USD-to-Toman precision audit — 2026-12-05

## Scope and safety
Catalog and aggregate reads only against the existing Supabase Production project. No DDL, DML, view replacement, migration, order, balance, provider, scheduler, or permission change was executed.

## Verified live findings
- The eight Toman amount columns inspected across `market_toman_prices` and `market_toman_price_history` are already `numeric(40,22)` in Production.
- `market_toman_performance` currently reads the Toman price columns directly. Its live definition was inspected; no dependent view/materialized-view object was found in the catalog query.
- The separate `market_prices_with_toman` view still computes `round(p.price * fx.price_toman, 0) AS price_toman`. This rounds the USD-to-Toman fallback to a whole Toman and can turn sufficiently small positive values into zero.
- `market_prices.price` is `numeric(38,18)`; the exposed `market_prices_with_toman.price_toman` expression is an unconstrained numeric result.
- The catalog query found no dependent routines directly recorded against the two Toman base tables.

## Interpretation and caveat
The current Production issue is not a missing widening of the Toman base columns: those columns are already widened. The remaining confirmed precision-loss point is the whole-Toman rounding expression in `market_prices_with_toman`.

A count based on `scale(price_toman) > 10` against the fixed-scale `numeric(40,22)` column is not a valid measure of meaningful source precision: PostgreSQL stores values at the declared scale. Do not use that aggregate as evidence that every row contains 22 meaningful fractional digits.

## Next safe work
1. Trace all consumers of `market_prices_with_toman.price_toman` and determine whether they require whole-Toman display values or precise numeric values.
2. Prepare a separate Draft-only view candidate that preserves fractional Toman values for calculations while leaving display formatting to the UI.
3. Add disposable PostgreSQL regression cases proving a small positive USD price remains positive after conversion, and verify no trading/order path changes.
4. Keep Production unchanged until independent review and explicit owner approval.

## Release gate
No Production migration or view replacement is authorized by this audit. PR remains Draft and unmerged.


## Consumer trace and regression fixture — 2026-12-05 follow-up
- Read the current branch's index.html: the primary market loader reads market_prices and market_fx_rates separately; it does not query market_prices_with_toman. The Toman market panel reads market_toman_performance instead.
- The current branch's migration definition for market_prices_with_toman confirms the exact loss point: round((p.price * fx.price_toman), 0) AS price_toman.
- Repository code search also surfaced references in a legacy/archived HTML snapshot and the migration that defines the view. Those results are not evidence that the current primary UI consumes this view. A complete database-side RPC/routine dependency inventory remains a separate verification item.
- Added supabase/tests/market_prices_with_toman_micro_price_precision.sql: a disposable PostgreSQL arithmetic regression showing a positive USD micro-price converts to a positive fractional Toman value, while the legacy whole-Toman round expression converts the same fixture to zero.
- This is a regression fixture only; the view definition and all Production objects remain unchanged. Run the new SQL test in the disposable PostgreSQL CI workflow and inspect the exact commit's result before treating it as validated.

## Production database-side consumer inventory — read-only, 2026-12-05
- Confirmed the existing Production project is `ACTIVE_HEALTHY` (PostgreSQL 17.11).
- `pg_depend` lookup for `public.market_prices_with_toman` returned only the view's own rewrite rule and its automatically associated row type; no external dependent object was recorded.
- Independent scans of `pg_views` and `pg_matviews` definitions found no other view/materialized-view definition containing this view name.
- Routine scan using `pg_get_functiondef` across ordinary functions, procedures, and window functions found no routine definition containing this view name. A separate `prosrc` scan also returned no matches.
- The live view definition still applies `round(p.price * fx.price_toman, 0)`; this remains the confirmed fractional-Toman precision-loss point.
- The view has `security_invoker=true`. Its ACL currently lists `anon`, `authenticated`, and `service_role` in addition to owner; this inventory does not establish that those roles can read underlying rows, because invoker privileges and underlying table grants/RLS also apply. No ACL or policy change was made.
- Combined with the current-branch UI trace, no current primary-UI, dependent-view, or routine consumer was found. This is a catalog/source inventory, not proof against dynamic SQL, external clients, cached queries, or consumers outside this repository.
- One attempted combined diagnostic query initially errored because it evaluated `pg_get_functiondef` on aggregate entries; it was narrowed to supported routine kinds and rerun successfully. No database state was changed.
- Production remains read-only and unchanged. Do not alter the view until external/dynamic consumers and the intended display-versus-calculation contract are independently reviewed.


## Expanded live consumer scan — 2026-12-05 follow-up
- Repeated a read-only Production scan across view/materialized-view definitions, function source, non-internal trigger definitions, policy expressions, and rule definitions for the exact identifier `market_prices_with_toman`.
- The only textual match was the view's own automatically generated `_RETURN` rule; no other object matched.
- Queried `cron.job` command text separately; no scheduled job references this view.
- Reconfirmed the live view still uses whole-Toman `round(..., 0)`; the directly recorded dependent-object count is zero apart from the view's own rule machinery.
- This reduces the known in-database consumer risk but cannot rule out dynamic SQL assembled at runtime, external application clients, cached prepared statements, dashboards, or consumers outside the repository/project. No production change is justified by this scan alone.
- All queries were SELECT/catalog-only; no schema, data, ACL, Auth, Cron, Worker, or order-engine state was modified.


## PostgreSQL statement-history cross-check — read-only, 2026-12-05
- Confirmed the `pg_stat_statements` extension is installed in schema `extensions`; its statistics have been accumulating since `2026-11-21 05:15:55+00`.
- A read-only search of `extensions.pg_stat_statements` returned three normalized statement shapes containing `market_prices_with_toman`, each with one recorded call. They include (a) a 20-symbol direct select of the view, and (b) two 49-symbol CTE/aggregate-style lookups joining the view.
- These statement shapes demonstrate that the view has been queried during the statistics window, but the extension does not attribute historical statements to a client address or reliably identify the originating application. The two CTE shapes resemble the diagnostic inventory queries used during this audit; the direct 20-symbol lookup cannot be safely attributed from the available statistics alone. Therefore none of the three is classified as a confirmed external application consumer.
- A simultaneous `pg_stat_activity` read found no currently active query referencing the view. This is only a point-in-time observation and does not establish absence of intermittent clients.
- No client identity, external dashboard, dynamic SQL caller, or cached prepared-statement owner can be established from these available read-only records. The external-consumer gate remains open; do not apply the view migration in Production until the owner confirms whether any external clients depend on the current whole-Toman semantics.
- All checks were SELECT-only. No database state, ACL, Auth, Cron, Worker, or order-engine state was modified.


## Statement role attribution cross-check — read-only, 2026-12-05
- Re-read the three matching normalized entries in `extensions.pg_stat_statements` and joined their `userid` to `pg_roles` and `dbid` to `pg_database`.
- All three entries are attributed to database role `postgres` in database `postgres`; each still has exactly one recorded call. This is consistent with privileged SQL-editor/administrative diagnostics, but it does not prove their origin: a backend or external service can also connect using that role.
- `pg_stat_activity` again showed no currently active statement containing the view name. No matching PostgreSQL log event was found in the available recent log window; statement logging is not sufficient to establish historical client identity here.
- No client address or application identity can be recovered for these historical statements from the available statistics. The direct 20-symbol query therefore remains unattributed, not confirmed external and not proven internal.
- No production state was changed; all database checks remained read-only.

## Follow-up attribution check — 2026-12-05 (read-only)

- Re-read the current PR branch source, including `index.html`, `supabase/functions/refresh-toman-market-prices/index.ts`, and `supabase/functions/sync-iran-exchange-assets/index.ts`. The primary frontend market loader reads `market_prices` and `market_fx_rates` separately; the inspected frontend and these Edge Function entrypoints contain no direct reference to `market_prices_with_toman`.
- Repository code search for the exact view name returned only the historical migration definition; it did not identify an application consumer. This search is not proof about external clients, generated SQL, other branches, or dynamically assembled requests.
- Re-read the three retained `pg_stat_statements` rows. The direct 20-symbol SELECT and both 49-symbol CTE statements each have one call and are attributed by PostgreSQL statistics to role `postgres` in database `postgres`. The statistics do not expose a client identity, API key, application name, HTTP request, or caller origin. Therefore the 20-symbol statement remains unattributed; the role attribution cannot establish that it was an internal audit query.
- No matching request was found in the already-reviewed 24-hour log window; this is not historical or complete API access logging.
- Conclusion: repository-local direct consumers were not found in the inspected current branch, but the 20-symbol statement and any external/dynamic consumers remain unresolved. Keep the fractional-value migration unapplied in Production until the owner accepts the compatibility risk or a separately versioned API contract is adopted.
- No Production schema/data/permissions, Auth settings, Cron/Worker, Edge Function, or order-engine changes were made.


## API privilege and exposure follow-up — 2026-12-05 (read-only)

- Rechecked effective table privileges in Production: `anon` and `authenticated` both have SELECT on `public.market_prices_with_toman`, `public.market_prices`, and `public.market_fx_rates`. `service_role` also has SELECT on the view.
- The database session returned NULL for `current_setting('pgrst.db_schemas', true)` and `current_setting('pgrst.db_extra_search_path', true)`; no matching PostgREST GUCs were present in `pg_settings`. This does not reveal the gateway's effective exposed-schema configuration, so it is not proof that the view is currently reachable over the REST API.
- Because public-role SELECT privileges exist, an API exposure path is plausible if `public` is included in the gateway's exposed schemas. The exact API reachability and external-client inventory remain unverified.
- Compatibility decision remains blocked: do not replace or alter the legacy view in Production. Prefer the separately named `market_prices_with_toman_exact` candidate for consumers that explicitly opt into fractional values, after its API exposure/grants contract is reviewed.
- Query was SELECT/catalog-only; no Production DDL/DML, ACL, Auth, API configuration, Cron/Worker, or order-engine state was changed.

## Schema-usage and REST probe boundary — 2026-12-05 (read-only)

- Rechecked the view's effective PostgreSQL prerequisites: `anon`, `authenticated`, and `service_role` each have `USAGE` on schema `public` and `SELECT` on `public.market_prices_with_toman`.
- The view remains owned by `postgres` with `security_invoker=true`. These grants make the view eligible for access by those roles if the PostgREST gateway exposes the `public` schema; they still do not prove the gateway's active exposed-schema list or a successful HTTP request.
- An unauthenticated HTTPS probe from the available execution environment could not resolve the Supabase host (DNS/network unavailable). No API key was sent and no REST response was obtained. This is an environment limitation, not evidence that the Supabase REST endpoint is down or inaccessible.
- Therefore API reachability remains explicitly **unverified**. Do not claim that the REST endpoint is reachable or unreachable from these checks. The legacy-view compatibility gate remains open.
- All Production SQL remained SELECT/catalog-only. No schema, data, grants, API configuration, Auth, Cron, Worker, Edge Function, or order-engine state was changed.


## Disposable regression result — exact branch commit 2026-12-05

- GitHub Actions run [47558208458](https://github.com/shahram-adim/DigiArz/actions/runs/47558208458) completed with conclusion `success` for the exact branch head `8a2e57f4efbd2ac389bb6f40593313af7db7b39c`; all 40/40 job steps completed successfully.
- The dedicated disposable-PostgreSQL step **“Apply and verify fractional USD-to-Toman fallback view migration in disposable PostgreSQL”** completed successfully (step 27). The separate **“Rehearse additive versioned fractional Toman view without changing legacy contract”** step also completed successfully (step 28).
- These are isolated CI rehearsals only. The legacy view migration and the additive `market_prices_with_toman_exact` candidate remain under `supabase/drafts/`; neither was applied to Production. The live legacy view, grants, RLS, API configuration, Auth, Cron/Worker, and order engine were not changed by this CI run.
- CI success validates the checked-in disposable fixtures and scripts for this exact SHA; it does not resolve the unattributed historical 20-symbol statement, prove REST exposure/reachability, or close the external-consumer compatibility gate.
- Keep PR #76 Draft and unmerged. Production change remains blocked pending owner review of the external-consumer contract and explicit approval.

## Follow-up CI verification — exact branch head 2026-12-05

- GitHub Actions run [47558531045](https://github.com/shahram-adim/DigiArz/actions/runs/47558531045) completed with conclusion `success` for exact head `835d863ba50742e547ac4d3e568d672f3eac01f3`.
- The `exact-decimal` job completed successfully; all 40/40 reported job steps completed and no step reported failure.
- This verifies the checked-in disposable regression and rehearsal workflow for this exact commit only. It does not validate or modify Production, resolve the unattributed historical view query, or close the external-consumer/API compatibility gate.
- PR #76 remains open, Draft, and unmerged. No Production schema/data/permission, Auth, Cron/Worker, Edge Function, or order-engine changes were made.


## Final migration rehearsal and effective access recheck — 2026-12-05

- Exact branch head `68641c2cb83e998e42f2a9c692d7a8777de4e5bc`, GitHub Actions run [47559225593](https://github.com/shahram-adim/DigiArz/actions/runs/47559225593), completed with conclusion `success`; the `exact-decimal` job completed all 41/41 steps.
- The exact-head run includes the dedicated disposable-PostgreSQL rehearsal **“Reconcile already-widened Production Toman schema without rewriting numeric columns”**; that step passed. It verifies the migration's no-op path when target Toman columns are already `numeric(40,22)`, rather than attempting another rewrite.
- A fresh read-only privilege check confirmed `anon` and `authenticated` have `USAGE` on schema `public` and effective `SELECT` on the legacy `public.market_prices_with_toman` view. This reinforces that an external REST consumer is plausible if the gateway exposes `public`; it does not prove REST exposure or identify a client.
- The proposed `public.market_prices_with_toman_exact` relation is absent in Production, as expected: it remains a Draft-only candidate and has not been applied. The failed read-only existence probe made no database change; a follow-up query confirmed the legacy view privileges above.
- The three historical matching `pg_stat_statements` entries remain attributed to role `postgres`, one call each, with no client identity. The direct 20-symbol query remains unattributed; do not classify it as internal or external without evidence.
- Conclusion: disposable migration rehearsal is green, but external/dynamic consumer attribution and effective PostgREST schema exposure remain unresolved. Keep both view changes unapplied in Production; use the separately named exact view only after an explicit API contract and owner approval.
- No Production DDL/DML, grant/ACL, Auth, API configuration, Cron/Worker, Edge Function, or order-engine change was made.
