# Day 13 — Canonical order backend acceptance gate

Date: 2026-12-04
Branch: `port/canonical-pair-mainline-2026-12-04`
Status: acceptance specification only; prototype RPCs exist in draft SQL, but no Production changes.

## Verified baseline

- The browser adapter requires UUID `idempotency_key` on all five placement entrypoints and forwards it as `p_idempotency_key`.
- The draft order table has `UNIQUE (user_id, idempotency_key)`; the ledger has a unique idempotency key and trades have a unique idempotency key.
- The draft RPC file currently defines four functions: `get_my_demo_wallet_summary()`, `place_canonical_market_order(uuid,text,text,uuid)`, `place_canonical_limit_order(uuid,text,text,text,uuid)`, and `cancel_canonical_limit_order(uuid)`.
- Of the adapter's eight write/cancel RPC calls, three are present (Market placement, Limit placement, and Limit cancellation). Five are still absent: `place_canonical_conditional_exit`, `place_canonical_stop_limit_order`, `place_canonical_stop_limit_sell`, `cancel_canonical_conditional_order`, and `cancel_canonical_stop_limit_order`. Those adapter paths cannot work until matching server RPCs are implemented and tested.
- The canonical market worker is not implemented. The worker acceptance contract is design/test criteria only; execution policy values remain an explicit owner decision.
- Source review found the dormant Market intake prototype hard-codes `v_max_slippage_bps := 100` and uses it to calculate the buy reservation buffer. This is an unapproved placeholder, not an owner-approved execution/risk policy. It must not be treated as an approved bound or activated; revise it only after the owner explicitly selects the policy and align the worker enforcement with that decision.
- Canonical schema/RPC objects are absent from the live Production catalog (0/8 relations and 0/9 RPCs in the read-only fingerprint). The adapter must remain dormant.
- CI snapshots recorded in earlier revisions refer to earlier PR heads and are historical, not evidence for the current head. Check the exact current PR head and its workflow runs before relying on CI status.

## Mandatory server-side idempotency tests

1. Same owner + same UUID + same canonical payload: return the original order/result; create no second order, reservation, child, trade, or ledger effect.
2. Same owner + same UUID + different pair, side, order type, amount, trigger, or limit price: reject with a stable conflict error; preserve the original order and all balances/reservations.
3. Different owners + same UUID: remain isolated; one owner's key must not reveal or block another owner's order.
4. Two concurrent requests from the same owner with the same UUID and payload: serialize on the owner/key uniqueness boundary; exactly one order and one reservation lifecycle may be created; both callers receive the same canonical result.
5. Retry after transaction rollback: no partial order, reservation, child, trade, or ledger rows survive; a subsequent retry can create exactly one complete result.
6. Replays after cancellation or terminal status: return the original terminal order; never silently recreate or reopen it.

## Atomic accounting and ownership acceptance tests

- Buy reservation is quote-asset (USDT) scoped; sell reservation is canonical base-asset-ID scoped.
- The shared USDT wallet is not partitioned by pair. Reservations across two pairs consume the same owner's quote availability.
- For every order: reserved = consumed + released + still-reserved; no negative remainder and no over-reservation.
- Partial fills conserve each asset exactly at the chosen decimal scale; trade, fee, consume and release ledger entries are atomic with the order lifecycle.
- Ledger is append-only; all financial rows and child relations remain owner- and pair-consistent.
- A child conditional/stop-limit order is created at most once, linked to the same owner and pair, and cancellation/trigger/retry transitions are atomic.
- Cross-owner reads, writes, replay responses, cancellation and child access fail closed.

## Market execution policy — explicit owner decision required

Do not implement Market placement until one execution model is approved:
- pending order handed to a separately specified canonical worker; or
- immediate execution against a server-locked fresh quote.

The approved contract must also define maximum quote age, price-movement/slippage bound, buy-side quote reservation including fees/buffer, sell-side base reservation, partial-fill behavior, and exact fee/gross rounding. No value or policy is inferred here from the legacy engine or UI.

## Implementation gate

Only after the above contract is approved:
1. Implement missing write/cancel RPCs in a disposable PostgreSQL 17 prototype, never in `supabase/migrations/` initially.
2. Specify and implement the canonical worker only after the owner approves its execution and risk policy.
3. Add deterministic single-session, two-session concurrency, rollback, replay, ledger-conservation and owner-isolation tests.
4. Run the exact PR-head CI and inspect all job steps.
5. Obtain independent review and explicit owner authorization before any Production migration/deployment.

## Safety

