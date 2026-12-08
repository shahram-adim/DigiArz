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

## Required pre-implementation checks

1. Fetch and preserve the complete current Production function definition and its owner, ACL, SECURITY DEFINER flag, search_path, and trigger binding.
2. Confirm the product default remains 50,000,000 toman and that the legacy rial storage conversion is still ×10.
3. Build an isolated PostgreSQL rehearsal from the exact function/trigger source:
   - new auth user gets exactly 200 USDT and 500,000,000 IRR;
   - a repeated auth.users ID is rejected by the source table's primary key before the trigger runs; the function itself is not idempotent if invoked directly a second time;
   - a failed wallet insert rolls back profile creation and signup transaction;
   - an existing wallet balance is never updated by this signup trigger;
   - trigger owner, SECURITY DEFINER, search_path, and ACL remain unchanged.
4. Treat the current trigger as single-fire per auth.users row, not intrinsically idempotent: a direct second function invocation would hit the profiles primary key. Review signup retry/error semantics before proposing a migration.
5. Obtain explicit owner approval before any Production migration.

## Non-goals / safety

- This proposal does not alter the current Production wallet (currently observed as 200 USDT + 1,000,000,000 IRR).
- No backfill or correction of existing accounts.
- No migration is included or executed.
- No Auth, trigger, Production, Cron, Worker, or order-engine settings are changed.
- No paid service or infrastructure is introduced.

## Acceptance criteria

The isolated test suite must prove the new-account default is 200 USDT + 500,000,000 IRR (50 million toman), while existing accounts and wallets remain byte-for-byte unchanged. Production rollout remains blocked pending explicit approval.
