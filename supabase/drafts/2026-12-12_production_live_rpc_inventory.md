# 2026-12-12 Production live SECURITY DEFINER inventory — fresh catalog pass

Read-only query against Production project `gfoaubfilhttnwjykaox`. The query returned 23 public SECURITY DEFINER functions executable by authenticated and 2 of those also executable by anon. All 23 reported an empty function search_path configuration. No function call, grant, DDL, Auth setting, data, Cron, worker, or order-engine change was made.

## Current inventory (23 authenticated; 2 anon overlap)

### Admin-only family — 8
- `admin_add_market_listing(text)`
- `admin_disable_market_pair(text,text)`
- `admin_enable_market_pair(text)`
- `admin_exchange_asset_sync_report()`
- `admin_remove_market_listing(text)`
- `admin_request_exchange_asset_sync()`
- `admin_review_market_listings()`
- `admin_search_market_assets(text,integer)`

Catalog definitions show explicit `private.is_super_admin()` or `private.is_current_user_super_admin()` checks in these admin functions. The sync request wrapper calls `request_iran_exchange_asset_sync()` and `request_bit24_exchange_sync()` only after the super-admin helper. Runtime authorization with non-admin JWT has not been exercised.

### User financial / lifecycle family — 11
- `cancel_conditional_exit_order(uuid)`
- `cancel_limit_order(uuid)`
- `cancel_stop_limit_order(uuid)`
- `deactivate_my_account()`
- `execute_demo_trade(text,text,numeric,numeric)`
- `get_my_order_reservations(uuid[])`
- `place_conditional_exit_order(text,text,numeric,numeric)`
- `place_limit_order(text,text,numeric,numeric)`
- `place_stop_limit_order(text,text,numeric,numeric,numeric)`
- `reactivate_my_account()`
- `request_market_price_refresh()`

Source review confirms user identity is derived from `auth.uid()` in these paths. Order placement and demo execution require active account; cancel functions scope order/reservation to the caller. Two cancel functions do not check active status; that is intentional for cancellation/release behavior and should not be flagged alone. `get_my_order_reservations` filters reservations by caller ID. Reactivation requires recent authentication timestamp (5 minutes). Price refresh requires active profile and applies a 30-second request interval before calling the refresh routine.

### Read-only / configuration family — 4
- `current_account_is_active()`
- `get_admin_market_listings()` — anon + authenticated
- `get_demo_trading_fee_rate(text,text)`
- `get_exchange_discovered_market_assets()` — anon + authenticated

The two anon-callable catalog functions are explicitly consumed by the public market UI and are read-only. Fee-rate lookup returns configured fee values and validates liquidity type; it does not require a user identity. The active-account helper reads the caller's profile state.

## Important caveat

The inventory query is a live catalog/source review, not a runtime authorization test. It does not prove behavior for forged JWT claims, non-admin callers, cross-user IDs, concurrent account deactivation, or deployed Edge Function paths. The function definition text is reviewed selectively; no blanket permission changes are recommended.

## Remaining work
1. Run negative runtime tests for admin RPCs using an ordinary authenticated test identity and a super-admin test identity in an isolated project.
2. Run two-user ownership tests for order reservation reads and cancellation RPCs, including inactive-account cancellation semantics.
3. Inspect Auth leaked-password-protection setting via a supported Auth configuration endpoint; Security Advisor continues to report it disabled.
4. Continue investigating account-deactivation versus order-entry concurrency using real function bodies in isolated fixtures only.

PR stays Draft/open/unmerged. Production remains unchanged.
