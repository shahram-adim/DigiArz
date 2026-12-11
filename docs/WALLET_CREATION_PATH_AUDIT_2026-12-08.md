# Wallet Creation Path Audit — 2026-12-08

## Scope and method
Read-only inspection of the live Supabase Production catalog for project `gfoaubfilhttnwjykaox`, plus repository code search. No Production writes were performed during this audit. The separately owner-approved change to the `wallets.balance_irr` column default is already applied and independently read back as `500000000`.

## Live Production findings

### Wallet creation paths found in stored routines
The live routine scan for references to `public.wallets` identified these wallet-creation writers:

1. `public.new_user_setup()`
   - Inserts explicit values: `200 USDT` and `500000000 IRR`.
   - SECURITY DEFINER, owner `postgres`, empty search_path, ACL unchanged.
   - Bound to the expected `auth.users` insert trigger (one match).

2. `public.execute_demo_trade(text,text,numeric,numeric)`
   - Uses `INSERT INTO public.wallets(user_id) ... ON CONFLICT DO NOTHING`.
   - Therefore a missing wallet receives table defaults: now `200 USDT` and `500000000 IRR`.
   - SECURITY DEFINER, owner `postgres`, empty search_path.

3. `private.admin_adjust_wallet(uuid,text,text,numeric,text)`
   - Uses `INSERT INTO public.wallets(user_id) ... ON CONFLICT DO NOTHING`.
   - Therefore a missing wallet receives the same current table defaults.
   - SECURITY DEFINER, owner `postgres`, empty search_path; body checks `private.is_super_admin()` before insertion.

Other live trading entrypoints inspected (`place_limit_order`, `place_conditional_exit_order`, `place_stop_limit_order`) require an existing wallet and raise if it is missing; they do not create one. `process_limit_orders()` updates existing wallets and does not create them.

### Table access and triggers
- `public.wallets` has no non-internal triggers.
- RLS policy observed: authenticated users may SELECT only their own wallet while account is active.
- Table grants observed: `authenticated` has SELECT only; `service_role` and `postgres` have write privileges. No authenticated INSERT/UPDATE/DELETE grant was observed.
- No direct browser-client wallet insert/upsert path was found in the repository search queries used (`from('wallets').insert`, `from('wallets').upsert`).

### Current default and existing balances
- `wallets.balance_usdt` default: `200`.
- `wallets.balance_irr` default: `500000000` (50 million toman).
- Post-change read-only aggregate: 1 existing wallet, total `200.00000000 USDT` and `1000000000 IRR`. This confirms the existing wallet remained unchanged.

## Conclusion
The three identified live wallet creation routes now converge on the approved seed:
- Signup explicitly inserts 200 USDT + 500,000,000 IRR.
- Market trade auto-creation and admin adjustment auto-creation use the corrected table defaults.

No additional live wallet-creation routine was found in the catalog scan. This is a source/catalog audit, not a full proof against privileged manual SQL or future code changes.

## Migration source-of-truth finding (fresh read-only check, 2026-12-08)
- Read `supabase_migrations.schema_migrations` directly from Production.
- Current live ledger count is **61 applied migrations**, first version `20261113153808`, latest version `20261206171426`.
- The first applied migration is `20261113153808_approved_wallet_defaults_fees_and_coin_reviews`.
- The matching SQL file `supabase/migrations/20261113153808_approved_wallet_defaults_fees_and_coin_reviews.sql` is absent from `main`; GitHub contents lookup returned 404 and the exact-path commit-history endpoint returned an empty list.
- Checked the migration directory on `main`, this audit branch, `port/canonical-pair-mainline-2026-12-04`, and `feature/iran-exchange-expansion-raastin-sarmayex-2026-11-29`; the missing file was not present in these checked trees.
- Searched all **1,089 currently listed GitHub Actions artifacts** across 11 pages. There were 13 unique artifact names; none indicated SQL, schema, database, migration, backup, dump, or wallet exports. This does not rule out expired artifacts, inaccessible artifacts, or externally stored backups.
- Checked published GitHub releases; the returned releases were Android debug APKs, not database/schema backups.
- Existing repository document `supabase/MIGRATION_RECONCILIATION.md` independently lists this exact migration among applied migrations with no local SQL source and records broader migration-history drift (missing applied sources, timestamp mismatches, and unapplied local migrations). Its historical applied-count snapshot is stale; the current live ledger count above supersedes it.
- The migration name is suggestive but does not prove it created `public.wallets` or owns its current defaults. No missing SQL body was reconstructed or guessed.
- Consequently, no migration was fabricated, no migration history row was changed, and `supabase db push` remains unsafe.

## Next safe action
The repository's accessible Actions artifacts/releases did not contain a matching backup. Recover the SQL from an external trusted deployment artifact or backup if one exists. If none exists, establish a fresh schema baseline from the live catalog and reconcile all 61 applied migrations against the local tree as a separately reviewed project; do not silently invent a historical migration or rewrite the remote ledger. The baseline/reconciliation must be rehearsed in disposable PostgreSQL 17 before any deployment.

## Safety
No wallet rows, balances, grants, RLS policies, triggers, RPC bodies, Auth settings, Cron jobs, workers, orders, trades, migration files, or migration-history rows were changed in this audit. PR #83 remains documentation/proposal work and must stay Draft/unmerged unless separately approved.
