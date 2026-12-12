# Refreshed Supabase security findings — 2026-12-12

Read-only `get_issues(type=security, severity=warning)` on both projects. Both projects were ACTIVE_HEALTHY at inspection. No remediation applied.

## Production: `gfoaubfilhttnwjykaox`
- Security checks completed.
- 2 anon-callable SECURITY DEFINER functions: `get_admin_market_listings()`, `get_exchange_discovered_market_assets()`.
- 23 authenticated-callable SECURITY DEFINER functions (includes admin, user financial, and read/config RPCs).
- Auth leaked-password protection is disabled (1 finding).
- These findings are not proof of exploitability by themselves; public catalog RPCs appear intentional read-only dependencies, and admin RPCs have separate source guards / isolated negative-test evidence. Continue reviewing function-specific authorization rather than blanket-revoking grants.

## Isolated Test: `zrriqwyolcjhbappocuw`
- Security checks completed.
- 21 authenticated-callable SECURITY DEFINER functions.
- No anon-callable SECURITY DEFINER finding in this result.
- No leaked-password protection finding returned for Test in this check.

## Safety
This was a read-only advisor refresh. No grants, function definitions, Auth settings, RLS policies, schema, data, Cron, worker, or order-engine were changed. Production leaked-password protection remains a dashboard/configuration item requiring an authorized configuration path and explicit approval.
