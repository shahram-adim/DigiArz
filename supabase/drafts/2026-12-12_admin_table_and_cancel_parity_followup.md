# Follow-up read-only security and cancellation parity — 2026-12-12

## Test-only admin_users boundary
Read-only catalog inspection on `DigiArz-Recovery-Test` (`zrriqwyolcjhbappocuw`) found:
- `private.admin_users`: RLS enabled; FORCE ROW LEVEL SECURITY is false.
- No policies exist on this table.
- Table grants reported only for `postgres`; no direct table grant to `anon` or `authenticated`.
- `private.is_super_admin()` is SECURITY DEFINER and reads the table using the authenticated subject.
This supports the current design of a private admin-membership table accessed through guarded definer functions. It is not a complete proof of every possible indirect privilege path. No grants, policies, RLS flags, or data were changed.

## Cancellation parity — exact source recheck
Compared Production (`gfoaubfilhttnwjykaox`) and Test (`zrriqwyolcjhbappocuw`) definitions for all three cancellation RPCs:

| RPC | Production inactive-account guard | Test inactive-account guard |
|---|---|---|
| `cancel_limit_order(uuid)` | absent | present |
| `cancel_stop_limit_order(uuid)` | absent | present |
| `cancel_conditional_exit_order(uuid)` | present | present |

Additional call-chain detail:
- Production `cancel_stop_limit_order` delegates cancellation of a triggered child limit order to `cancel_limit_order`; neither Production function checks account-active status.
- Test checks account-active status at the start of `cancel_stop_limit_order` and `cancel_limit_order`.
- All reviewed cancellation paths scope the target order/reservation to `auth.uid()` and validate order/reservation state before releasing funds.
- This is source-level parity evidence only; no Production RPC was invoked and no runtime behavior is asserted beyond the definitions.

## Decision required before any behavior change
Product policy remains unresolved: should a deactivated account be allowed to cancel/release its own open limit and stop-limit orders? The Production implementation currently permits that path, while Test rejects it. No code change is proposed or applied here. Aligning environments or changing Production behavior requires explicit approval and a separately reviewed migration.

## PR / CI
PR #93 remains Open, Draft, unmerged. Latest commit at time of this note: `854e9c4c8bb4839c38f71c9751562a282b178441`.
No push or pull_request workflow runs were returned for that SHA; combined status list is empty. CI is unverified, not passed.

No Production writes, migrations, grants, RLS/Auth settings, Cron, worker, order-engine, merge, deployment, or publication changes were made.
