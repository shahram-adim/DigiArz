# Production Canonical Pair Adapter Compatibility Audit — 2026-12-09

## Scope and method

Read-only catalog inspection of Supabase project `gfoaubfilhttnwjykaox` (PostgreSQL 17.11). No DDL, DML, migration, worker, cron, auth, permission, or configuration changes were made.

The inspection compared the canonical-pair schema/RPC prototypes against the live `public` catalog.

## Result: blocked — canonical schema is not deployed

None of the 12 canonical prototype tables were present in the live `public` schema:

- canonical_demo_pairs
- canonical_provider_asset_mappings
- canonical_market_quotes
- canonical_demo_wallets
- canonical_asset_balances
- canonical_demo_orders
- canonical_order_outbox
- canonical_order_reservations
- canonical_conditional_orders
- canonical_stop_limit_orders
- canonical_demo_trades
- canonical_demo_ledger_entries

None of the nine inspected canonical RPC names existed:

- get_my_demo_wallet_summary
- place_canonical_market_order
- place_canonical_limit_order
- cancel_canonical_limit_order
- place_canonical_conditional_exit
- place_canonical_stop_limit_order
- place_canonical_stop_limit_sell
- cancel_canonical_conditional_order
- cancel_canonical_stop_limit_order

## Live schema is a different, legacy contract

The live schema contains `demo_trading_pairs` (48 rows), keyed by `pair_symbol`, with `base_coingecko_id`, `quote_asset`, and `is_enabled`. It does not expose canonical `pair_id`.

The live `orders`, `order_reservations`, `conditional_orders`, `wallets`, `asset_balances`, and `trades` tables use legacy columns and contracts. In particular:

- `orders` is symbol-based and has no canonical `pair_id`.
- `order_reservations` stores `asset`, `reserved_amount`, `consumed_amount`, and `released_amount`, not the prototype's reserved-asset and pair linkage.
- `wallets` has `balance_usdt` and `balance_irr`; no `canonical_demo_wallets` exists.
- `asset_balances` is keyed by a text `asset`, not `coingecko_id`.

The live public RPC catalog instead contains legacy functions including `execute_demo_trade`, `place_limit_order`, `cancel_limit_order`, `place_conditional_exit_order`, `place_stop_limit_order`, and their processing functions. These do not satisfy the canonical adapter's function names or argument contract.

## Adapter decision

The isolated adapter must remain dormant and must not be wired into the live UI or order flow. Its canonical reads and writes cannot work against the current Production schema. Do not silently redirect its RPC calls to legacy symbol-based functions: that would bypass the canonical `pair_id` identity contract and require a separate security/accounting review.

## Required next gate

Before activation, obtain explicit approval for a separately scoped schema/RPC migration plan, reconcile every prototype object with the live schema, review function privileges/RLS/security-definer behavior, and independently test on a disposable environment. Worker settlement, fees, reservation sizing/release, and retry policy remain separately blocked by unresolved owner decisions.

## Change control

This audit is evidence only. No Production objects were changed. No migration was applied. No cron/order-engine or worker was touched. No merge or deployment was performed.
