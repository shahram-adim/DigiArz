# New-user demo wallet seed correction — proposal only

**Status:** Draft proposal; NOT applied to Supabase Production.
**Observed live definition:** `public.new_user_setup()` inserts a wallet with `balance_usdt = 200` and `balance_irr = 1000000000`.
**Approved product default:** 200 USD demo credit + 50,000,000 toman demo credit.
**Storage conversion:** the legacy `balance_irr` column stores rial, so 50,000,000 toman = 500,000,000 rial.

## Proposed change

In the existing `public.new_user_setup()` function, change only the new-wallet seed value:

- Keep `balance_usdt = 200`.
- Change `balance_irr` from `1000000000` to `500000000`.

Do not change the existing-wallet data, admin adjustment logic, transaction history, or any trading/worker/cron behavior.

## Pre-implementation checks — completed

1. The complete current Production function definition and its owner, ACL, SECURITY DEFINER flag, empty search_path, and trigger binding were fetched and preserved by read-only inspection.
2. Product default and rial conversion were confirmed: 50,000,000 toman = 500,000,000 IRR.
3. Isolated PostgreSQL rehearsal from the captured function/trigger source passed:
   - new auth user gets exactly 200 USDT and 500,000,000 IRR;
   - repeated auth.users ID is rejected by the source table's primary key before the trigger runs; the function itself is not idempotent if invoked directly a second time;
   - injected wallet insert failure rolls back auth user, profile, and wallet changes;
   - unrelated existing wallet remains unchanged;
   - owner, SECURITY DEFINER, empty search_path, ACL, and trigger binding assertions pass.
4. Trigger retry semantics were explicitly documented: single-fire per auth.users row, not intrinsically idempotent. A direct second function invocation would hit the profiles primary key.

### CI evidence

- Dedicated signup rehearsal: [run 48135011051](https://github.com/shahram-adim/DigiArz/actions/runs/48135011051) — SUCCESS.
- Full exact-decimal workflow: [run 48135010993](https://github.com/shahram-adim/DigiArz/actions/runs/48135010993) — SUCCESS; all 25 steps passed, including the signup seed regression.

These are disposable PostgreSQL test results, not a Production deployment or proof of a live Production change.

## Remaining gate

**Explicit owner approval is still required before any Production migration or function replacement.** No executable migration is included or executed.

## Non-goals / safety

- This proposal does not alter the current Production wallet (observed as 200 USDT + 1,000,000,000 IRR).
- No backfill or correction of existing accounts.
- No Auth, trigger, Production, Cron, Worker, or order-engine settings are changed.
- No paid service or infrastructure is introduced.
- Keep this PR Draft and unmerged until the owner explicitly approves the next action.

## Acceptance criteria

The isolated test suite proves the proposed new-account default is 200 USDT + 500,000,000 IRR (50 million toman), while existing accounts and wallets remain unchanged. Production rollout remains blocked pending explicit owner approval.
