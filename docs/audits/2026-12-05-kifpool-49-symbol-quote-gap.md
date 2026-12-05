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
