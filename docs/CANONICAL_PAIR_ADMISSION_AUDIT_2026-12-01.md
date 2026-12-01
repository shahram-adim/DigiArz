# Canonical pair admission and financial identity audit

Date: 2026-12-01  
Base: `main` at the time this branch was created  
Scope: repository source review plus read-only inspection of the historical `DigiArz-Recovery-Test` PostgreSQL 17.11 snapshot and one synthetic transaction that was explicitly rolled back. No Production database was queried or changed.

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

1. The collision trigger is attached to `admin_market_listings`, not to all writes of `crypto_assets.symbol`. The recovered `refresh_crypto_assets()` function updates `symbol = EXCLUDED.symbol` on conflict, and the historical snapshot has no trigger on `crypto_assets`; later catalog symbol updates therefore bypass the listing trigger.
2. Correction from the recovered schema: `demo_trading_pairs` DOES have both a primary key on `pair_symbol` and a UNIQUE constraint on `base_coingecko_id`. The gap is different: no constraint enforces that `pair_symbol` remains equal to the current `crypto_assets.symbol || quote_asset` after a catalog symbol change.
3. The price table is keyed by `market_prices.symbol`; the refresh mapping combines enabled pairs `(pair_symbol, base_coingecko_id)` with curated listings `(upper(current_symbol)||'USDT', coingecko_id)`. If a listed asset's symbol changes to another listed asset's ticker, distinct CoinGecko IDs can map to the same price symbol. The upsert then targets the same `market_prices.symbol` row.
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


## 2026-12-01 — Historical recovery snapshot and rolled-back regression reproduction

### Evidence source and scope

