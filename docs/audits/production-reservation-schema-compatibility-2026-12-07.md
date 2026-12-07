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
