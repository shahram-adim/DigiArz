# Kifpool 49-symbol quote gap — live reconciliation (2026-12-05)

## Scope and method
Read-only reconciliation of the 49 Kifpool symbols previously identified as lacking a current Kifpool Toman quote. Compared them against all exchanges in `market_toman_prices`, the Kifpool active/matched catalog, and enabled `demo_trading_pairs`. Freshness threshold: 15 minutes.

## Current provider health
At the latest read-only snapshot (2026-12-05 17:35:03 UTC):
- Bit24: 172 rows, 172 fresh within 15 minutes.
- Kifpool: 1,073 rows, 1,073 fresh within 15 minutes.
- Nobitex: 226 rows, 226 fresh within 15 minutes.
- Wallex: 166 rows, 163 fresh within 15 minutes.
- Latest provider timestamp: 2026-12-05 17:35:03 UTC.

The four-provider refresh is active and current. This is not a global provider outage.

## Reconciliation of the 49 symbols
- All 49 still resolve to active/matched Kifpool catalog observations.
- Only 2/49 have any current Toman quote from another provider: USDT (Nobitex + Wallex) and XMR (Bit24 + Nobitex + Wallex).
- The other 47/49 have no current Toman quote in any of the four providers.
- Five symbols have enabled demo pairs: CPOOL, DAO, GSTOCK, KOMA, XMR. Of these, only XMR has a current Toman quote; the other four have a pair but no fresh Toman quote.
- Therefore, the missing 47 are not fixed by re-running the existing four-provider refresh, and enabling pairs would not create a price feed.

## Safe conclusion / next engineering action
Treat this as a source-coverage gap for those specific symbols, not a scheduler outage. Before implementing fallback pricing, define and test a canonical quote path (for example, a verified USD market price multiplied by a fresh, explicitly sourced USD/IRT rate) with exact-decimal arithmetic, freshness limits, provenance, and rejection of missing/ambiguous mappings. Do not synthesize prices from stale Kifpool payloads or symbol-only matches.

## Safety
All database operations for this report were SELECT-only. No quote, catalog, pair, order, balance, wallet, history, schema, permission, Auth, Edge Function, Cron, Worker, or Production state was changed. No migration, deploy, merge, or release was performed.

## Canonical USD fallback coverage check — 2026-12-05 (Production read-only)

- Rechecked the 47 Kifpool active/matched symbols that had no fresh Toman quote across the four existing providers. Joined each observation base_symbol directly to public.market_prices.symbol; only positive USD prices updated within the same 15-minute freshness window were eligible.
- Result: **47/47 had no matching fresh USD price row**; **0/47** qualified for a USD × fresh USD/IRT fallback. The query also found no stale positive USD row under that exact symbol join.
- This is a strict direct-symbol check, not a claim that no CoinGecko-ID or verified alias mapping could ever provide coverage. Such mappings must be separately validated for uniqueness, canonical pair identity, quote currency, and freshness before they can be used.
- Engineering decision: do not implement or enable a fallback for these 47 symbols from the current market_prices table. First identify a verified upstream USD quote source and explicit canonical mapping; otherwise keep these symbols unavailable for Toman pricing rather than fabricate values.
- Query was SELECT-only. No quote, asset, pair, order, balance, wallet, history, schema, permission, Auth, Edge Function, Cron, Worker, or Production state was changed.


## CoinGecko canonical-ID cross-check — 2026-12-05 (Production read-only)

- Cross-checked all 47 remaining Kifpool symbols by their recorded CoinGecko IDs against public.crypto_assets (joined by coingecko_id, not ticker text).
- Identity coverage: 47/47 have a CoinGecko ID and a matching catalog row.
- Freshness/eligibility: 0/47 have an active positive USD quote updated within 15 minutes; 0/47 have an active positive Toman quote updated within 15 minutes. All 47 matched catalog rows are stale under that freshness threshold.
- Conclusion: canonical identity is present, but the catalog prices are stale and cannot safely close the quote gap. Do not copy stale values or mark these assets price-ready/tradable based on identity alone. The next safe fix is to restore/verify the existing free catalog price refresh path and then re-evaluate freshness; no new paid API or Production write is authorized.
- This supplements the direct market_prices symbol check above; it does not establish that CoinGecko's upstream public API is currently reachable.


## Existing catalog refresh scheduler root-cause — 2026-12-05 (Production read-only)

