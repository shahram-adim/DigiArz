# Wallet Creation Path Audit — 2026-12-08

## Scope and method
Read-only inspection of the live Supabase Production catalog for project `gfoaubfilhttnwjykaox`, plus repository code search. No Production writes were performed during this audit. The separately owner-approved change to the `wallets.balance_irr` column default is already applied and independently read back as `500000000`.

## Live Production findings

### Wallet creation paths found in stored routines
The complete live routine scan for references to `public.wallets` identified these wallet-creation writers:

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

## Remaining source-of-truth work
The current repository search did not identify a definitive original migration that owns the `wallets` table definition. Do not edit historical migrations or run `db push` based on this scan. A future, separately reviewed forward migration should be generated only after reconciling migration history and confirming the authoritative schema source. Production already has the approved default; do not reapply or backfill it.

## Safety
No wallet rows, balances, grants, RLS policies, triggers, RPC bodies, Auth settings, Cron jobs, workers, orders, trades, or migrations were changed in this audit. PR #83 remains documentation/proposal work and must stay Draft/unmerged unless separately approved.
