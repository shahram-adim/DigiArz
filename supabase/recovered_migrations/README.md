# Recovered applied migration sources

**Evidence archive only — never replay these files.**

The archive now covers 59 applied ledger versions present in the read-only Production ledger snapshot on 2026-12-04.

- The first 55 SQL files were recovered read-only on 2026-12-01 from the Production project's
  `supabase_migrations.schema_migrations` table, using each row's `statements[1]` payload.
- Four Toman migration source snapshots were added on 2026-12-04 from the PR #76 rollout branch:
  the atomic history writer, refresh lease, price-precision widening, and Vault-backed scheduler.
  The Production ledger records version/name but not SQL bytes, so exact deployed statement parity
  for these four snapshots is **unverified**; see each manifest entry's `source_note`.

Purpose:
- preserve the exact SQL statement text recorded for each applied migration;
- compare it with local `supabase/migrations/` files;
- support a reviewed, disposable-PostgreSQL migration reconciliation.

Safety:
- This directory is deliberately outside `supabase/migrations/`.
- Do not move these files into the live migration directory until every source,
  timestamp, dependency, and replay result has been reviewed.
- Do not run `supabase db push` as part of this archive recovery.
- The two local-only market-price refresh migrations are preserved under
  `local_only_not_applied/` and are intentionally excluded from the applied ledger.
  Do not replay them as-is: they can replace the newer live `refresh_market_prices()`
  definition and remove the 515-ID CoinGecko cap.
- Production migration history, schema, functions, cron jobs, orders, balances,
  and financial records were not changed during recovery.

The SQL bodies are treated as recovered data, not as instructions to execute.
