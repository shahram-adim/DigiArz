# Migration filename and Git blob reconciliation — 2026-12-04

Status: repository metadata audit only. No SQL was executed and no Supabase state was accessed or changed.

## Inputs

- Evidence branch: `audit/56-asset-reconciliation-clean-2026-12-02`
- Evidence directory: `supabase/recovered_migrations/`
- Manifest: `supabase/recovered_migrations/ledger-manifest.json`
- Comparison branch: `main`
- Comparison directory: `supabase/migrations/`
- Method: GitHub Contents API directory listings with `per_page=100`; compare exact filenames and Git blob SHA values.

## Verified counts

| Check | Result |
|---|---:|
| Manifest entries | 59 |
| SQL files in recovered archive | 59 |
| Recovered SQL files represented in manifest | 59 / 59 |
| Non-SQL files in archive directory | 2 (README and manifest) |
| Current-main migration files | 40 |
| Exact filename overlap | 18 |
| Same filename, different Git blob SHA | 18 / 18 |
| Recovered SQL filenames absent from current main | 41 |
| Current-main migration filenames absent from recovered archive | 22 |

The archive directory contains 61 total entries: 59 SQL files plus README.md and ledger-manifest.json. All 59 SQL files have manifest entries; no manifest-listed SQL file was missing from the directory.

## Interpretation boundaries

1. A Git blob SHA mismatch proves the file bytes differ; it does not by itself prove a semantic SQL difference. Whitespace, comments, or formatting can change the blob.
2. A filename absent from the other directory is a naming/inventory discrepancy, not proof that the migration was or was not applied. The applied ledger version/name must be the anchor for classification.
3. The 41 recovered filenames absent from main must not be blindly copied into `supabase/migrations/`; they include historical version/name mappings and recovered ledger statements.
4. The 22 main-only migration files must not be replayed or declared unapplied without checking the authoritative applied ledger.
5. The four Toman source snapshots retain their separate provenance warning: their source branch correspondence is not proof of exact deployed SQL statement parity.

## Next safe audit step

Perform content-level normalized SQL comparisons for the 18 same-filename pairs and classify each as:
- byte-identical,
- formatting/comment-only difference after a documented normalization,
- substantive SQL difference,
- or not safely comparable.

Then separately map the 41 archive-only and 22 main-only names to the 59 applied ledger version/name records. Preserve all exceptions and do not rewrite migration files or migration history as part of this audit.

## Safety

This is a read-only Git repository metadata comparison. It did not contact Supabase, run migrations, alter the migration ledger, change production schema/data/permissions, or touch Cron, workers, order-engine, wallets, or user data. PR #77 remains Draft and unmerged.
