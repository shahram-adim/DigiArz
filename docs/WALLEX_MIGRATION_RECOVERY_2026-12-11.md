# Wallex migration source recovery — 2026-12-11

## Recovered records

- Supabase project: `gfoaubfilhttnwjykaox` (DigiArz, Production)
- Migration `20261206134632_wallex_quote_only_trade_status`: one statement array element was returned by a read-only query of `supabase_migrations.schema_migrations.statements` and archived as `supabase/migrations/20261206134632_wallex_quote_only_trade_status.sql`.
- Corrective migration `20261206171426_wallex_quote_only_trade_status_corrective`: one statement array element was returned by a separate read-only query and archived as `supabase/migrations/20261206171426_wallex_quote_only_trade_status_corrective.sql`.

The corrective statement sets the default status to `unknown`, expands the check constraint to include `unknown`, marks the constraint `NOT VALID`, and clears `last_trade_at` values equal to `fetched_at`.

## Provenance boundary

Both files are verbatim recoveries of the SQL statement arrays stored in the live Supabase migration ledger. This establishes the deployed ledger payloads, but does not independently prove byte-for-byte identity with original developer workstation files or CI artifacts. Preserve this provenance distinction.

## Safety

- Production inspection was read-only; no recovered SQL was executed.
- No schema, data, migration history, Cron, Worker, Auth, order engine, or Production setting was changed.
- Do not run `supabase db push`, replay either migration, or mark any migration applied based only on this archive.
- This branch and its Draft PR are archival proposals only; keep unmerged pending manifest/hash/provenance review.