PR #77 remains Draft/open/unmerged. Do not load the adapter in the live UI. No Production SQL, migration, schema/data, Auth/RLS/ACL, Cron/Worker, order-engine, wallet, balance, permission, deployment, merge or release changes are authorized by this document.

## Source review — reservation, cancellation and race coverage (2026-12-08)

- The Market and Limit intake prototypes serialize buy-side reservations on the owner's single `canonical_demo_wallets` row. Sell-side intake serializes on the owner's `canonical_asset_balances(user_id, coingecko_id)` row. Both then write the order, reservation, reserve-ledger entry and outbox row in the same SQL transaction.
- Limit cancellation follows the same funds-row-first lock order as placement, then locks the owner-scoped order and reservation, releases only the remaining reservation, appends one release-ledger entry, and marks the order cancelled. The reservation checks enforce `consumed + released <= reserved` and status/amount consistency.
- Existing two-session harnesses cover same-key Market replay and Market-vs-Limit buy-side shared-USDT contention in both lock orders, including Limit-cancel-vs-Market contention and release conservation. These are useful isolated rehearsals, not proof of full order lifecycle correctness.
- Coverage gap: the current canonical two-session scripts do not exercise concurrent sell-side Market-vs-Limit placement or sell-side cancellation against another reservation on the same base-asset balance mutex. Add those cases before treating base-asset reservation serialization as concurrency-verified. Also add same-key races across different order types/sides, and a future worker-vs-cancel race only after a worker exists.
- The Market intake SQL test currently asserts `max_slippage_bps = 100` and the resulting buffered reserve. Those assertions pin the current prototype placeholder for regression testing only; they do not represent owner approval. Replace the fixture expectation when the owner-approved risk policy is selected.
- No new two-session test was executed as part of this source-only review. Do not infer a passing runtime result from reading the harnesses.

## Current review disposition

The inspected Market/Limit/cancel code has a consistent funds-row-first locking pattern for the covered paths, and its transaction structure groups reservation, ledger and outbox writes atomically. Remaining acceptance blockers are the unapproved Market slippage/reservation policy, missing five adapter RPCs, absent canonical worker, and the sell-side concurrency coverage gap above. Keep the adapter dormant and PR #77 Draft/unmerged until all gates are satisfied.

## Sell-side base-balance concurrency rehearsal added (2026-12-08)

- Added disposable fixture `supabase/tests/canonical_sell_side_market_limit_race_setup.sql`, two-session harness `supabase/tests/canonical_sell_side_market_limit_two_session_race.sh`, and isolated PostgreSQL 17 workflow `.github/workflows/canonical-sell-side-market-limit-race.yml`.
- The harness exercises both lock orders for Market-sell (0.7 base) versus Limit-sell (0.6 base) against a 1.0 base balance; verifies the second request fails closed, and checks one order/reservation/ledger/outbox plus exact reserved totals.
- It also races a waiting Market sell against Limit cancellation (Market proceeds only after the release commits), then verifies a live Limit reservation blocks Market until explicit cancellation. Release ledger amount and reservation remainder are asserted exactly.
- The workflow installs only a disposable PostgreSQL 17 service and applies the draft schema/RPC prototypes only inside that ephemeral CI database. It does not touch Supabase Production.
- This is a new test harness, not a passing test result. Exact-commit CI status must be checked before claiming runtime verification. Worker-vs-cancel remains untested because no canonical worker exists.

### Follow-up static validation correction

- Re-fetched the newly added sell-side race files and found the fixture's psql meta-command had an extra leading backslash. Corrected it to the standard single-backslash `\\set ON_ERROR_STOP on` directive in commit `37ad8006cb2b65242d51b73284867c2cf7e4477e`.
- Re-fetched the fixture and confirmed the first line is now exactly `\\set ON_ERROR_STOP on`. This was a static source correction only; no PostgreSQL runtime execution has occurred.

### Sell-side race determinism and CI trigger correction

- Strengthened `supabase/tests/canonical_sell_side_market_limit_two_session_race.sh` to label competing sessions with `PGAPPNAME` and poll `pg_stat_activity` until the expected second session is demonstrably waiting on a PostgreSQL lock before allowing the holder transaction to commit. This covers Market-first vs Limit, Limit-first vs Market, and cancel-first vs waiting Market; the hold window is five seconds with a bounded waiter timeout.
- The initial standalone workflow was not present on the PR base branch, so GitHub produced no run for the new workflow file. To ensure pull-request CI can actually trigger without merging, moved the isolated PostgreSQL 17 job into the already-existing `.github/workflows/exact-decimal-tests.yml` workflow (which exists on `main`) and removed the redundant standalone workflow file.
- This is test-only CI wiring and synthetic ephemeral PostgreSQL. No Production database, order engine, Cron, worker, live pair, adapter wiring, merge, or deployment is changed.
- Runtime result remains pending until GitHub Actions reports the new exact-head run.

