# Test/Production profile and review-table privilege drift — 2026-12-12

Scope: read-only catalog comparison of Production (gfoaubfilhttnwjykaox) and isolated Test (zrriqwyolcjhbappocuw). No table rows were read; no SQL writes, RPC calls, grants, policies, schema, Auth, Cron, worker, or order-engine settings were changed.

## Observed table-level privilege differences

- profiles: Test grants anon SELECT; Production does not. Both projects have RLS enabled and the same SELECT policy, `View own profile`, predicate `auth.uid() = id`. For an anon request auth.uid() is NULL, so the policy should filter all rows; catalog comparison is not a runtime proof.
- coin_reviews: Production grants anon SELECT/INSERT/UPDATE/DELETE and authenticated SELECT/INSERT/UPDATE/DELETE. Test grants anon SELECT only and authenticated SELECT/INSERT/UPDATE/DELETE. Both have the same public SELECT and own-review write policies, except Test's DELETE policy additionally requires current_account_is_active(). The broader Production anon table privileges do not by themselves bypass RLS; anon write policies are absent.
- coin_review_reports: Test grants authenticated INSERT; Production does not. Both projects have the same INSERT policy requiring auth.uid() = reporter_user_id and current_account_is_active().

## Interpretation

These are effective table-privilege differences, not proof of unauthorized row access or successful writes. RLS policy predicates remain restrictive for profiles and review tables. The extra Test grants on profiles and coin_review_reports appear unnecessary relative to Production and should be reconciled only after confirming Test's intended parity. Production's broader coin_reviews anon table grants are also worth a separate least-privilege review, but must not be revoked without confirming app/API dependencies.

## Safe disposition

- No Production or Test grants/policies were changed.
- Do not infer that profiles data is exposed to anon solely from the SELECT grant; the matching RLS predicate is auth.uid() = id.
- Do not infer anon can write coin_reviews solely from the Production table grants; no anon write policy is present.
- If Test should mirror Production, review the profiles and coin_review_reports Test-only grants for a separately approved Test-only alignment.
- Review coin_reviews Production grants as a separate least-privilege task, with frontend/API dependency checks before any change.

This is a catalog and policy-definition review, not a runtime authorization test.