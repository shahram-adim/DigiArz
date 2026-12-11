# Wallex migration source recovery — 2026-12-11

## Recovered record

- Supabase project: `gfoaubfilhttnwjykaox` (DigiArz, Production)
- Migration version: `20261206134632`
- Migration name: `wallex_quote_only_trade_status`
- Recovery source: read-only query of `supabase_migrations.schema_migrations`, column `statements`.
- Result: one statement array element was returned and archived beside this report as `supabase/migrations/20261206134632_wallex_quote_only_trade_status.sql`.

## Follow-up corrective migration

The immediately subsequent ledger entry `20261206171426_wallex_quote_only_trade_status_corrective` was also read. It changes the default status to `unknown`, expands the check constraint to include `unknown`, marks the constraint `NOT VALID`, and clears `last_trade_at` values equal to `fetched_at`. Its source remains separately tracked; this recovery commit does not add or replay it.

## Provenance boundary

This file is a verbatim recovery of the SQL statement stored in the live Supabase migration ledger. It establishes the deployed ledger payload, but does not independently prove byte-for-byte identity with the original developer workstation file or CI artifact. Preserve this provenance distinction.

## Safety

- Read-only Production inspection only; no SQL was executed from the recovered statement.
- No schema, data, migration history, Cron, Worker, Auth, order engine, or Production setting was changed.
- Do not run `supabase db push`, replay this migration, or mark any migration applied based only on this archive.
- This branch and its Draft PR are an archival proposal only; keep unmerged pending manifest/hash/provenance review.
