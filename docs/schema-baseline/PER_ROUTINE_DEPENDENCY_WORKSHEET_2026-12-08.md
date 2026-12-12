# Per-routine dependency worksheet — 2026-12-08

Scope: static inventory generated from the captured live function, trigger, policy and view snapshots. This worksheet is a review aid, not a complete PostgreSQL dependency graph or a replay script.

## Coverage comparison
- Captured routines: 56
- Candidate `CREATE OR REPLACE FUNCTION` declarations detected: 56 (text scan; overloads may share names)
- Captured schema/name pairs with no candidate declaration detected: none
- Candidate scan compares schema/name only; it does not prove signature, body, owner, ACL, config, or semantic equivalence.

## Routine inventory
| Captured signature | Language | Security | Config | Trigger attachments | Policy references | Dynamic SQL marker | Unqualified PERFORM/CALL names |
|---|---|---|---|---|---|---|---|
| `public.new_user_setup()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.refresh_crypto_assets()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.refresh_crypto_assets_toman()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_list_users()` | sql | INVOKER | `search_path=""` | — | — | not detected | — |
| `public.get_crypto_assets(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_sort text DEFAULT 'rank'::text)` | sql | INVOKER | `search_path=""` | — | — | not detected | — |
| `public.get_crypto_market(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_sort text DEFAULT 'rank'::text, p_trade_only boolean DEFAULT false)` | sql | INVOKER | `search_path=""` | — | — | not detected | — |
| `public.execute_demo_trade(p_symbol text, p_side text, p_amount numeric, p_price numeric)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.process_conditional_orders()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.cancel_conditional_exit_order(p_order_id uuid)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.get_my_order_reservations(p_order_ids uuid[])` | sql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.process_limit_orders()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.cancel_limit_order(p_order_id uuid)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.place_limit_order(p_symbol text, p_side text, p_amount numeric, p_limit_price numeric)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `private.guard_active_account_writes()` | plpgsql | DEFINER | `search_path=""` | `public.orders.guard_active_account_orders`<br>`public.trades.guard_active_account_trades`<br>`public.transactions.guard_active_account_transactions` | — | not detected | — |
| `public.current_account_is_active()` | sql | DEFINER | `search_path=""` | — | `public.asset_balances:Users can view own asset balances`<br>`public.orders:View own orders`<br>`public.trades:View own trades`<br>`public.transactions:View own transactions`<br>`public.wallets:View own wallet`<br>`public.coin_reviews:Users can create own coin reviews`<br>`public.coin_reviews:Users can update own coin reviews`<br>`public.coin_review_reports:Users can report coin reviews` | not detected | — |
| `public.reactivate_my_account()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.place_conditional_exit_order(p_symbol text, p_order_kind text, p_amount numeric, p_trigger_price numeric)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.get_demo_trading_fee_rate(p_quote_asset text, p_liquidity_type text)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `private.is_super_admin()` | sql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.deactivate_my_account()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.get_admin_market_listings()` | sql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.is_current_user_super_admin()` | sql | INVOKER | `search_path=""` | — | — | not detected | — |
| `public.admin_remove_market_listing(p_coingecko_id text)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `private.is_current_user_super_admin()` | sql | DEFINER | `search_path=""` | — | — | not detected | — |
| `private.admin_list_users()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_adjust_wallet(p_user_id uuid, p_currency text, p_direction text, p_amount numeric, p_reason text)` | sql | INVOKER | `search_path=""` | — | — | not detected | — |
| `private.admin_adjust_wallet(p_user_id uuid, p_currency text, p_direction text, p_amount numeric, p_reason text)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.recover_stale_crypto_assets_sync()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_review_market_listings()` | sql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_enable_market_pair(p_coingecko_id text)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_disable_market_pair(p_coingecko_id text, p_reason text DEFAULT NULL::text)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `private.enforce_unique_admin_market_listing_symbol()` | plpgsql | DEFINER | `search_path=""` | `public.admin_market_listings.admin_market_listing_unique_ticker` | — | not detected | — |
| `public.request_market_price_refresh()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.claim_admin_asset_refresh(p_coingecko_id text, p_admin_user_id uuid)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_search_market_assets(p_search text, p_limit integer DEFAULT 20)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_add_market_listing(p_coingecko_id text)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.place_stop_limit_order(p_symbol text, p_side text, p_amount numeric, p_stop_price numeric, p_limit_price numeric)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.cancel_stop_limit_order(p_order_id uuid)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.process_stop_limit_orders()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.request_iran_exchange_asset_sync()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.request_bit24_exchange_sync()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.process_iran_exchange_asset_sync()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_exchange_asset_sync_report()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.admin_request_exchange_asset_sync()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.process_bit24_exchange_sync()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `private.auto_list_verified_exchange_asset()` | plpgsql | DEFINER | `search_path=""` | `public.exchange_asset_observations.trg_auto_list_verified_exchange_asset` | — | not detected | — |
| `private.try_parse_jsonb(p_content text)` | plpgsql | INVOKER | `search_path=""` | — | — | not detected | — |
| `private.request_market_price_overflow()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.get_exchange_discovered_market_assets()` | sql | DEFINER | `search_path=""` | — | — | not detected | — |
| `private.auto_activate_verified_exchange_pairs()` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.refresh_market_prices()` | plpgsql | DEFINER | `search_path=pg_catalog` | — | — | not detected | — |
| `public.refresh_market_fx_rate()` | plpgsql | DEFINER | `search_path=pg_catalog` | — | — | not detected | — |
| `public.record_toman_market_price_history(p_rows jsonb, p_recorded_at timestamp with time zone)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.try_acquire_toman_market_refresh_lease(p_lease_token uuid, p_lease_seconds integer DEFAULT 120)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.release_toman_market_refresh_lease(p_lease_token uuid)` | plpgsql | DEFINER | `search_path=""` | — | — | not detected | — |
| `public.is_toman_refresh_scheduler_token_valid(p_token text)` | sql | DEFINER | `search_path=""` | — | — | not detected | — |

