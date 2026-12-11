# Reservation ledger lifecycle verification — 2026-12-07

## Isolated ledger tests

Workflow [47783672574](https://github.com/shahram-adim/DigiArz/actions/runs/47783672574) completed successfully:

- 8 tests passed, 0 failed.
- Buy quote reserve includes a fee buffer; partial-fill cancellation releases unused reserve.
- Sell base reserve; net quote proceeds after fee; unfilled base is released.
- Duplicate fill IDs are idempotent for the same order and rejected across different orders.
- Overfills and insufficient reservations fail without changing balances.
- Duplicate order IDs and insufficient initial balances are rejected.
- Late fills after close and repeated close are rejected/idempotent as appropriate.
- Fully filled buys release unused fee buffer and close as filled.
- Fully filled sells close as filled without restoring consumed base.

## Comprehensive isolated integration suite

Workflow [47783323618](https://github.com/shahram-adim/DigiArz/actions/runs/47783323618) completed successfully. All 26 substantive steps passed, including disposable PostgreSQL migration/rollback rehearsal, exact-decimal and Toman regressions, Market/Limit entrypoints, Stop-Limit and TP-SL lifecycles, two-session worker/cancel races, read-only venue preflight, and artifact upload.

This workflow uses disposable PostgreSQL and captured functions/fixtures. It does not apply schema changes or writes to Supabase Production.

## Remaining boundaries

The JavaScript reservation ledger is an offline reference simulator, not yet the production order ledger or a multi-process concurrency implementation. The successful two-session race tests apply to the existing isolated SQL lifecycle rehearsal, not proof that this new JS module is safe for concurrent production use. Before any integration, the SQL transaction design must enforce row-level locking/atomicity, unique fill identity, and wallet reservation invariants in disposable PostgreSQL.

PR #82 remains Draft and unmerged. No Production migration, deployment, cron/order-engine changes, or asset activation was performed.
