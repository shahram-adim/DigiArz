# Canonical pair admission and financial identity audit

Date: 2026-12-01  
Base: `main` at the time this branch was created  
Scope: source-only review; no database connection, migration, cron, worker, or financial-data operation was performed.

## Executive result

The existing system has meaningful **normal-path ticker collision guards**, so it would be inaccurate to say that every pair is currently admitted by an unguarded symbol-only path. However, those guards do not establish a database-wide canonical identity invariant. The financial and price paths still use the textual pair symbol as their lookup key, while the asset's durable identity is `crypto_assets.coingecko_id`.

This is a release blocker for admitting additional assets whose tickers collide with any existing catalog asset, or where the mapping between a pair symbol and its CoinGecko ID is not proven unique and stable.

## Source findings

### Existing safeguards

1. `admin_market_listings.coingecko_id` is a primary key.
2. `admin_market_listing_unique_ticker` rejects a curated listing if another curated asset has the same ticker, or if a different CoinGecko ID already owns the corresponding `demo_trading_pairs.pair_symbol`.
3. `admin_enable_market_pair(p_coingecko_id)`:
   - resolves the asset by CoinGecko ID;
   - validates active state, metadata age, volume, rank and ticker syntax;
   - checks an existing pair with the same `pair_symbol` belongs to the same CoinGecko ID;
   - requires a fresh positive CoinGecko price;
   - inserts/updates the pair and records an audit snapshot.
4. `admin_review_market_listings()` checks for an existing pair-symbol conflict before marking a curated asset eligible.
5. The exchange auto-listing trigger checks for other curated listings and conflicting pair symbols before adding a listing.

### Remaining structural gaps

1. The collision trigger is attached to `admin_market_listings`, not to all writes of `crypto_assets.symbol`. A later catalog symbol update is not shown to be covered by that trigger.
2. `demo_trading_pairs.pair_symbol` uniqueness protects the pair symbol, but the reviewed source does not establish a unique constraint on `base_coingecko_id` or a permanent invariant that the stored `pair_symbol` always equals the current catalog symbol plus quote asset.
3. The price table is keyed by `market_prices.symbol`; the reviewed activation and refresh code maps CoinGecko IDs to symbol strings before writing prices.
4. Market and Limit RPC entrypoints accept `p_symbol`, resolve an enabled pair by `pair_symbol`, and obtain prices by the same symbol. Orders and downstream workers also carry symbol text. This makes the correctness of ticker uniqueness and symbol stability part of the financial identity boundary.
5. The existing source does not demonstrate a completed canonical `pair_id` propagation from user RPC through price lookup, order/trade, reservation, worker, cancellation, conditional exits, and administrative disable.

These are structural/source findings, not proof that a currently enabled production pair is misrouted. A live-data audit is required to identify actual violations.

## Required invariant before admitting collision-prone assets

For every tradable pair:

- exactly one immutable pair identity exists;
- it references exactly one canonical base asset ID and one quote asset ID;
- its display/exchange symbol is metadata, not the primary financial identity;
- a market price is keyed by pair identity (or by a fully constrained equivalent that cannot alias another canonical pair);
- every order, trade, reservation, conditional order, stop-limit parent/child and worker operation preserves that pair identity;
- symbol changes are either prohibited while financial records exist or handled through an explicit audited alias/rename process;
- every writer, including admin activation and exchange auto-listing, enforces the same invariant transactionally.

Do not implement a partial `pair_id` only in the UI or only in order placement. The entire lifecycle must move together.

## Test plan for the isolated PostgreSQL 17 harness

The harness must use source-faithful table/function definitions and must not use Production credentials or real users.

| Scenario | Expected result |
|---|---|
| Two active catalog assets share one ticker; only one is curated | The second cannot become tradable or receive an aliased price |
| Two assets with the same ticker race to be curated | Exactly one succeeds; the other receives a deterministic conflict |
| Direct pair insert bypasses the admin RPC | Database invariant rejects duplicate canonical/ticker mapping |
| Existing pair's catalog symbol is changed | Change is rejected or goes through an explicit audited rename workflow |
| Same symbol is returned by two providers for different CoinGecko IDs | No price can be written to the wrong canonical pair |
| Market/Limit order submitted with stale or mismatched pair identity | Server rejects before any reservation or ledger write |
| Worker processes an order after symbol metadata changes | Worker continues against immutable pair identity, not a re-resolved ticker |
| Cancel, TP/SL, Stop-Limit child creation and admin disable | All target the same pair identity; no cross-pair cancellation or reserve release |
| Two workers and a cancellation race | Exactly one valid lifecycle transition; no duplicate fill/release |

The harness must also compare each tested function body and grants against the selected source migrations. Simplified fixtures that stub authentication, account-active checks, triggers or worker helpers are not acceptable evidence of production parity.

## Separate release blocker: migration history

The repository's `supabase/MIGRATION_RECONCILIATION.md` records applied versions without recoverable local SQL and timestamp mismatches. No canonical-pair migration may be prepared for deployment until the complete applied migration source set is recovered and replayed in a disposable PostgreSQL 17 environment. Do not use `supabase db push` or manually alter the migration ledger.

## Safety boundary

- No Production SQL was run in this audit.
- No schema, data, grants, RLS, RPC, Edge Function, cron or worker was changed.
- No pair or currency was inserted or activated.
- This report is documentation/test planning only; it does not authorize deployment.