## Trigger-to-routine bindings
- `public.orders.guard_active_account_orders` → `private.guard_active_account_writes()`
- `public.trades.guard_active_account_trades` → `private.guard_active_account_writes()`
- `public.transactions.guard_active_account_transactions` → `private.guard_active_account_writes()`
- `public.admin_market_listings.admin_market_listing_unique_ticker` → `private.enforce_unique_admin_market_listing_symbol()`
- `public.exchange_asset_observations.trg_auto_list_verified_exchange_asset` → `private.auto_list_verified_exchange_asset()`

## Policy expressions with schema-qualified application routine tokens
- `public.profiles:View own profile`: no schema-qualified routine token detected
- `public.market_prices:Authenticated users can view market prices`: no schema-qualified routine token detected
- `public.market_fx_rates:Allow public read FX rates`: no schema-qualified routine token detected
- `public.market_toman_prices:Authenticated users can read Toman market prices`: no schema-qualified routine token detected
- `public.market_toman_price_history:Authenticated users can read Toman market history`: no schema-qualified routine token detected
- `public.crypto_assets:crypto_assets_public_read`: no schema-qualified routine token detected
- `public.order_reservations:Users can view own order reservations`: no schema-qualified routine token detected
- `public.market_prices:market_prices_anon_public_read`: no schema-qualified routine token detected
- `public.demo_trading_pairs:demo_trading_pairs_public_read`: no schema-qualified routine token detected
- `public.asset_balances:Users can view own asset balances`: no schema-qualified routine token detected
- `public.orders:View own orders`: no schema-qualified routine token detected
- `public.trades:View own trades`: no schema-qualified routine token detected
- `public.transactions:View own transactions`: no schema-qualified routine token detected
- `public.wallets:View own wallet`: no schema-qualified routine token detected
- `public.coin_reviews:Public can read coin reviews`: no schema-qualified routine token detected
- `public.coin_reviews:Users can create own coin reviews`: no schema-qualified routine token detected
- `public.coin_reviews:Users can update own coin reviews`: no schema-qualified routine token detected
- `public.coin_reviews:Users can delete own coin reviews`: no schema-qualified routine token detected
- `public.coin_review_reports:Users can report coin reviews`: no schema-qualified routine token detected
- `public.conditional_orders:conditional_orders_select_own`: no schema-qualified routine token detected
- `public.admin_market_listings:admin_market_listings_public_read`: no schema-qualified routine token detected

## Views and captured external namespaces
- View `public.market_prices_with_toman`: `SELECT p.symbol, p.price AS price_usd, round(p.price * fx.price_toman, 0) AS price_toman, fx.price_toman AS usd_rate_toman, p.source, p.updated_at, fx.updated_at AS fx_updated_at, fx.is_stale AS fx_is_stale FROM market_prices p CROSS JOIN market_fx_rates fx WHERE fx.symbol = 'USD_IRT'::text;`
- View `public.market_toman_performance`: `WITH latest AS ( SELECT DISTINCT ON (p.exchange, p.asset_symbol) p.exchange, p.asset_symbol, p.price_toman, p.bid_toman, p.ask_toman, p.high_24h_toman, p.low_24h_toman, p.change_24h_pct, p.volume_24h_toman, p.fetched_at, p.asset_name_fa, p.asset_name_en FROM market_toman_prices p WHERE p.quote_currency = 'TOMAN'::text ORDER BY p.exchange, p.asset_symbol, p.fetched_at DESC ) SELECT l.exchange, l.asset_symbol, l.price_toman, l.bid_toman, l.ask_toman, l.high_24h_toman, l.low_24h_toman, l.change_24h_pct, l.volume_24h_toman, l.fetched_at, CASE WHEN l.exchange = 'iran_market'::text AND l.fetched_at >= (now() - '00:45:00'::interval) THEN false WHEN l.exchange <> 'iran_market'::text AND l.fetched_at`

External namespace tokens found in routine bodies are recorded per routine above. Token presence is not proof of successful resolution. Dynamic SQL, unqualified SQL function calls, trigger chains, policy execution paths, extension internals and provider worker behavior require manual/runtime validation.

## Review flags
- SECURITY DEFINER routines: 50; individually review owner, search_path, grants and reachable untrusted input before replay.
- Routines containing a simple dynamic-SQL marker (`EXECUTE` or `format(`): 0; inspect source manually.
- Unqualified `PERFORM`/`CALL` targets detected: 0 routines; names require resolution against full signatures and scope.
- The snapshot's six Supabase-owned event triggers are platform-managed and excluded from replay.

No Production statements were run. No migrations, roles, grants, Auth, Cron, Worker or order-engine settings were changed. No merge or deploy.