### Sell-side Market/Limit/cancel race runtime result

- GitHub Actions exact-decimal workflow run `48041889386`, job `canonical-sell-race` (`147393045813`), completed SUCCESS against disposable PostgreSQL 17.
- Confirmed in job steps: schema/RPC build passed; real two-session sell-side Market-first/Limit-second and reverse ordering passed; cancellation-vs-waiting-Market passed; final reservation/ledger/outbox conservation assertions passed. Log emitted: `canonical sell-side Market/Limit/cancel two-session reservation races: PASS`.
- The first CI attempt failed before test execution due to doubled shell line-continuation backslashes in the workflow; corrected on `e6ef070c0ceb3f28329372bd7d316633d721f9b7`, then rerun passed. This initial failure was workflow syntax, not a race assertion failure.
- Scope remains isolated CI only. No Production DDL/DML, migration, worker/Cron/order-engine change, pair activation, adapter wiring, merge, or deployment.


### Final ledger-guard CI result (2026-12-08)

- Exact GitHub Actions run `48052954012` completed SUCCESS for both jobs: `exact-decimal` (`147431078317`) and `canonical-sell-race` (`147431077934`).
- The exact-decimal job completed the broad isolated PostgreSQL 17 rehearsal matrix, including the latest ledger linkage checks: cross-order trade/ledger pairing rejected, mismatched trade side rejected, trade-linked ledger without order rejected, and orphan trade/fee postings rejected. Correctly paired ledger entries remain accepted.
- The canonical-sell-race job passed the catalog/runtime ledger guards, sell-side Market/Limit/cancel two-session races, bounded outbox retry/dead-letter checks, and exactly-one concurrent lease test.
- These are disposable CI rehearsals only. They do not prove a Production deployment or a complete order lifecycle.
- Static follow-up of the current draft RPC source confirms that the Market intake still hard-codes an unapproved 100 bps slippage buffer; keep this prototype dormant. The five adapter RPCs listed above remain absent, and no canonical execution worker exists.
- Accounting conservation is still not established across fill notional, fees, reservation consumption/release, wallet/base balance movements, and aggregate ledger reconciliation. Do not invent fee, rounding, debit/credit, partial-fill allocation, or reconciliation policies; owner approval is required.
- PR #77 remains Draft/unmerged. No Production writes, migration, pair activation, adapter wiring, Cron/order-engine change, merge, or deployment occurred.


## Follow-up source security review — intake, reservation and cancellation (2026-12-08)

Scope: re-read the exact current draft RPC source at `supabase/drafts/2026-12-04_canonical_pair_rpc_prototype.sql` and the schema prototype at `supabase/drafts/2026-12-04_canonical_pair_schema_prototype.sql`. This was a static source review, not a fresh database execution or a complete penetration test.

### Controls confirmed in source

- All four RPCs derive ownership from `auth.uid()`; they reject a null authenticated owner. No caller-supplied user ID is accepted.
- RPC execution is revoked from PUBLIC and anon and granted to authenticated. Financial row lookups in these functions are owner-scoped.
- Market/Limit intake validates positive decimal text, constrains side to buy/sell, uses owner-scoped idempotency, and groups order, reservation, ledger reserve entry, and outbox insertion in one transaction.
- Buy-side paths serialize on the single owner USDT wallet row; sell-side paths serialize on the owner/base-asset balance row. Cancellation acquires the same funds mutex before locking its owner-scoped order and reservation.
- Schema checks prevent negative wallet/base balances, reservation over-consumption, invalid reservation lifecycle status, and mismatched order/trade/ledger ownership linkage. The ledger has append-only mutation triggers and client writes are not granted in the draft schema.

### Remaining security/accounting caveats

- These controls do not establish end-to-end authorization, production exposure, or worker correctness. RLS/grants and SECURITY DEFINER bodies still require a complete exact-head catalog/runtime review before any activation.
- The Market RPC retains the hard-coded 100 bps slippage/reserve buffer, which is not owner-approved. No change was made because choosing a replacement would invent risk policy.
- The reservation schema constrains each reservation internally, but does not enforce aggregate wallet/base-balance-to-reservation conservation or aggregate ledger-to-balance reconciliation. Nor does it enforce fill notional and fee arithmetic. These require explicit settlement/fee/sign/rounding and partial-fill allocation decisions.
- The current cancellation path only supports Limit orders. Conditional/Stop-Limit cancellation and execution paths remain incomplete; the five adapter RPCs listed in the earlier gate are still absent, and no canonical execution worker exists.
- No additional SQL or runtime tests were authored in this static pass; no code changes to executable SQL were justified by a policy-neutral finding. The prior successful CI run remains the evidence for its own tested cases only.

