# Production venue schema/RPC parity audit — 2026-12-10

## Scope and safety

Read-only catalog inspection of Supabase project `gfoaubfilhttnwjykaox` (PostgreSQL 17.11.0.018, status ACTIVE_HEALTHY), plus review of the current PR #82 implementation boundary. Queries were catalog-only SELECTs against `pg_proc`, `pg_constraint`, and `information_schema.columns`.

No row data was selected. No RPC was invoked. No Supabase writes, migrations, grants, policy changes, Cron changes, order-engine changes, asset activation, deployment, or merge were performed.

PR #82 remains Open + Draft + Unmerged on `feat/kifpool-venue-readonly-preflight-2026-12-06`, reviewed head `552a9f3be22dd855ea2424d6df7995335b8aeb2a`.

## Fresh Production function fingerprints

| Function | Identity arguments | SECURITY DEFINER | Volatility | Definition MD5 |
|---|---|---:|---|---|
| `public.execute_demo_trade` | `p_symbol text, p_side text, p_amount numeric, p_price numeric` | yes | volatile | `4289e358b0c7293fc33f86c2511486d7` |
| `public.process_limit_orders` | none | yes | volatile | `00ab429596fb99392666632967cde9c0` |

Both functions set an empty `search_path` and use schema-qualified object references.

### Execution behavior confirmed from definitions

- `execute_demo_trade` derives its execution price from `public.market_prices.price` for the requested symbol, requiring `updated_at >= now() - interval '1 minute'`. The caller-supplied `p_price` is not used to determine the fill.
- `process_limit_orders` reads the same scalar `market_prices.price` feed and checks the limit condition against that scalar price. It processes at most 25% of original order amount per pass.
- Neither function reads a venue snapshot, bid/ask levels, provider event time, venue market symbol, venue rules, snapshot hash, VWAP, or depth.
- The market-trade function is a SECURITY DEFINER function. Any future replacement or wrapper requires a separate privilege/search-path review; this audit does not authorize changing it.

## Current schema facts relevant to venue provenance

### Existing canonical pair mapping

`public.demo_trading_pairs` currently has `pair_symbol` (primary key), `base_coingecko_id` (FK to `crypto_assets.coingecko_id`), `quote_asset`, `is_enabled`, and timestamps. Constraints enforce USDT quote, the existing compact `^[A-Z0-9]{2,15}USDT$` symbol format, and uniqueness of `base_coingecko_id`.

The inspected table has no provider ID, provider market symbol, chain/contract identity, quote asset canonical ID, venue rule version, or explicit pair-to-venue mapping.

### Price and financial records

- `market_prices`: primary key `symbol`; `price numeric(38,18)`, `source`, `updated_at`. No bid, ask, depth, provider event timestamp, venue market symbol, snapshot ID/hash, or applied rule fields.
- `orders`: `amount numeric(24,8)`, `price numeric(24,8)`, `filled_amount`, `remaining_amount`, symbol/side/type/status and user/order identifiers. Accounting checks enforce filled + remaining = amount and valid ranges.
- `trades`: `amount numeric(24,8)`, `price numeric(24,8)`, symbol/side/order/user identifiers. No provider, venue symbol, snapshot evidence/hash, provider event timestamp, per-fill index, or explicit fee/provenance columns were found.
- `order_reservations`: reserved/consumed/released amounts, asset, status, order/user identifiers. Existing checks enforce nonnegative amounts and consumed + released <= reserved.
- `wallets.balance_usdt` is `numeric(24,8)`; `asset_balances.balance` is `numeric(28,8)`.

The inspected Production schema therefore does not persist enough venue/book provenance to reconstruct why a specific execution was accepted or at what venue depth it was priced.

## Parity and readiness decision

**NOT READY for venue-backed order-engine integration.** This fresh catalog inspection confirms the previously documented blocker: Production order paths remain scalar-price based and the current tables cannot persist the venue snapshot/evidence needed for auditable fills.

The current isolated PR implementation is correctly separated from Production. Stage C disposable PostgreSQL tests validate a review-only ledger fixture; passing those tests does not close the Production schema/RPC gap.

## Required proposal before any future implementation

A separate, owner-reviewed proposal should specify, without applying it:

1. Stable canonical pair-to-venue identity, including chain/contract identity where relevant and exact provider market symbol.
2. Immutable order-time venue snapshot evidence: provider, event/observed timestamps, snapshot hash, bid/ask levels or deterministic evidence reference, and applied rule/policy versions.
3. Per-fill provenance and exact quantity/price/fee representation, with explicit precision and rounding policy compatible with current wallet/order scales.
4. Atomic validation, reservation, fill, release, cancellation, conditional-order handoff, idempotency, and concurrent execution behavior.
5. SECURITY DEFINER/search_path/EXECUTE-grant review for every proposed function boundary.
6. Offline PostgreSQL parity tests proving that failed gates do not mutate balances, orders, trades, or reservations.

Do not implement this proposal until separately approved. In particular, do not change `execute_demo_trade`, `process_limit_orders`, any Cron schedule, Production schema/RPC/grants, or asset activation as part of this audit.

## Final disposition

- Read-only Production catalog audit: complete.
- Venue snapshot consumed by current Production order functions: no.
- Venue provenance persisted by inspected Production tables: insufficient.
- Ready for Production integration: no.
- Production writes or RPC execution: none.
- PR #82 status: Open + Draft + Unmerged; no change made.
