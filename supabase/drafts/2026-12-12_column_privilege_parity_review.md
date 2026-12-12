# Column-level privilege parity review — 2026-12-12

Scope: read-only information_schema column privilege comparison for Production (gfoaubfilhttnwjykaox) and isolated Test (zrriqwyolcjhbappocuw), focused on profiles, coin_reviews, coin_review_reports, wallets, balances, orders, trades, transactions, and reservations. No table rows were read; no grants, policies, schema, data, Auth, Cron, worker, or order-engine settings changed.

## Findings

1. profiles: Test grants anon SELECT on all inspected profile columns (id, email, created_at, is_active, deactivated_at); Production grants anon none. Both projects have the same RLS SELECT policy `auth.uid() = id`. For anon, auth.uid() is NULL, so this policy should filter rows; this is a privilege drift, not evidence of anon profile disclosure.

2. order_reservations: Test grants authenticated SELECT on all inspected reservation columns; Production grants authenticated no direct column SELECT. Both projects have the same RLS policy `auth.uid() = user_id`. Production's app path appears to rely on the scoped SECURITY DEFINER RPC rather than direct table SELECT. Test direct SELECT is therefore an environment/API contract difference, though RLS scopes it to the caller's own rows.

3. coin_reviews: Production has anon INSERT and UPDATE column privileges; Test does not. Both projects have no anon INSERT/UPDATE policies (write policies are authenticated-only). Thus Production's extra anon column grants are not by themselves proof of anon writes; they are unnecessary privilege surface to review separately. Authenticated own-review column privileges align.

4. coin_review_reports: Authenticated column SELECT differs (Production yes, Test no); authenticated INSERT aligns (both yes); authenticated UPDATE differs (Production yes, Test no). The policy inventory shows only an authenticated INSERT policy requiring caller identity and active account. No SELECT or UPDATE policy is present in either project, so the extra Production SELECT/UPDATE grants are not evidence of accessible rows or successful updates.

5. Financial tables (wallets, asset_balances, orders, trades, transactions): inspected column privileges align between Production and Test: authenticated SELECT only; no anon SELECT and no direct authenticated INSERT/UPDATE column grants. order_reservations is the exception described above.

## Safe disposition

- No permission or policy changes made.
- Do not grant Production direct SELECT on order_reservations merely to match Test; verify client dependencies and keep the scoped RPC contract unless a deliberate design decision says otherwise.
- Review Test's anon profile SELECT and Production's excess review-table column grants under a separately approved least-privilege change plan.
- Runtime negative/positive tests are still required to establish effective access; catalog results alone do not prove data exposure or successful writes.

Note: this file refines earlier table-level observations by distinguishing table/column privileges from RLS policy outcomes.