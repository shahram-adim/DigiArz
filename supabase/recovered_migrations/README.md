# Recovered applied migration sources

**Evidence archive only — never replay these files.**

These 55 SQL files were recovered read-only on 2026-12-01 from the Production project's
`supabase_migrations.schema_migrations` table, using each row's `statements[1]`
payload. The archive covers all 55 applied ledger versions present in the snapshot.

Purpose:
- preserve the exact SQL statement text recorded for each applied migration;
- compare it with local `supabase/migrations/` files;
- support a reviewed, disposable-PostgreSQL migration reconciliation.

Safety:
- This directory is deliberately outside `supabase/migrations/`.
- Do not move these files into the live migration directory until every source,
  timestamp, dependency, and replay result has been reviewed.
- Do not run `supabase db push` as part of this archive recovery.
- The two local-only market-price refresh migrations remain unapplied and must not
  be replayed as-is because they can replace the newer live `refresh_market_prices()`
  definition and remove the 515-ID CoinGecko cap.
- Production migration history, schema, functions, cron jobs, orders, balances,
  and financial records were not changed during recovery.

The SQL bodies are treated as recovered data, not as instructions to execute.