- The existing free CoinGecko catalog jobs are present and active: refresh-crypto-assets runs every 10 minutes; refresh-crypto-assets-toman runs every 10 minutes; stale-request recovery runs every 5 minutes. Recent executions of all three reported succeeded.
- The private sync state currently reports scan_complete=true, next_page=69, and last_full_sync_at=2026-12-05 01:56:00 UTC; there are no pending private sync request rows.
- Inspection of the deployed refresh_crypto_assets() function shows that, after a completed scan, it starts a new CoinGecko page only when last_full_sync_at is NULL or older than 1 day. Thus the 10-minute Cron invocation does not mean the catalog prices are refreshed every 10 minutes; while scan_complete remains true, the catalog can age for nearly a day. This explains why all 47 CoinGecko rows fail a 15-minute freshness gate despite successful Cron runs.
- The Toman refresh function only recalculates price_toman from the existing current_price_usd and a fresh USD_IRT rate; it does not fetch new USD quotes. Therefore it cannot restore quote freshness by itself.
- This is a verified scheduler cadence/contract mismatch, not evidence that CoinGecko is unreachable. Proposed safe remediation belongs in a Draft-only code/test change: decouple incremental quote refresh cadence from the full catalog pagination scan, preserving request serialization, rate limits, stale-request recovery, and existing order Cron jobs. No Production function, Cron schedule, data, schema, or permission was changed.


## Source-of-truth boundary for scheduler remediation

- On 2026-12-05, the exact current Production definition of public.refresh_crypto_assets() was captured read-only using pg_catalog.pg_get_functiondef(); reported size: 8,885 bytes. The verbatim capture is preserved at supabase/drafts/2026-12-05_captured_live_refresh_crypto_assets.sql. That file is evidence only, explicitly not a migration, and must not be applied.
- The captured function confirms the cadence mismatch: it processes returned page responses, then if scan_complete is true it resets next_page to 1 only when last_full_sync_at is NULL or older than 1 day. Otherwise it does not issue another CoinGecko request. When a scan is incomplete and no requests are pending, it submits only the current next_page (250 items, 20-second HTTP timeout) under advisory transaction lock (20261108, 500). A full scan therefore traverses pages incrementally, but once complete the function deliberately waits up to one day before starting the next full pass.
- Each successful response upserts current_price_usd and optionally derives price_toman using a USD_IRT rate no older than 30 minutes. This is the catalog scan itself, not an independent 10-minute quote-refresh loop. The separate Toman refresh cannot create a new USD quote.
- The complete live body is now recoverable in the branch, but its original approved migration and migration-history provenance remain unresolved. Do not treat the captured draft as migration history or deploy it. Before any remediation proposal, characterize the captured function in disposable PostgreSQL and design a separate bounded quote-refresh path that preserves the advisory lock/request serialization, CoinGecko rate limits, stale-request recovery, error retry semantics, and existing 515-ID market-price cap.
- No Production function, Cron schedule, data, schema, permission, order, wallet, or balance was changed during this read-only capture and documentation update.


## Existing minute-level USD quote path and fallback eligibility — 2026-12-05 (Production read-only)

- Inspected the exact deployed `public.refresh_market_prices()` body (5,919 bytes). The existing `digiarz-market-price-refresh` Cron is active every minute. It serializes work with advisory try-lock `(742019,13)`, waits for prior tracked/in-flight HTTP requests, and fetches CoinGecko `/simple/price` with a 20-second timeout. Its CoinGecko ID set is the union of enabled demo-pair base IDs and active admin-listing IDs, capped at 515 IDs per request. It also polls existing KuCoin and Gate.io ticker endpoints. No new provider or paid API is needed for IDs already in that selected set.
- Reconciled the 47 Kifpool gap assets by exact CoinGecko ID against the deployed selection rules. The active admin-listing mapping selects 45/47; 21/47 have a positive mapped USD quote updated within 15 minutes. However, only 4/47 are actually enabled in `demo_trading_pairs` (CPOOL, DAO, GSTOCK, KOMA), and all four had fresh positive USD quotes at the snapshot. The other 17 fresh USD rows are admin-listing-only, not enabled demo pairs; they must not be labeled tradable or exposed through a public security-invoker fallback view. The remaining selected admin-listing IDs have no fresh mapped USD quote; 2/47 are not selected by the current 515-ID candidate set at all.
- Important compatibility gap: deployed `public.market_prices_with_toman` multiplies `market_prices.price * market_fx_rates.price_toman` but rounds the result to zero decimal places and does not itself enforce USD/FX freshness. The Draft exact-precision view preserves fractional numeric values, but its current draft also needs explicit positive-price and freshness predicates before it can be used as a tradability/price-readiness gate. Do not treat an unfiltered view row as a fresh quote.
- Safe next implementation candidate is therefore narrower than a new CoinGecko fetcher: an additive exact fallback view for enabled demo pairs only, requiring an unambiguous CoinGecko ID-to-pair mapping, positive USD price updated within 15 minutes, and non-stale USD_IRT updated within 30 minutes; multiply without integer rounding. Do not include admin-listing-only assets or expose the admin-only listing table through a public security-invoker view. Keep the existing 515-ID cap, one-minute market refresh, advisory lock, in-flight request back-pressure, KuCoin/Gate.io paths, and all order Cron jobs unchanged. The 2 excluded IDs require separate inclusion/curation review; do not infer pair identity from ticker text.
- All observations above came from SELECT/catalog reads. No Production function, view, Cron, data, schema, permissions, order, wallet, or balance was changed.
