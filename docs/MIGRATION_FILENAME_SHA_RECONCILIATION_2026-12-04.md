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


## Content comparison of the 18 same-filename pairs

All 18 archive/main pairs were fetched from their exact branch download URLs. The comparison used a deliberately conservative text normalization: remove full-line SQL comments and collapse whitespace. This is a screening heuristic, not a SQL parser or proof of semantic equivalence.

| Classification after this normalization | Count |
|---|---:|
| Normalized text matches | 14 |
| Normalized text still differs; manual SQL review required | 4 |
| Byte-identical files | 0 |

The 14 normalized matches are:
- `20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql`
- `20261113175312_allow_existing_pair_in_admin_asset_listing.sql`
- `20261113181827_add_stop_limit_order_engine.sql`
- `20261114143035_get_my_order_reservations_rpc.sql`
- `20261115130430_fetch_coin_gecko_market_price_overflow_ids.sql`
- `20261115140035_preserve_kifpool_exact_id_matches_in_unmatched_fallback.sql`
- `20261115142131_allow_verified_kifpool_legacy_name_aliases.sql`
- `20261115142357_allow_verified_kifpool_kishu_short_name_alias.sql`
- `20261115143450_allow_verified_kifpool_legacy_coin_id_transition.sql`
- `20261115143827_bound_stop_limit_invalid_reservation_retries.sql`
- `20261116195749_fix_iran_exchange_sync_gzip_responses.sql`
- `20261116195814_deduplicate_iran_exchange_sync_rows.sql`
- `20261116200009_auto_list_unmatched_iran_exchange_assets.sql`
- `20261116203709_limit_primary_coingecko_batch_to_515_ids.sql`

The four unresolved normalized-text differences are:
- `20261113162051_add_demo_take_profit_stop_loss_engine.sql`
- `20261113162130_lock_market_price_during_conditional_execution.sql`
- `20261115125926_expand_market_price_precision_for_micro_assets.sql`
- `20261115135818_prefer_kifpool_coingecko_id_with_exact_asset_name.sql`

These four are **not cleared** by this screening. They need line-level SQL review against the recovered ledger statements and dependency/behavior analysis before any replay or migration-history decision. In particular, preserve the already-recorded precision migration exception and the Kifpool substantive divergence for explicit review.

The 14 normalized matches are candidates for content-equivalence confirmation, not evidence that they were deployed exactly as archived. The archive is a recovered applied-ledger evidence set; current-main files are source-tree candidates. No migration was replayed, renamed, copied, or altered.


## Manual review of the four normalized-difference candidates

Read-only side-by-side review of the exact recovered-ledger SQL and current-main source files found:

1. **20261113162051 — conditional/TP-SL engine:** The visible differences are primarily statement formatting/line wrapping and the archive's provenance comments. The table columns, indexes, policies, and function bodies appear substantially aligned in the inspected sections. This is not yet a formal parser-based semantic equivalence result; keep as formatting-only candidate pending a full SQL AST or disposable replay comparison.
2. **20261113162130 — conditional execution price lock:** The function body appears identical in the line-level inspection; current main has a final semicolon where the recovered archive ends without one. This is a statement terminator difference, not evidence of changed function behavior.
3. **20261115125926 — micro-asset price precision:** A material migration-shape difference exists. The recovered applied statement explicitly uses `BEGIN;`, drops `public.market_prices_with_toman` without `IF EXISTS`, alters the numeric precision, recreates the view, grants access, and commits. Current main uses `DROP VIEW IF EXISTS` and does not wrap the same operations in the explicit transaction shown in the archive. Do not treat these as equivalent; review exact deployed order/transaction semantics and dependencies.
4. **20261115135818 — Kifpool exact CoinGecko matching:** This is a substantive function-body divergence, not formatting. The recovered applied statement includes additional matching/alias logic (including exact `nameId` + normalized asset-name matching and candidate-count handling) that is not present in the current-main copy shown by the comparison. Current main also has different/expanded ingestion handling in portions of the function. Do not replace either version or replay it without a dedicated behavior and dependency review.

### Updated classification

- 2 of the 4 earlier normalized-difference candidates now appear to be formatting/terminator-only candidates on manual inspection, but still need formal SQL equivalence validation.
- 2 are confirmed material migration-shape/function-body divergences: the micro-asset precision migration and Kifpool matching function.
- No SQL was executed. No files in `supabase/migrations/` or the recovered archive were changed. The recovered archive remains evidence-only, not a replay set.
- Required next work: obtain a full SQL-aware diff for the two material divergences, verify dependent views/functions/grants, and test both candidate histories only in disposable PostgreSQL 17 before any Production consideration.
