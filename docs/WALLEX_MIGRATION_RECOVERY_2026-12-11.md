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

## Repository archive integrity (Git blob IDs)

The following blob IDs were read back from the PR branch after archival. They identify the exact committed file contents in Git:

| File | Git blob SHA-1 |
|---|---|
| `supabase/migrations/20261206134632_wallex_quote_only_trade_status.sql` | `762025d83331e6ff36cd02b8918a606e9c9eae47` |
| `supabase/migrations/20261206171426_wallex_quote_only_trade_status_corrective.sql` | `0a2de9f38579981377cfcc0a6f0cd9f7e41fb6ed` |

These are Git object identifiers for the archived files, not hashes of the original workstation/CI artifacts and not an independent comparison against the raw Production statement bytes.

## Inventory reconciliation status

`docs/MIGRATION_SOURCE_INVENTORY.md` remains the historical 40-file repository inventory generated from an earlier `main` commit. It does not include these two newly archived files and is not authoritative for the Production-applied migration set. The two recovered files are supplemental ledger-derived archives on this PR branch; do not silently fold them into the historical inventory or infer that the remaining migration reconciliation is complete.


## Follow-up verification (2026-12-11)

- Recomputed Git's blob SHA-1 from each file read back from this branch. Both computed IDs match the IDs above exactly.
- The latest PR-head workflow run for commit `39402d12e6d03e056ff784c9b4e9d7d17533a728` completed successfully: run `48760724310`, job `exact-decimal`. Its 24 listed steps completed successfully.
- That workflow runs the repository's exact-decimal/browser and disposable-PostgreSQL regression suite. It does not compare either Wallex migration against an original workstation or deployment source file; its success is not evidence of source-file identity.
- The workflow run exposes no downloadable artifacts (artifact list empty).
- Git path-history queries for both archived migration filenames returned no commits. Repository code search for migration version `20261206134632` and commit search for the same version returned no results.
- The historical `docs/MIGRATION_SOURCE_INVENTORY.md` is still generated from main commit `f0f7ad7ae99be8033af25aa251e1eac48652865e` (2026-11-20), so it cannot establish original source provenance for these December files.

- Follow-up on the current PR head `2e733181d9cf0f3e74ce02ae9b59ce08657a10bd`: workflow run `48761641777` (run #4555, `Exact decimal tests`) completed successfully. Its single `exact-decimal` job and all 24 numbered test/rehearsal steps completed successfully. This workflow does not compare the archived Wallex SQL to an independent original source; no downloadable artifacts were published. Treat this as repository regression evidence only, not migration provenance evidence.

- Follow-up on commit `ea1dc18c9a08c2a1194552f142ee9bde80f853fe`: PR workflow run `48761973355` (run #4556, `Exact decimal tests`) completed successfully. The `exact-decimal` job and all 24 numbered test/rehearsal steps passed, including two-session Limit, TP-SL, Stop-Limit and Toman-history concurrency regressions. This remains regression evidence only; it does not independently establish original-source identity for either archived Wallex migration. No downloadable artifacts were produced by this workflow run.

**Conclusion:** the ledger-derived SQL and committed Git blobs are internally verified, but independent comparison with the original workstation/CI/deployment source remains unavailable from the inspected repository history and workflow artifacts. Keep the PR Draft and unmerged; do not replay SQL or alter Production migration history.


- Follow-up on current PR head `49f78a1c2e2b1ae6df73e7b7aaccd092dabb3d00`: PR workflow run `48764903253` (run #4557, `Exact decimal tests`) completed successfully. The `exact-decimal` job and all 24 numbered test/rehearsal steps passed, including two-session Limit, TP-SL, Stop-Limit and Toman-history concurrency regressions. No downloadable artifacts were produced. This is regression evidence only and does not establish independent original-source identity for either archived Wallex migration.


- Follow-up on PR head `a75723a8e8e1c7c8dd9ead446a50b4ab29293666`: workflow run `48765364255` (run #4558, `Exact decimal tests`) completed successfully. All 24 numbered test/rehearsal steps passed, including two-session Limit, TP-SL, Stop-Limit and Toman-history concurrency regressions. No downloadable artifacts were published. This confirms repository regression tests only; independent original-source identity for the two ledger-derived Wallex SQL files remains unverified.
