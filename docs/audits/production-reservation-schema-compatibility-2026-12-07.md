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

Production catalog inspection now establishes the financial table columns and the three core RPC bodies, but a faithful executable bootstrap still requires source-authoritative definitions for all dependent helpers, triggers, constraints, grants/roles, and the complete relevant lifecycle RPC set (including cancellation and conditional/Stop-Limit paths). Existing repository handoff notes also warn that simplified fixtures substitute helpers/triggers. Therefore no purported full-schema compatibility harness is added in this pass.

## Required next gate
1. Recover exact checked-in migration/source definitions for base tables, helper functions, triggers, constraints, policies, and lifecycle RPCs.
2. Build a disposable PostgreSQL bootstrap from those sources, recording every intentional stub; reject unexplained stubs.
3. Add structural parity assertions against the captured Production catalog contract.
4. Port the two-session duplicate-fill/reservation/oversell/cancel races to the real `orders` + `order_reservations` + `wallets` + `asset_balances` shape and assert ledger conservation.
5. Keep all tests offline/disposable. No Production writes, migrations, deployment, merge, cron changes, or asset activation without owner approval.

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
