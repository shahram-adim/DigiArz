# Wallex quote-only market semantics (draft)

## Problem
Wallex can report an active TMN market with `stats.lastPrice = "-"`, zero 24-hour volume, and populated bid/ask. Those bid/ask values are order-book quotes, not executed trades. Replacing the last traded price with either quote or their midpoint would fabricate a traded price.

## Required semantics
- `price_toman` and `fetched_at` continue to mean the last executed trade price and its fetch time.
- `bid_toman` and `ask_toman` remain order-book quotes.
- `quote_fetched_at` tracks when the order-book quote was observed.
- `trade_status` is `last_trade_available` or `no_recent_trade`.
- `last_trade_at` tracks the last known executed trade timestamp.
- Quote-only refreshes must never advance `fetched_at` or overwrite `price_toman`.
- Price history remains trade-price history; quote-only observations must not be inserted as trades.

## Proposed rollout (not authorized or executed)
1. Review and approve the additive schema draft in `supabase/drafts/2026-12-06_wallex_quote_only_trade_status.sql`.
2. Add quote-only persistence as a separate, idempotent update path.
3. Expose trade status and quote timestamp to the UI; label no-trade markets and visually distinguish stale last-trade price from fresh bid/ask.
4. Add tests proving quote-only updates leave `price_toman`, `fetched_at`, and history unchanged.
5. Deploy only after explicit owner approval and a reviewed Production preflight.

## Safety
This document and SQL are design artifacts only. No migration was applied, no Production rows were changed, no Edge Function was deployed, and no Cron/order-engine behavior was changed.
