# Toman market history: 30-minute sampling draft

Status: Draft proposal only. This change is **not deployed** and must not be applied to Supabase Production without explicit owner approval.

## Why

The current RPC suppresses duplicate exchange/asset snapshots for six hours. The five-minute refresh therefore commonly reports `history_saved: 0`, even though current prices are refreshed successfully. This is expected deduplication, not a write failure.

## Proposed sampling policy

- Keep the existing five-minute provider refresh and all current-price / quote-only behavior unchanged.
- Change only the history de-duplication window from six hours to 30 minutes.
- Preserve the per-exchange/asset transaction advisory lock, validation, input de-duplication, and service_role-only execution.
- Never turn bid/ask-only Wallex observations into trade-history rows.
- Do not delete or rewrite existing history rows.

## Capacity impact

The recent live history inventory showed about 2,218 distinct exchange/asset pairs. A 30-minute maximum interval could produce up to 48 snapshots per pair per day: approximately 106,464 rows/day, or about 12 times the current six-hour cadence. This is an upper-bound estimate; failed providers and duplicate refreshes reduce it. Before production rollout, measure row size, index growth, query latency, and Free-plan database headroom. A retention/partitioning plan is a separate decision and is intentionally not included here.

## Acceptance tests

Run `supabase/tests/toman_market_history_30m.sh` against a disposable PostgreSQL database. It verifies:
- concurrent same-pair writers serialize and only one inserts;
- a repeat at 29 minutes is suppressed;
- a new snapshot just after 30 minutes is accepted;
- duplicate input keys collapse;
- SECURITY DEFINER owner and service_role-only ACL remain intact.

## Safety boundary

This PR is Draft-only. No migration is applied, no Edge Function is deployed, no Cron or order-engine job is changed, and no Production data is modified.