### Disposition

Keep PR #77 Draft/unmerged and the adapter dormant. Do not apply these prototypes to Supabase Production, activate pairs, wire the adapter, or alter Cron/order-engine. Next implementation work is blocked on owner-approved settlement, fee, slippage, and reservation-consumption policies, followed by completion and isolated tests of the missing RPC/worker lifecycle.


## Follow-up schema access-control review (2026-12-08)

Reviewed the exact current schema prototype at `supabase/drafts/2026-12-04_canonical_pair_schema_prototype.sql` (390 lines; source SHA `6493e63dff4a49adac4ec3498c2ece28c00afee6`).

- RLS is enabled on all 12 canonical relations.
- Authenticated SELECT policies are owner-scoped for wallets, asset balances, orders, reservations, conditional orders, stop-limit orders, trades, and ledger entries.
- Pair and quote reads are intentionally open to authenticated users; provider mappings are limited to verified rows.
- Outbox has RLS enabled but no client SELECT policy and no authenticated SELECT grant in this prototype.
- The schema revokes all table privileges from PUBLIC, anon, and authenticated, then grants SELECT only on the 11 user/market read relations (not outbox). No direct client INSERT/UPDATE/DELETE grants appear in this access block.

This confirms the intended draft access matrix only. It does not establish that the prototype has been applied, that the live Supabase Data API exposes only intended schemas, or that the deployed object owners/privileges match this file. A live Production verification remains read-only and must be performed separately before any activation. No SQL or Production configuration was changed.


## Live Supabase Production catalog comparison — read-only (2026-12-08)

Project `gfoaubfilhttnwjykaox` was queried through SELECT-only catalog views. The combined catalog query returned empty arrays for all four requested datasets:

- `public.canonical_%` relations: **0 found**.
- `pg_policies` for `public.canonical_%`: **0 found**.
- table grants for `public.canonical_%` to PUBLIC/anon/authenticated/service_role: **0 found**.
- database-role settings for `pgrst.db_schemas` / `pgrst.db_extra_search_path`: **no matching entries found**.

Interpretation: the canonical schema prototype is not present in the live Production `public` catalog at this check, so its draft RLS/grant matrix cannot be compared against deployed canonical tables. This is consistent with the safety gate that the prototype remains unapplied. The absence of role-level PostgREST settings does **not** reveal the Dashboard's Data API exposed-schema configuration; that remains unverified and must be inspected in the Supabase Dashboard API settings. A separate read-only schema privilege check confirmed USAGE on `public` and `net` for anon, authenticated, and service_role; this is schema access only, not proof that any canonical relation exists or is exposed.

No DDL/DML, migration, grants, role changes, Data API configuration changes, or other Production writes were performed. This catalog snapshot is not a full live audit of all public tables/functions or PostgREST configuration.


## Live Supabase Security Advisor and SECURITY DEFINER review (2026-12-08)

Fresh Security Advisor snapshot observed at `2026-12-08T17:47:32.911Z`:

- 2 `anon_security_definer_function_executable` WARN findings: `public.get_admin_market_listings()` and `public.get_exchange_discovered_market_assets()`.
- 23 `authenticated_security_definer_function_executable` WARN findings.
- 17 `rls_enabled_no_policy` INFO findings (11 in `private`, 6 in `public`); RLS enabled with no policy is normally deny-by-default for client roles, but grants and trusted server access still need context-specific review.
- 1 Auth WARN: leaked-password protection disabled.

Read-only catalog verification confirms the two anon-callable functions are SECURITY DEFINER, owned by postgres, have an empty search_path, and are executable by anon/authenticated/service_role. Their bodies are stable SQL reads only:

- `get_admin_market_listings()` returns active admin market listing metadata and market price fields, using CoinGecko prices updated within two minutes; it does not read accounts, wallets, orders, credentials, or secrets.
- `get_exchange_discovered_market_assets()` returns recent (48-hour) active exchange observations for pending/ambiguous/unmatched symbols not already listed/enabled, plus recent market price data; it does not read accounts, wallets, orders, credentials, or secrets.

Disposition: these two functions expose market/discovery metadata publicly, not user financial records. Whether anonymous discovery is intended remains an owner/product decision. The 23 authenticated SECURITY DEFINER findings are not automatically vulnerabilities; each body must be checked for explicit owner/admin authorization and safe input handling. No ACL, function body, Auth setting, table policy, or Production object was changed. Do not blanket-revoke or change functions without owner approval and caller/cron dependency review. Leaked-password protection is an Auth configuration change and remains untouched pending explicit approval.


