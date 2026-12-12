# Security finding: boolean result of catalog-sync admin RPC is not enforced

Date: 2026-12-11

## Scope

Static review of `supabase/functions/sync-iran-exchange-assets/index.ts` on the repository `main` branch identified a candidate authorization defect. A proposed source-level guard has since been added to this Draft branch only; it has not been merged or deployed.

## Evidence in source

The Edge Function:

1. Requires an Authorization header beginning with `Bearer `.
2. Calls `/rest/v1/rpc/is_current_user_super_admin` using the caller's JWT.
3. On `main`, rejects the request only when `adminCheck.ok` is false (non-2xx HTTP status).
4. On `main`, does not parse or require a boolean `true` response body before continuing.
5. Later uses the service-role key to upsert rows into `exchange_asset_observations`.

The prior repository security review, `docs/SECURITY_REVIEW_2026-11-20.md`, describes the corresponding super-admin helper as checking that `auth.uid()` is non-null and then checking the `super_admin` role. If the RPC returns HTTP 2xx with JSON `false` for a non-super-admin caller, a status-only check is insufficient.

## Finding

**Potential authorization bypass / privilege-boundary failure.**

If PostgREST returns HTTP 2xx with a JSON boolean `false` for a non-super-admin caller, the current `main` implementation can continue beyond the authorization check and reach code that performs privileged catalog writes with its service-role credential.

This is a source-level candidate finding, not a runtime-confirmed exploit. The exact deployed RPC response shape, Edge Function invocation policy, and live behavior have not been exercised.

## Proposed remediation on this Draft branch

The proposed source patch parses the RPC response JSON and requires the exact boolean value `true`; malformed JSON and every other value return 403 before the exchange-provider loop. This patch exists only on the Draft branch and is not deployed.

## Regression coverage and limitations

- PR #88 adds static checks that the response is parsed, exact boolean `true` is required, and the guard precedes provider iteration.
- Dependent PR #91 adds a mocked behavioral harness covering HTTP failure, malformed JSON, false, null, string `"true"`, and exact boolean true. Denied cases assert zero mocked provider calls and zero mocked writes.
- These tests do not execute the complete Edge Function against Supabase, prove the deployed RPC response shape, or establish production exploitability.
- Still required: independent code review and positive/negative verification in a genuinely isolated Supabase/Edge Function environment, with no Production access.

## Safety boundary

No live request, credentials, Supabase/Production access, migration, grant/policy/Auth change, Cron/order-engine operation, asset activation, deployment, or merge has been performed. The `main` branch remains unchanged. Keep PR #88 and its dependent PR #91 Draft/unmerged pending review and explicit approval for any production-impacting action.
