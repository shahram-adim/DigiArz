# Wallex quote-only market semantics (draft)

## Problem
Wallex can report an active TMN market with `stats.lastPrice = "-"`, zero 24-hour volume, and populated bid/ask. Those bid/ask values are order-book quotes, not executed trades. Replacing the last traded price with either quote or their midpoint would fabricate a traded price.

## Required semantics
- `price_toman` is the last reported executed-trade price; `fetched_at` is when DigiArz observed that price, not the exchange execution time.
- `bid_toman` and `ask_toman` remain order-book quotes.
- `quote_fetched_at` tracks when the order-book quote was observed.
- `trade_status` is `last_trade_available`, `no_recent_trade`, or `unknown`; the default for new rows is `unknown`. Existing status values are preserved until a fresh provider observation updates them.
- `last_trade_at` is populated only from an authoritative provider execution timestamp; it remains NULL when the provider does not supply one.
- Quote-only refreshes must never advance `fetched_at` or overwrite `price_toman`.
- Price history remains trade-price history; quote-only observations must not be inserted as trades.

## Implemented rollout
1. The corrective schema migration was approved and applied to Supabase Production as migration version `20261206171426` (`wallex_quote_only_trade_status_corrective`).
2. Quote-only persistence is implemented as a separate, idempotent update path.
3. The UI exposes trade status and the independent quote timestamp.
4. Regression tests cover quote-only updates, strict PATCH allowlisting, and exact-one-row update semantics.
5. The CHECK constraint intentionally remains `NOT VALID`; validation is a separate operation and has not been run.

## Production verification (2026-12-06)
- Production table contains 2,234 rows.
- All 2,234 `last_trade_at` values are now NULL; no timestamp equal to `fetched_at` remains in that column.
- The three-state CHECK constraint exists and is currently `NOT VALID`.
- `trade_status` default is `unknown`; existing status values were not rewritten.
- Migration history records both the earlier version `20261206134632` and the corrective follow-up `20261206171426`.

## Safety
No PR merge, app publish, Edge Function deployment, Cron/worker change, or order-engine change was performed. The PR remains Draft and unmerged. No price values, wallets, orders, trades, or history rows were deleted or rewritten by this migration; only the synthetic `last_trade_at = fetched_at` values were cleared.
