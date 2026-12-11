# Production reservation compatibility audit — 2026-12-07

## Scope and safety
Read-only catalog inspection of Supabase project `gfoaubfilhttnwjykaox` plus GitHub branch review. No row data was queried. No DDL, DML, migration, RPC invocation, cron change, deployment, merge, or order-engine change was performed.

## Verified Production schema (information_schema)
- `wallets`: UUID id/user_id, one row per user, `balance_usdt numeric NOT NULL DEFAULT 200`, `balance_irr numeric NOT NULL DEFAULT 1000000000`.
- `asset_balances`: UUID id, user_id, asset, `balance numeric NOT NULL DEFAULT 0`, timestamps.
- `orders`: UUID id/user_id, symbol, side, order_type, amount, nullable price, status, filled_amount default 0, remaining_amount; FK from reservations is composite (order id, user id).
- `order_reservations`: UUID id, order_id, user_id, asset, `reserved_amount numeric`, `released_amount numeric DEFAULT 0`, `consumed_amount numeric DEFAULT 0`, status default reserved, timestamps.
- `trades`: UUID id/user_id, symbol, side, amount, price, created_at, nullable order_id.
- `transactions`: UUID id/user_id, currency, amount, transaction_type, nullable description, created_at.
- `market_prices`: symbol, scalar numeric price, source, updated_at.
- `demo_trading_pairs`: pair_symbol, base_coingecko_id, quote_asset default USDT, is_enabled, timestamps.

## Verified RPC behavior from pg_get_functiondef
### execute_demo_trade(text,text,numeric,numeric)
- SECURITY DEFINER, empty search_path.
- Validates authenticated active user, enabled USDT pair, and market price no older than one minute.
- Reads `market_prices.price`; the caller-supplied `p_price` is not used.
- Locks the user's `wallets` row FOR UPDATE. For buys, computes available USDT by subtracting active reservations, debits wallet, credits `asset_balances`. For sells, locks the asset balance, subtracts active reservations, debits base and credits USDT.
- Writes market order, trade, and transaction rows.
- No venue, bid/ask, depth, provider snapshot, or fill provenance fields are present in this execution path.

### place_limit_order(text,text,numeric,numeric)
- SECURITY DEFINER, empty search_path.
- Locks the wallet row FOR UPDATE before reservation calculations.
- Buy reserves quote USDT plus maker fee; sell locks the base asset balance and reserves base quantity.
- Inserts `orders` and `order_reservations`; it does not bind the order to a venue/order book.

### process_limit_orders()
- SECURITY DEFINER, empty search_path; advisory transaction lock and `FOR UPDATE SKIP LOCKED` on pending/partially-filled limit orders.
- Uses the scalar `market_prices.price` refreshed within one minute; executes up to 25% of original order amount per cycle.
- Locks reservation and wallet; updates balances, order lifecycle, reservation consumed/released amounts, trades, and transactions.
- No venue-specific book/depth or captured execution provenance is used.

## Compatibility verdict
The current disposable reservation fixture `reservation_ledger_concurrency_setup.sql` is a purpose-built abstract model (`reservation_lab.wallets.available/reserved`, text order IDs, provider-fill IDs). It is **not schema-compatible** with Production's wallet/order/reservation model and must not be described as a Production RPC integration test.

Production catalog inspection established the financial table columns and core RPC bodies. A deliberately bounded **Production-shaped captured-RPC fixture** was subsequently added and exercised successfully (see the follow-up sections below). It is not a full-schema clone: RLS/policies/grants/role ownership and every dependent object are not represented. The abstract reservation_lab fixture remains a separate model and is not Production-compatible.

## Required next gate
1. Re-capture live Production RPC MD5s and compare with the 2026-11-26 captured bodies before any future change proposal.
2. Recover remaining authoritative definitions for policies, grants, role ownership, indexes, and dependent objects; add structural parity assertions.
3. Extend the harness to sell-side lifecycle and verify all conditional/Stop-Limit paths.
4. Keep all tests offline/disposable. No Production writes, migrations, deployment, merge, cron changes, or asset activation without owner approval.

