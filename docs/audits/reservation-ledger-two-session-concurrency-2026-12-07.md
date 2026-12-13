# SQL reservation ledger concurrency — checkpoint 2026-12-07

## Verified CI baseline

Workflow [47784034465](https://github.com/shahram-adim/DigiArz/actions/runs/47784034465) completed successfully on the prior reservation-ledger fixture revision.

- JavaScript reservation ledger: 8 passed, 0 failed.
- Disposable PostgreSQL two-session duplicate-fill race: exactly one fill row persisted; the competing session returned idempotent duplicate.
- Two-session sell oversubscription race: exactly one 0.7-base fill accepted against a 1.0-base reservation; remaining reservation and cancellation release assertions passed.
- PostgreSQL service initialization and cleanup succeeded.

## Expanded race cases added after the verified run

The fixture now additionally tests:
- Two concurrent 100-USDT reservations against only 150 USDT available: exactly one order must reserve.
- Two concurrent close/cancel calls: the reservation must be released exactly once and wallet available balance restored exactly.

These expanded cases are committed on the PR branch, but no CI run for the latest revision was visible at checkpoint time. They are NOT marked as passed.

## Safety boundary

All SQL objects live under a disposable reservation_lab schema in a CI PostgreSQL service. No Supabase Production DDL/DML, migration, deployment, cron, worker, order-engine, or asset activation was performed. PR #82 remains Draft and unmerged.