- The isolated project `DigiArz-Recovery-Test` (`zrriqwyolcjhbappocuw`) was confirmed `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019. It is not Production.
- The handoff identifies its encrypted source artifact as backup workflow run `43848835281` (created 2026-11-16) and isolated restore drill `44298621534` (2026-11-18). This is a historical application-schema snapshot, not proof of the exact current Production schema.
- Catalog inspection of that snapshot confirms:
  - `crypto_assets` has a primary key on `coingecko_id`, a non-unique index on `lower(symbol)`, and no trigger attached to the table.
  - `demo_trading_pairs` has a primary key on `pair_symbol`, a UNIQUE constraint on `base_coingecko_id`, and a foreign key to `crypto_assets`.
  - `market_prices` has a primary key on `symbol`.
  - `refresh_crypto_assets()` updates `symbol = EXCLUDED.symbol` during `ON CONFLICT (coingecko_id) DO UPDATE`; the recovered INSERT SELECT does not deduplicate by symbol.
- This corrects the earlier uncertainty about uniqueness of `base_coingecko_id`: that constraint exists in the recovered snapshot. It does not prevent symbol drift or two catalog IDs from sharing one ticker.

### Synthetic PostgreSQL 17 transaction test

- A transaction inserted two synthetic assets with distinct IDs and symbols AAA / BBB, curated both while their symbols were unique, and created enabled pairs AAAUSDT / BBBUSDT.
- The test then changed the second asset's catalog symbol from BBB to AAA, matching the recovered `refresh_crypto_assets()` update behavior.
- The update succeeded; the existing pair for the second asset remained `BBBUSDT`, while the refresh mapping query produced **two distinct CoinGecko IDs for the same target `AAAUSDT`** (one from the enabled pair, one from the current curated listing).
- The test asserted that duplicate mapping and stale pair-symbol condition, then issued `ROLLBACK`. A follow-up query confirmed **zero synthetic rows remained**.
- This reproduces a structural failure mode in the historical snapshot. The test did not call the network-facing refresh worker and does not prove that Production currently contains such a row. Since the refresh loop has no deterministic ordering and upserts on `market_prices.symbol`, the duplicate mapping can make the final price for that symbol depend on loop order.

### Updated result and next action

- [x] Existing normal-path admission guards remain acknowledged.
- [x] Historical schema now confirms unique `base_coingecko_id`; earlier uncertainty is corrected.
- [x] Symbol-mutation / duplicate-price-target failure mode reproduced using synthetic rows in a rolled-back PostgreSQL 17 transaction.
- [ ] Still required: source-faithful regression coverage of provider response processing and the complete order / reservation / worker / cancel / conditional lifecycle. The current recovery snapshot can supply schema and historical function definitions, but it cannot reconstruct missing migration-ledger history.
- [ ] Next safe step: build a disposable PostgreSQL 17 test database from the recovered schema/function snapshot and add a focused regression test for symbol drift and duplicate price targets. Do not make a Production fix or pair activation from this evidence alone.
- [x] No Production SQL, migration, cron, function, grant, RLS, Edge Function, order, trade, reservation, wallet, balance, or market-data change was made.


## 2026-12-01 — CI success and financial identity impact review

### CI evidence

- GitHub Actions run [#2911 / 46661637395](https://github.com/shahram-adim/DigiArz/actions/runs/46661637395) completed with conclusion `success` on `9e69ca827af4132f048aabf45ed31d2c1b74c170`.
- All 51 job steps succeeded, including the new `Reproduce canonical pair symbol drift in disposable PostgreSQL 17` step, existing Market/Limit entrypoint integration, two-session Limit worker/cancel races, TP-SL and Stop-Limit execution/cancellation races, and atomic Toman history writer regression.
- This confirms the regression script and the workflow suite passed. It does not prove the recovered historical function set is identical to current Production, nor does it test an end-to-end live CoinGecko HTTP response.

### Additional source inspection of the historical recovery snapshot

- `refresh_crypto_assets()` consumes the CoinGecko markets page and executes `ON CONFLICT (coingecko_id) DO UPDATE SET symbol = EXCLUDED.symbol` without excluding curated or paired assets.
- `refresh_market_prices()` constructs a union of enabled pair mappings `(pair_symbol, base_coingecko_id)` and curated-listing mappings `(upper(crypto_assets.symbol)||'USDT', coingecko_id)`; it then upserts into `market_prices` using only `symbol` as the conflict key.
- The historical order APIs `place_limit_order`, `place_stop_limit_order`, and `place_conditional_exit_order` accept `p_symbol`, validate an enabled pair by `pair_symbol`, derive the base ledger asset by stripping `USDT`, and persist symbol text in `orders` / `conditional_orders`.
- The historical conditional worker reads market prices by `market_prices.symbol = conditional_orders.symbol`; child Limit execution and cancellation retain the same symbol-based lifecycle. `trades` and `orders` also persist symbol text; `order_reservations.asset` is a ticker string.
- The recovery snapshot confirms no canonical pair UUID is propagated through these order, trade, reservation, conditional-worker, and cancellation paths. This is a structural source-level observation for that snapshot, not proof of a live misrouted Production order.

### Safe remediation direction — design only, not applied

1. **Immediate ingestion guard:** catalog refresh must not rename `crypto_assets.symbol` for any asset already present in `admin_market_listings` or `demo_trading_pairs`. Continue refreshing price/volume/name metadata. Add a database-level guard for out-of-band symbol mutation, but ensure the ingestion upsert deliberately preserves the existing symbol first; a trigger that merely aborts a whole page on upstream ticker changes would cause avoidable sync retries.
2. **Price mapping invariant:** one canonical asset must resolve to exactly one enabled pair and one price key. Detect duplicate `(symbol, coingecko_id)` / duplicate symbol targets before writing; do not rely on loop order or last-write-wins upserts.
3. **Long-term financial identity:** introduce a stable pair identifier and propagate it through market price records, order placement, orders, trades, reservations, conditional orders, worker execution, child orders, cancellation, and admin disable. The base asset ledger identity must also become stable rather than deriving it from mutable ticker text. Keep symbols as display/provider aliases, not primary financial identity.
4. **Legacy open-order treatment:** never silently rewrite existing order or reservation symbols/assets. A controlled migration must reconcile open orders, partial fills, reservations, conditional parents/children, and cancellation ownership before any pair re-keying; otherwise freeze the old symbol mapping and block unsafe activation.

- Required next work remains a source-faithful disposable PostgreSQL regression using the recovered function bodies for the catalog upsert and price mapping, plus full order/reservation/worker/cancel/conditional assertions under the new stable-key design. Existing lifecycle tests in run #2911 passed, but they do not yet assert canonical identity continuity across a ticker rename.
- No remediation SQL has been applied. No Production change, Migration, db push, Cron/worker modification, pair activation, wallet/balance/order/trade/reservation write, or RLS/ACL/function permission change occurred.