## Current PR state
At the time of this report, PR #82 was open, Draft, and unmerged. This report is documentation only; the follow-up documentation commit does not trigger the reservation-test workflow.

## Follow-up: captured Production Limit RPC race rehearsal

### Implemented
- Added `supabase/tests/production_reservation_parity_setup.sql`: disposable schema uses the observed Production financial columns and constraints for `wallets`, `orders`, `order_reservations`, `asset_balances`, `profiles`, `demo_trading_pairs`, `crypto_assets`, `demo_trading_fees`, and `trades`; includes the live active-account helper and `private.guard_active_account_writes()` behavior captured by read-only catalog inspection.
- Installs the captured 2026-11-26 Production function bodies for `place_limit_order` and `cancel_limit_order` (their recorded function-definition MD5 values are embedded in the fixture).
- Added `supabase/tests/production_reservation_parity_races.sh` and integrated it into the existing PostgreSQL 17 reservation CI job.

### CI evidence
- Workflow run `47786306406`, job `146517271185`, completed **success**.
- Existing abstract lifecycle suite: 8/8 tests passed.
- New disposable schema installation: success.
- New two-session RPC race script: success; output: `Production-shaped actual RPC race assertions passed.`
- Expected losing requests were rejected: second concurrent placement with insufficient available USDT, and second concurrent cancellation after the order had already been cancelled.
- Assertions verified exactly one 700 USDT buy order, 700.700 USDT reservation (including 0.1% maker fee), and after a simulated partial fill of 100.1 reserved units, exactly 600.600 was released once; no reservation arithmetic violation remained.

### Evidence boundary / remaining limitations
This is a **Production-shaped, captured-RPC rehearsal**, not yet a full live-Production parity proof:
- RPC snapshots were captured 2026-11-26; live helper and trigger definitions were re-read 2026-12-07.
- The partial-fill state in this specific test is seeded directly to exercise the captured cancellation RPC; it does not execute the live `process_limit_orders()` worker.
- Full Production RLS/policies/grants/role ownership and every dependent table/index/trigger are not yet represented. The harness must not be described as a complete clone of Production or as proof of the current live worker's behavior.
- Next: add a source-snapshot test for the actual `process_limit_orders()` body with full supporting financial tables and constraints, then assert placement → worker partial fill → cancellation end-to-end. Capture current live RPC MD5s again before treating snapshots as current.
- No Production writes, RPC invocation, migration, deploy, merge, Cron/order-engine change, or asset activation occurred.

## Follow-up: complete captured placement → worker → cancellation lifecycle (2026-12-07)

### Implementation
- Extended disposable bootstrap with `market_prices` and `transactions`, then installed the captured Production `process_limit_orders()` function body (snapshot md5 `00ab429596fb99392666632967cde9c0`).
- Expanded `production_reservation_parity_races.sh` to execute the captured functions sequentially: `place_limit_order` → `process_limit_orders` → `cancel_limit_order`, and retain the two-session reservation and cancellation races.
- No Production RPC was invoked; all calls ran only against the PostgreSQL 17 CI service.

### Successful CI evidence
- Workflow run `47786860115`, job `146519099062`, completed **success**.
- Node lifecycle tests: 8 passed, 0 failed.
- Full captured-RPC lifecycle passed:
  - Place buy limit: 4 BTC at 100 USDT; reserve 400.400 USDT including 0.1% fee.
  - Captured worker at fixture market price 90 USDT executed one 1 BTC partial fill (25% of original order).
  - Wallet USDT after fill: 909.910; BTC credited: 1.000.
  - Reservation after fill: consumed 90.090, released 10.010, remaining status reserved.
  - Exactly one trade row and one matching transaction row were written.
  - Captured cancellation RPC then changed order to cancelled with 3 BTC remaining; final reservation totals: consumed 90.090 + released 310.310 = 400.400.
  - Wallet stayed 909.910 on cancellation; no duplicate debit/refund occurred.
