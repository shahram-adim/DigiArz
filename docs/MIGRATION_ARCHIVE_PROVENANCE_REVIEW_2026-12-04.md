# Migration archive provenance review — 2026-12-04

## Finding: an existing evidence archive was located

A complete evidence archive is present on the Draft branch for PR #75:
- Branch: `audit/56-asset-reconciliation-clean-2026-12-02`
- Reviewed branch head: `7f221f5ba11d91dc944f257dd9f4c36616fb9fce`
- Archive: `supabase/recovered_migrations/`
- Manifest: `supabase/recovered_migrations/ledger-manifest.json`
- Integrity test: `tests/migration-archive-integrity.test.js`

The manifest declares 59 applied ledger versions. The integrity test checks the 59-file inventory, unique archive paths, exact manifest coverage, 14-digit version mapping, and each archived file's Git blob SHA-1 against the manifest. This proves archive/manifest byte integrity, not by itself the provenance of every SQL body.

## Provenance classification

| Group | Count | Evidence | Status |
|---|---:|---|---|
| Earlier applied migrations | 55 | README states SQL was copied read-only on 2026-12-01 from `supabase_migrations.schema_migrations.statements[1]` | Recovered from the applied ledger; authoritative statement text for comparison |
| Toman migrations added later | 4 | Source snapshots copied from PR #76 rollout branch | **Exact deployed statement parity unverified**; manifest entries explicitly carry this warning |
| Total archive | 59 | Manifest + integrity test | Evidence archive only; not a replay set |

The current mainline inventory previously reported 21 applied versions without same-named local SQL sources. The archive supplies ledger-derived SQL for the 17 earlier missing-source entries among the first 55. The four later Toman entries are present only as rollout-branch snapshots and must remain unverified until their exact deployed statement bodies are independently recovered or fingerprinted. **Their archived filename versions (20261203120000, 20261203121500, 20261204103000, 20261204110000) do not match the four applied ledger versions in the latest 2026-12-04 reconciliation (20261203213113, 20261203213116, 20261204085216, 20261204085510).** Treat this as a version-mapping discrepancy, not as an exact ledger match.

## Four Toman source snapshots — direct branch comparison

The four archived Toman SQL bodies were fetched from the PR #76 branch at head `015e5aa3abc4c487f8d298c7d12782a17bf9a949`. After removing full-line SQL comments and collapsing whitespace, each archived body matched its corresponding PR #76 migration body. This confirms the archive snapshots reflect that branch's source, but it does not prove that the branch body is byte-for-byte identical to what Production executed.

| Applied Production ledger version | Ledger name | Archived / PR #76 source filename version | Comparison |
|---|---|---|---|
| `20261203213113` | `add_atomic_toman_market_history_writer` | `20261203120000` | Normalized SQL body matches PR #76 |
| `20261203213116` | `add_atomic_toman_refresh_lease` | `20261203121500` | Normalized SQL body matches PR #76 |
| `20261204085216` | `widen_toman_price_precision_preserve_view` | `20261204103000` | Normalized SQL body matches PR #76 |
| `20261204085510` | `add_vault_backed_toman_refresh_scheduler` | `20261204110000` | Normalized SQL body matches PR #76 |

The version-prefix discrepancy remains unresolved. The Production migration ledger stores version/name, not the executed SQL bytes; therefore these four mappings remain **unverified against deployed statement text**. Do not repair the version mapping by renaming files or editing ledger rows.

## Timestamp and content reconciliation

- The archive contains the applied-version filenames for all 20 timestamp-mismatch mappings.
- `tests/migration-archive-integrity.test.js` verifies normalized SQL equivalence for 19 local candidates and explicitly expects the Kifpool mapping (`add_kifpool_to_scheduled_exchange_asset_sync`) to differ substantively. The recovered ledger copy, not the later local candidate, is the source to compare against the applied version.
- A same-timestamp mismatch is separately guarded: `20261115125926_expand_market_price_precision_for_micro_assets.sql` differs from its recovered ledger statement after normalization and remains an explicit content-review item.
- The two local-only files `20261116203000_add_kucoin_to_scheduled_market_price_refresh.sql` and `20261116203100_add_gateio_to_scheduled_market_price_refresh.sql` are explicitly excluded from the archive and confirmed not to be applied. Do not replay them; they can regress the live 515-ID CoinGecko cap.

## Safe next steps

1. Preserve `supabase/recovered_migrations/` as an evidence archive outside `supabase/migrations/`.
2. Reconcile the 17 ledger-derived missing sources and 19 normalized timestamp mappings against the current-main candidates using the archived applied statement text; retain the known Kifpool substantive divergence as a separate exception.
3. Independently inspect the same-timestamp precision migration and all other same-timestamp content differences; matching filenames are not proof of byte identity.
4. Recover or fingerprint the exact deployed SQL for the four Toman ledger versions. Until then, do not treat the PR #76 snapshots as exact applied sources.
5. Build a reviewed canonical migration inventory and rehearse it only in disposable PostgreSQL 17, including dependencies, functions, grants, RLS, views, and cron definitions.

## Safety boundary

This document records a repository-evidence discovery only. It does not copy archive SQL into the live migration directory, rename files, modify migration history, run `supabase db push`, or change Production schema/data/permissions/Cron/Workers/order-engine state. PR #77 remains Draft and must remain unmerged.