## Authenticated SECURITY DEFINER function body review — live Production (2026-12-08)

Reviewed the 23 `public` SECURITY DEFINER functions executable by `authenticated` from live `pg_get_functiondef` output, plus the private admin helper definitions and effective role privileges. This was read-only source/catalog review; no function was invoked and no data was changed.

### Authorization checks observed

- Admin mutation/review endpoints (market listing add/remove, pair enable/disable, market asset search/review, exchange sync report/request) gate through `auth.uid()` plus `private.is_super_admin()` or `private.is_current_user_super_admin()`.
- The helper `private.is_current_user_super_admin()` explicitly requires non-null `auth.uid()` and then checks `private.is_super_admin()`; the latter compares the current JWT user to `private.admin_users` with role `super_admin`. The helper definitions have empty search_path. Effective EXECUTE for `private.is_super_admin()` is false for anon/authenticated/service_role; `private.is_current_user_super_admin()` is executable by authenticated only.
- Order placement and demo-trade paths derive user identity from `auth.uid()`, check active account state, validate symbol/side/positive amounts, and scope financial reads/writes by the current user. Reservation retrieval filters by `auth.uid()` and caps the requested UUID array at 100.
- Account deactivation/reactivation operate only on the current user's profile; reactivation requires JWT `auth_time` within five minutes.
- Cancellation functions scope orders/conditional orders/reservations to the current user. The fee-rate helper returns enabled maker/taker configuration, not user financial records.

### Follow-up risks requiring tests or owner decision (not proven exploits)

1. `request_market_price_refresh()` is callable by any active authenticated account and invokes the privileged market refresh wrapper. It serializes a shared global control row and enforces a 30-second global cooldown. This is rate-limited, but it is still a user-triggerable privileged external refresh path; verify intended product access, provider quota impact, failure behavior, and whether the caller should be admin-only or have a stronger per-user/global queue policy. No change made.
2. `deactivate_my_account()` changes the profile to inactive and then releases/cancels outstanding orders/reservations in the same transaction, but this source review did not establish serialization against a trading RPC that passed its active-account check immediately before deactivation. Add a two-session race test for deactivate-vs-Market/Limit/conditional intake before relying on this as a hard stop. No change made.
3. Conditional and Stop-Limit cancellation paths acquire conditional/order/reservation locks in their own sequence. Compare against every worker/trigger lock sequence under two-session cancellation-vs-trigger/fill races; existing isolated tests for other order paths do not automatically prove these paths safe.
4. `get_demo_trading_fee_rate()` does not require a non-null `auth.uid()` inside its body, although effective execute is granted only to authenticated and it returns only enabled fee configuration. Confirm this exposure is intentional; it is not evidence of user-data disclosure.
5. The two anon-executable read-only market/discovery functions remain public metadata endpoints as described above; whether that is intended remains an owner decision.

### Overall disposition

No direct cross-user data disclosure or missing admin gate was established in the reviewed function bodies. This is not a full security certification: the race scenarios above remain untested, the 17 RLS-no-policy findings need per-table grant/usage context, and the dashboard Data API exposed-schema list remains unverified. Keep PR #77 Draft/unmerged and adapter dormant. No ACL, function, Auth setting, Production data, Cron, or order-engine change was made.


## Authenticated SECURITY DEFINER race characterization (2026-12-08)

Added a disposable PostgreSQL 17 CI characterization suite:
- `supabase/tests/auth_definer_race_characterization_setup.sql`
- `supabase/tests/auth_definer_race_characterization.sh`
- `.github/workflows/auth-definer-race-characterization.yml`

The suite covers three independent concurrency properties. First, it intentionally reproduces the observed deactivation race when an intake path reads `profiles.is_active` without locking the profile row, then contrasts that with a candidate profile-row serialization protocol. This is a characterization of the source-level gap, not an edit or invocation of the live Production function. Second, it verifies that a conditional trigger and cancellation competing for the same conditional/parent rows serialize so only one pending-to-terminal transition wins. Third, it verifies that concurrent refresh callers serialize on the shared control row and the second observes the 30-second global cooldown after the first commits.

CI run `48123325724` was observed initializing its PostgreSQL 17 service; no pass is claimed until the job completes. These fixtures are synthetic concurrency models, not source-faithful execution of the full Production RPCs. The deactivation finding remains a candidate race requiring a source-faithful two-session harness before any Production remediation. No Production code/data/ACL/Auth setting, Cron, worker, order engine, merge, or deployment was changed.
