# Raastin exchange-discovery adapter — draft

Date: 2026-12-02  
Status: parser and fixtures only; not wired to a live worker or Production.

## Verified public source

Raastin's official API reference documents the public market catalog:

- Method: `GET`
- Endpoint: `https://api.raastin.com/api/v1/market/symbols/`
- Documented row fields: `name` (market symbol), `asset` (traded asset), `base_asset` (quote/base currency in the provider's naming), and `enable` (market availability).
- The public sample does not expose a canonical project identifier, contract address, or verified asset name. It therefore cannot safely resolve same-ticker collisions by itself.
- The API reference states a general limit of 100 requests per minute.

Official source: https://docs.raastin.com/ (market symbols section).

## Implemented in this PR

- `src/exchange-discovery/raastin.js` normalizes a documented single-row response and common array/list wrappers.
- It validates that `name === asset + base_asset`, requires a boolean `enable`, deduplicates identical markets, and rejects conflicting duplicates or unknown response shapes.
- It preserves disabled markets as observations with `is_active=false`.
- It deliberately sets `asset_name=null`: ticker text is not a verified project identity. No CoinGecko ID is inferred and no asset is made tradable.
- Unit tests cover the documented fields, list wrappers, disabled markets, duplicate/conflicting rows, malformed symbols and fail-closed behavior.

## Not yet done / release gates

1. Capture and validate a real response fixture from the public endpoint before wiring the SQL request/processor.
2. Extend the live observation exchange constraint only in a separately reviewed migration; preserve current Cron cadence and existing worker behavior.
3. Reconcile Raastin tickers to canonical CoinGecko IDs using verified names/project identifiers, not ticker-only guesses. Ambiguous assets remain pending.
4. Add end-to-end PostgreSQL tests for request tracking, pagination/response shape, stale observations and source outages.
5. Keep Raastin out of canonical pair activation until quote ingestion, pair identity, wallet/reservation lifecycle and UI order paths are cut over atomically.

No Production data, schema, functions, grants, Cron, Auth, wallet, balance, order, reservation or asset activation was changed.
