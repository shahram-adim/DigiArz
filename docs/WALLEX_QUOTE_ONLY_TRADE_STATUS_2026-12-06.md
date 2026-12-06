# Wallex quote-only market semantics (draft)

## Problem
Wallex can report an active TMN market with `stats.lastPrice = "-"`, zero 24-hour volume, and populated bid/ask. Those bid/ask values are order-book quotes, not executed trades. Replacing the last traded price with either quote or their midpoint would fabricate a traded price.

## Required semantics
- `price_toman` is the last reported executed-trade price; `fetched_at` is when DigiArz observed that price, not the exchange execution time.
- `bid_toman` and `ask_toman` remain order-book quotes.
- `quote_fetched_at` tracks when the order-book quote was observed.
- `trade_status` is `last_trade_available`, `no_recent_trade`, or `unknown`; pre-existing rows default to `unknown` until observed again.
- `last_trade_at` is populated only from an authoritative provider execution timestamp; it remains NULL when the provider does not supply one.
- Quote-only refreshes must never advance `fetched_at` or overwrite `price_toman`.
- Price history remains trade-price history; quote-only observations must not be inserted as trades.

## Proposed rollout (not authorized or executed)
1. Review and approve the additive schema draft in `supabase/drafts/2026-12-06_wallex_quote_only_trade_status.sql`; the CHECK constraint is added NOT VALID to avoid an immediate table scan.
2. Add quote-only persistence as a separate, idempotent update path.
3. Expose trade status and quote timestamp to the UI; label no-trade markets and visually distinguish stale last-trade price from fresh bid/ask.
4. Add tests proving quote-only updates leave `price_toman`, `fetched_at`, and history unchanged.
5. Validate the CHECK constraint separately after an approved low-impact preflight, then deploy only after explicit owner approval.

## Timestamp integrity
The current providers do not expose a verified execution timestamp in this adapter, so `last_trade_at` is intentionally left NULL. The refresh timestamp must never be copied into that field as a substitute.

## Safety
This document and SQL are design artifacts only. No migration was applied, no Production rows were changed, no Edge Function was deployed, and no Cron/order-engine behavior was changed.
## Production migration-history compatibility audit (2026-12-06)

A read-only Production catalog check found an existing migration-history row named `wallex_quote_only_trade_status` at version `20261206134632`, while no matching `20261206134632_*.sql` file is present in this PR branch. The live table already has the three columns, but its current `trade_status` CHECK still accepts only `last_trade_available` and `no_recent_trade`, and its column default is still `last_trade_available`. The migration in this PR uses a later version (`20261206180000`) as a corrective follow-up: it resets the default to `unknown`, replaces the old named CHECK with the three-value CHECK, and clears only `last_trade_at = fetched_at` rows. Production currently has 2,234 rows across Bit24 (172), Bitpin (597), Kifpool (1,073), Nobitex (226), and Wallex (166); all 2,234 timestamps match `fetched_at`, with zero distinct provider execution timestamps. This cleanup is therefore not Wallex-only: it removes the same fabricated observation timestamp from every exchange row. The follow-up migration remains unexecuted pending explicit owner approval.