- Concurrent reservation: exactly one of two 700 USDT requests succeeded; reservation 700.700.
- Concurrent cancellation: exactly one call succeeded; consumed 100.100 and released 600.600 exactly once.
- Final script output: `Production-shaped end-to-end placement -> worker partial fill -> cancellation, concurrent reservation, and concurrent cancellation assertions passed.`

### Evidence boundary
This proves the captured 2026-11-26 RPC snapshots work together in the current disposable schema and that the asserted lifecycle invariants hold in that fixture. It does **not** prove byte-for-byte parity with the current 2026-12-07 Production RPC bodies, complete RLS/grants/policies, or venue-bound execution. Before any future schema/RPC proposal, re-capture live function definitions and compare their MD5s. No Production writes, migration, deploy, merge, Cron/order-engine change, or asset activation occurred.

## Follow-up: live Stop-Limit trigger and parent/child lifecycle (2026-12-07)

### Scope
- Read live Production definitions of `place_stop_limit_order` and `process_stop_limit_orders` through catalog SELECT only; copied those definitions into the disposable PostgreSQL fixture.
- Added a minimal disposable `conditional_orders` table shape and used the already captured `place_limit_order`, `process_limit_orders`, and `cancel_limit_order` functions to exercise the triggered child order.
- The script asserts the complete chain: create Stop-Limit parent → trigger → create child limit and transfer reservation → worker partial fill → synchronize parent fill state → cancel child → synchronize parent cancellation and reservation totals.
- No Production function was invoked; all function execution occurred only in the PostgreSQL 17 CI database.

### CI evidence
- Workflow run `47788814711`, job `146525650521`, completed **success**.
- Node lifecycle tests: 8 passed, 0 failed.
- Production-shaped fixture installation succeeded.
- Full reservation/worker/cancel and Stop-Limit parent/child assertions both completed successfully.
- Stop-Limit fixture used a buy parent for 4 BTC, stop trigger 90, limit price 100, and market fixture price 95. The child worker filled 1 BTC at 95; after child cancellation, the parent was synchronized to cancelled with 1 BTC filled and 3 BTC remaining. Child reservation conservation asserted consumed 95.095 + released 305.305 = reserved 400.400; wallet USDT asserted 814.815.
- The workflow's successful completion is the evidence for all `set -e` shell assertions; expected negative-path errors in the concurrency tests are intentionally induced and do not indicate workflow failure.

### Evidence boundary
This is a Production-shaped disposable rehearsal, not proof of complete live schema parity, RLS/grants/policy parity, every Stop-Limit edge case, or venue-bound execution. The Stop-Limit table fixture is minimal and must be reconciled against the complete live catalog before any production change is proposed. No Production writes, RPC invocation, migration, deployment, merge, Cron/order-engine change, or asset activation occurred.


## Follow-up: live Production RPC fingerprint refresh (2026-12-07)

### Read-only capture
The Supabase project was confirmed `ACTIVE_HEALTHY` (PostgreSQL 17.11). A catalog-only `SELECT` queried `pg_proc` and computed `md5(pg_get_functiondef(oid))` for the six financial/conditional RPCs. No function was invoked and no data or schema was changed.

| Production RPC | Current identity arguments | Live definition MD5 | Fixture comparison |
|---|---|---|---|
| `place_limit_order` | `text,text,numeric,numeric` | `3eab167c47bf8ff2e1705b9f243380ec` | Exact match to captured fixture |
| `cancel_limit_order` | `uuid` | `69360684173b6aabebc5ff4e4de2eed9` | Exact match to captured fixture |
| `process_limit_orders` | no arguments | `00ab429596fb99392666632967cde9c0` | Exact match to captured fixture |
| `place_stop_limit_order` | `text,text,numeric,numeric,numeric` | `d6f4ff7478b83fbabbab519c7c711bcd` | Exact match to 2026-12-07 disposable fixture snapshot |
| `process_stop_limit_orders` | no arguments | `66357ab4a2247019f22a8b6ab6eac6fe` | Exact match to 2026-12-07 disposable fixture snapshot |
| `execute_demo_trade` | `text,text,numeric,numeric` | `4289e358b0c7293fc33f86c2511486d7` | Not included in the reservation fixture |

