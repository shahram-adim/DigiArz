# Security finding: boolean result of catalog-sync admin RPC is not enforced

Date: 2026-12-11

## Scope

Static, read-only review of `supabase/functions/sync-iran-exchange-assets/index.ts` on the repository main branch. This report records a candidate authorization defect; it does not change runtime code or permissions.

## Evidence in source

The Edge Function:

1. Requires an Authorization header beginning with `Bearer `.
2. Calls `/rest/v1/rpc/is_current_user_super_admin` using the caller's JWT.
3. Rejects the request only when `adminCheck.ok` is false (non-2xx HTTP status).
4. Does not parse or require a boolean `true` response body before continuing.
5. Later uses the service-role key to upsert rows into `exchange_asset_observations`.

The prior repository security review, `docs/SECURITY_REVIEW_2026-11-20.md`, describes the corresponding super-admin helper as checking that `auth.uid()` is non-null and then checking the `super_admin` role. A boolean-returning RPC can therefore successfully return HTTP 200 with JSON `false` for a caller who is not a super-admin.

## Finding

**Potential authorization bypass / privilege-boundary failure.**

If PostgREST returns HTTP 2xx with a JSON boolean `false` for a non-super-admin caller, the current status-only check permits execution to continue. The function then performs privileged catalog writes with its service-role credential. This could allow an authenticated non-admin to trigger catalog synchronization and writes.

This is a source-level finding, not a runtime-confirmed exploit. The exact deployed RPC response shape, Edge Function invocation policy, and live behavior were not exercised in this audit.

## Required isolated negative tests

Before accepting a code fix, test the handler with mocked RPC responses:

- HTTP 200 + JSON `true`: authorized path may continue.
- HTTP 200 + JSON `false`: must stop with 403 and make zero upstream exchange calls and zero database writes.
- HTTP 401/403/500: must stop with 403 (or a deliberately documented safe error) and make zero upstream calls/writes.
- Empty, malformed, or non-boolean response: fail closed; zero upstream calls/writes.
- Missing/invalid caller JWT: fail closed.

Also verify that the positive path remains functional for a real super-admin in an isolated environment.

## Safe remediation direction (not applied)

Parse the RPC response as JSON and require the exact boolean value `true`; reject every other value before entering the exchange loop. Add isolated tests proving that no fetch to exchange providers and no service-role REST write occur on every denied/malformed case.

Do not treat HTTP `response.ok` alone as authorization.

## Safety boundary

No runtime code was changed. No live request, credentials, Supabase/Production access, migration, grant/policy/Auth change, Cron/order-engine operation, asset activation, deployment, or merge was performed. This branch is documentation-only and must remain Draft/unmerged pending review and explicit approval for any security-code change.