All six are in `public`, marked `SECURITY DEFINER`, and have an empty configured search_path. This fingerprint refresh confirms that the three 2026-11-26 captured limit RPC bodies still match the current live definitions, and the two Stop-Limit bodies match their 2026-12-07 snapshots. It does not prove complete schema/policy/grant parity or runtime venue-bound execution. `execute_demo_trade` remains outside this fixture and requires a separate isolated review if that path is in scope.

### Safety
Only catalog metadata and function definitions' MD5 fingerprints were read. No RPC invocation, user/financial row query, DDL/DML, migration, Production write, Cron/order-engine change, merge, or deployment occurred.


## Follow-up: live execute_demo_trade security and behavior audit (2026-12-07)

### Read-only findings
- Supabase project remained `ACTIVE_HEALTHY` on PostgreSQL 17.11.
- `public.execute_demo_trade(text,text,numeric,numeric)` is `SECURITY DEFINER`, uses an empty `search_path`, and has EXECUTE grants for `authenticated` and `service_role`; neither `anon` nor `PUBLIC` has effective EXECUTE.
- The function obtains the user exclusively from `auth.uid()`, rejects a null identity, checks `current_account_is_active()`, requires an enabled USDT pair, and requires a market-price row updated within one minute.
- It ignores the supplied `p_price` argument and uses the fresh `market_prices.price` value. This is consistent with server-priced market execution but makes the parameter misleading and should be resolved in a future reviewed code change.
- It locks the wallet row for update; buy-side available USDT subtracts active reservations. Sell-side locks the base-asset balance and subtracts active reservations before debit.
- It writes wallet/asset balances, an immediately filled market order, a trade, and a transaction.
- The dependent financial tables inspected (`wallets`, `asset_balances`, `order_reservations`, `orders`, `trades`, `transactions`) have RLS enabled, with user-scoped SELECT policies. The function owner is `postgres`, so SECURITY DEFINER execution bypasses those RLS policies inside the function.
- `orders`, `trades`, and `transactions` have BEFORE INSERT triggers calling `private.guard_active_account_writes()`; that SECURITY DEFINER trigger function checks `profiles.is_active` for `NEW.user_id` under `FOR SHARE` and rejects inactive/missing accounts.
- `current_account_is_active()` is SECURITY DEFINER and checks `profiles.id = auth.uid()`; `get_demo_trading_fee_rate()` is SECURITY DEFINER and only returns an enabled fee row for the requested quote asset/liquidity type.

### Assessment and remaining gates
- No anonymous execution grant was found for `execute_demo_trade`; no immediate unauthenticated invocation path was identified from function ACLs.
- Because this function executes as the table owner, its explicit identity checks and all write paths are security-critical; the current catalog review does not establish full policy/grant parity or prove that every dependent helper/table is safe under all role configurations.
- A disposable PostgreSQL 17 harness should now capture this exact function and its helpers, add role/ACL assertions, and test unauthenticated rejection, inactive-account rejection, disabled-pair rejection, stale/missing-price rejection, buy/sell reservation accounting, and concurrent same-wallet execution.
- The unused `p_price` parameter should be documented or removed only through a separately reviewed migration/code change; no live change is authorized by this audit.

### CI and safety
- On current PR head `bd2ce68e0a5857d412f626f15956c2cbe2819b94`, Offline Kifpool audit, Offline venue simulator, and Offline reservation ledger lifecycle workflows completed successfully. Exact-decimal workflow remained in progress; 18 of 30 steps had completed, with two-session Stop-Limit child execution/cancellation race testing running at last poll.
- Only catalog SELECTs and GitHub read/documentation operations were used. No Production RPC invocation, user/financial row query, DDL/DML, migration, Cron/order-engine change, merge, or deployment occurred.
