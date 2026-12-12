# Migration source reconciliation — 2026-12-09

> **Current authoritative classification (2026-12-09 row-by-row reconciliation):** 61 applied versions total; 55 SQL bodies recovered directly from Production ledger payloads and archived with manifest integrity checks; 4 Toman snapshots and 1 Wallex corrective copy have unverified deployed-byte parity/provenance; 1 first Wallex migration source (`20261206134632`) remains missing. Thus 60/61 have a candidate body/copy, but only 55 are direct ledger-payload recoveries. **Replay remains BLOCKED.**
>
> **Reading note:** The earlier sections below headed “Count reconciliation”, “Applied ledger versions with no exact-version SQL file”, and “Candidate timestamp-renamed counterparts” preserve an earlier comparison against the 40-file active migration directory. Their “43 missing” count is an exact-filename gap against that directory, **not** the number of unrecovered SQL bodies. Use the later “Row-by-row 61-version source reconciliation” section and its six-later-rows table for current source status. Do not infer deployed-byte parity from archive integrity or filename similarity.


## Status

**BLOCKED — no authoritative, complete 61-row ledger export or original deployment bundle is present in this repository.** This report reconciles the captured counts and the current repository tree without inventing SQL source or treating similar filenames as equivalent.

Evidence checked on branch `audit/new-user-wallet-seed-toman-2026-12-08`:
- `docs/SCHEMA_BASELINE_RECONSTRUCTION_GATE_2026-12-08.md`: captured Production ledger count 61, local SQL count 40, exact version-prefix matches 18, missing exact-version source 43, local files absent from ledger 22; first missing applied source is `20261113153808_approved_wallet_defaults_fees_and_coin_reviews.sql`.
- `supabase/MIGRATION_RECONCILIATION.md`: older 2026-11-17 snapshot with 52 ledger entries; it is stale and must not be used as the current 61-row ledger.
- `docs/MIGRATION_SOURCE_INVENTORY.md` and `docs/DATABASE_BACKUP_RECOVERY.md`: the encrypted application-schema backup excludes `supabase_migrations.schema_migrations`; it cannot provide the authoritative ledger or original migration history.
- Current `supabase/migrations/` branch tree: 40 SQL files.

## Count reconciliation

| Category | Count | Interpretation |
|---|---:|---|
| Captured Production ledger rows | 61 | Count stated in the 2026-12-08 read-only baseline; raw complete export is not committed here |
| Exact local filename-prefix matches | 18 | Version-prefix matches only; not a full source-integrity proof |
| Applied versions without exact-version local SQL | 43 | Listed below; original source not recovered in this repository snapshot |
| Local SQL files absent from captured ledger | 22 | Listed below; do not replay without a reviewed disposition |

The counts are internally consistent: 18 + 43 = 61; 18 + 22 = 40.

## Applied ledger versions with no exact-version SQL file

| Applied version | Applied name | Source status |
|---|---|---|
| `20261113153808` | `approved_wallet_defaults_fees_and_coin_reviews` | Missing exact-version source |
| `20261113154323` | `assign_confirmed_super_admin` | Missing exact-version source |
| `20261113154736` | `secure_admin_wallet_management` | Missing exact-version source |
| `20261113154750` | `add_admin_role_probe` | Missing exact-version source |
| `20261113154844` | `use_toman_units_in_admin_credit_ui` | Missing exact-version source |
| `20261113154926` | `move_admin_privilege_logic_to_private_schema` | Missing exact-version source |
| `20261113162154` | `record_conditional_reservation_consumption` | Candidate suffix counterpart: `20261113162202_record_conditional_reservation_consumption.sql` (timestamp differs; content equivalence unverified) |
| `20261113162233` | `index_conditional_execution_order_reference` | Candidate suffix counterpart: `20261113162244_index_conditional_execution_order_reference.sql` (timestamp differs; content equivalence unverified) |
| `20261113163743` | `recover_stalled_crypto_asset_sync` | Candidate suffix counterpart: `20261113170000_recover_stalled_crypto_asset_sync.sql` (timestamp differs; content equivalence unverified) |
| `20261113163947` | `add_admin_curated_market_assets` | Candidate suffix counterpart: `20261113171000_add_admin_curated_market_assets.sql` (timestamp differs; content equivalence unverified) |
| `20261113164521` | `harden_admin_market_listing_access` | Candidate suffix counterpart: `20261113172000_harden_admin_market_listing_access.sql` (timestamp differs; content equivalence unverified) |
| `20261113165725` | `add_admin_pair_activation_engine` | Candidate suffix counterpart: `20261113180000_add_admin_pair_activation_engine.sql` (timestamp differs; content equivalence unverified) |
| `20261113165747` | `fix_market_price_decimal_parser` | Candidate suffix counterpart: `20261113180500_fix_market_price_decimal_parser.sql` (timestamp differs; content equivalence unverified) |
| `20261113165806` | `show_live_prices_for_curated_assets` | Candidate suffix counterpart: `20261113181000_show_live_prices_for_curated_assets.sql` (timestamp differs; content equivalence unverified) |
| `20261113170056` | `rate_limit_manual_market_refresh` | Candidate suffix counterpart: `20261113182000_rate_limit_manual_market_refresh.sql` (timestamp differs; content equivalence unverified) |
| `20261113170216` | `index_market_pair_admin_audit` | Candidate suffix counterpart: `20261113183000_index_market_pair_admin_audit.sql` (timestamp differs; content equivalence unverified) |
| `20261113170328` | `prevent_curated_ticker_collisions` | Candidate suffix counterpart: `20261113184000_prevent_curated_ticker_collisions.sql` (timestamp differs; content equivalence unverified) |
| `20261113173506` | `admin_on_demand_crypto_asset_refresh` | Candidate suffix counterpart: `20261113190000_admin_on_demand_crypto_asset_refresh.sql` (timestamp differs; content equivalence unverified) |
| `20261115101709` | `create_exchange_asset_observations` | Missing exact-version source |
| `20261115102729` | `schedule_iran_exchange_asset_sync` | Missing exact-version source |
| `20261115102927` | `fix_exchange_sync_response_json_cast` | Missing exact-version source |
| `20261115103227` | `auto_list_verified_exchange_assets` | Missing exact-version source |
| `20261115103507` | `schedule_bit24_exchange_asset_sync` | Missing exact-version source |
| `20261115105721` | `admin_exchange_asset_sync_monitoring` | Missing exact-version source |
| `20261115105956` | `restrict_exchange_sync_worker_execution` | Missing exact-version source |
| `20261115134357` | `add_kifpool_to_scheduled_exchange_asset_sync` | Candidate suffix counterpart: `20261115134500_add_kifpool_to_scheduled_exchange_asset_sync.sql` (timestamp differs; content equivalence unverified) |
| `20261115134855` | `avoid_relisting_unchanged_exchange_asset_matches` | Candidate suffix counterpart: `20261115134600_avoid_relisting_unchanged_exchange_asset_matches.sql` (timestamp differs; content equivalence unverified) |
| `20261115142521` | `allow_verified_kifpool_cfg_jup_exact_id_aliases` | Candidate suffix counterpart: `20261115143000_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql` (timestamp differs; content equivalence unverified) |
| `20261115142620` | `prioritize_exact_name_matches_for_kifpool_assets` | Candidate suffix counterpart: `20261115143200_prioritize_exact_name_matches_for_kifpool_assets.sql` (timestamp differs; content equivalence unverified) |
| `20261115143015` | `allow_verified_kifpool_rebrand_aliases` | Candidate suffix counterpart: `20261115145000_allow_verified_kifpool_rebrand_aliases.sql` (timestamp differs; content equivalence unverified) |
| `20261115143050` | `allow_verified_kifpool_additional_name_aliases` | Candidate suffix counterpart: `20261115145500_allow_verified_kifpool_additional_name_aliases.sql` (timestamp differs; content equivalence unverified) |
| `20261115143223` | `allow_verified_kifpool_exact_id_name_aliases_batch` | Candidate suffix counterpart: `20261115150000_allow_verified_kifpool_exact_id_name_aliases_batch.sql` (timestamp differs; content equivalence unverified) |
| `20261116201639` | `auto_activate_verified_exchange_pairs` | Missing exact-version source |
| `20261116205451` | `stagger_market_price_overflow_and_refresh_exchange_discovery` | Candidate suffix counterpart: `20261117130000_stagger_market_price_overflow_and_refresh_exchange_discovery.sql` (timestamp differs; content equivalence unverified) |
| `20261121045434` | `digiarz_backpressure_and_exchange_sync_bloat_guards` | Missing exact-version source |
| `20261121045531` | `snapshot_pg_net_unlogged_queue_before_recovery` | Missing exact-version source |
| `20261121050216` | `temporarily_throttle_exchange_asset_processors_20261121` | Missing exact-version source |
| `20261203213113` | `add_atomic_toman_market_history_writer` | Missing exact-version source |
| `20261203213116` | `add_atomic_toman_refresh_lease` | Missing exact-version source |
| `20261204085216` | `widen_toman_price_precision_preserve_view` | Missing exact-version source |
| `20261204085510` | `add_vault_backed_toman_refresh_scheduler` | Missing exact-version source |
| `20261206134632` | `wallex_quote_only_trade_status` | Missing exact-version source |
| `20261206171426` | `wallex_quote_only_trade_status_corrective` | Missing exact-version source |

These are missing **exact-version files**, not proof that no semantically related file exists. Some descriptive suffixes resemble local files with different timestamp prefixes. That resemblance is a candidate mapping only; no mapping is promoted to “content-equivalent” without the original applied SQL or a trusted deployment artifact and a content/provenance comparison.

## Candidate timestamp-renamed counterparts — not yet content-verified

A historical `supabase/MIGRATION_RECONCILIATION.md` inventory on `main` (snapshot 2026-11-17) explicitly paired 20 applied versions with local files having the same descriptive migration suffix but different timestamp prefixes. Those candidate pairs are now cross-checked against the current PR branch tree. This narrows the source-recovery queue but **does not establish that the SQL bytes are equivalent**.

| Applied version | Candidate local file | Evidence |
|---|---|---|
| `20261113162154` | `20261113162202_record_conditional_reservation_consumption.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113162233` | `20261113162244_index_conditional_execution_order_reference.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113163743` | `20261113170000_recover_stalled_crypto_asset_sync.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113163947` | `20261113171000_add_admin_curated_market_assets.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113164521` | `20261113172000_harden_admin_market_listing_access.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113165725` | `20261113180000_add_admin_pair_activation_engine.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113165747` | `20261113180500_fix_market_price_decimal_parser.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113165806` | `20261113181000_show_live_prices_for_curated_assets.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113170056` | `20261113182000_rate_limit_manual_market_refresh.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113170216` | `20261113183000_index_market_pair_admin_audit.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113170328` | `20261113184000_prevent_curated_ticker_collisions.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261113173506` | `20261113190000_admin_on_demand_crypto_asset_refresh.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261115134357` | `20261115134500_add_kifpool_to_scheduled_exchange_asset_sync.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261115134855` | `20261115134600_avoid_relisting_unchanged_exchange_asset_matches.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261115142521` | `20261115143000_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261115142620` | `20261115143200_prioritize_exact_name_matches_for_kifpool_assets.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261115143015` | `20261115145000_allow_verified_kifpool_rebrand_aliases.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261115143050` | `20261115145500_allow_verified_kifpool_additional_name_aliases.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261115143223` | `20261115150000_allow_verified_kifpool_exact_id_name_aliases_batch.sql` | Historical suffix mapping; verify SQL bytes and provenance |
| `20261116205451` | `20261117130000_stagger_market_price_overflow_and_refresh_exchange_discovery.sql` | Historical suffix mapping; verify SQL bytes and provenance |

**Updated classification:** 20 of the 43 exact-version gaps have a candidate timestamp-renamed local counterpart; 23 have no candidate counterpart identified in the current branch tree. Of the 22 local files absent from the captured ledger, 20 are these candidate counterparts and 2 are the separate KuCoin/Gate.io files. The 20 pairs remain unresolved until original applied SQL or a trusted deployment artifact permits byte-level or normalized-content comparison. The older 2026-11-17 mapping is historical evidence only and does not replace the missing complete 61-row ledger export.

## Local SQL files whose version prefix is not in the captured ledger

- `20261113162202_record_conditional_reservation_consumption.sql`
- `20261113162244_index_conditional_execution_order_reference.sql`
- `20261113170000_recover_stalled_crypto_asset_sync.sql`
- `20261113171000_add_admin_curated_market_assets.sql`
- `20261113172000_harden_admin_market_listing_access.sql`
- `20261113180000_add_admin_pair_activation_engine.sql`
- `20261113180500_fix_market_price_decimal_parser.sql`
- `20261113181000_show_live_prices_for_curated_assets.sql`
- `20261113182000_rate_limit_manual_market_refresh.sql`
- `20261113183000_index_market_pair_admin_audit.sql`
- `20261113184000_prevent_curated_ticker_collisions.sql`
- `20261113190000_admin_on_demand_crypto_asset_refresh.sql`
- `20261115134500_add_kifpool_to_scheduled_exchange_asset_sync.sql`
- `20261115134600_avoid_relisting_unchanged_exchange_asset_matches.sql`
- `20261115143000_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql`
- `20261115143200_prioritize_exact_name_matches_for_kifpool_assets.sql`
- `20261115145000_allow_verified_kifpool_rebrand_aliases.sql`
- `20261115145500_allow_verified_kifpool_additional_name_aliases.sql`
- `20261115150000_allow_verified_kifpool_exact_id_name_aliases_batch.sql`
- `20261116203000_add_kucoin_to_scheduled_market_price_refresh.sql`
- `20261116203100_add_gateio_to_scheduled_market_price_refresh.sql`
- `20261117130000_stagger_market_price_overflow_and_refresh_exchange_discovery.sql`

Disposition: retain as evidence. Do not push, rename, delete, mark applied, or execute these files based only on naming. In particular, the two local-only market-price migrations for KuCoin and Gate.io were previously documented as older `refresh_market_prices()` replacements that can regress the live 515-ID cap; they must remain excluded from replay until independently reconciled.

## Historical and evidence caveats

1. The 2026-11-17 `supabase/MIGRATION_RECONCILIATION.md` reports 52 applied rows and 14 missing sources. Later read-only evidence on 2026-12-08 reports 61 rows and 43 missing exact-version sources. These are different snapshots; do not merge their counts or treat the older list as current.
2. The 2026-12-08 gate records aggregate counts and the missing-version list, but the complete raw 61-row ledger export is not in the repository. This prevents independent re-enumeration of all 61 rows from the committed evidence.
3. The encrypted database backup does not contain `supabase_migrations.schema_migrations`. Restoring application schema objects cannot reconstruct migration history.
4. Git path/search evidence and matching suffixes do not prove that a missing applied SQL source is equivalent to a timestamp-renamed local file.
5. The successful PostgreSQL 17 disposable candidate replay validates application DDL structure against test-only Auth/pg_net stubs. It does not reconstruct historical migration effects or validate provider behavior.

## Required inputs to finish source-level reconciliation

- An authoritative, read-only export of all 61 `supabase_migrations.schema_migrations` rows, including exact `version` and `name`, obtained through an approved secure route.
- The original SQL source bundle or trusted deployment artifact for the applied migrations, especially the 43 versions above. If unavailable, each must remain explicitly “source unavailable”.
- For any proposed timestamp-renamed counterpart: original source bytes or trusted hash/provenance, plus a normalized SQL/content comparison. Filename similarity alone is insufficient.

## Safety boundary

No Production query or mutation was performed for this report. No Supabase migration, `db push`, migration-ledger edit, schema/role/grant/Auth/Cron/Worker/order-engine change, merge, or deployment was performed. No paid infrastructure was created. PR #83 remains Draft and unmerged.


## Candidate SQL static triage — 2026-12-09

All 20 candidate files were fetched from the current PR branch. Their Git blob SHAs and content sizes were recorded during this review; these hashes identify the current candidate blobs only and are **not** hashes of the missing Production-applied sources.

| Candidate file | Characters | Static observation |
|---|---:|---|
| `20261113162202_record_conditional_reservation_consumption.sql` | 6,248 | Replaces `public.process_conditional_orders()`; requires exact-source comparison before associating with applied version |
| `20261113162244_index_conditional_execution_order_reference.sql` | 119 | Single `CREATE INDEX IF NOT EXISTS`; filename/size alone cannot establish equivalence |
| `20261113170000_recover_stalled_crypto_asset_sync.sql` | 1,881 | Defines and invokes stale CoinGecko sync recovery routine |
| `20261113171000_add_admin_curated_market_assets.sql` | 4,171 | Creates admin curated-market listing table and admin functions/grants |
| `20261113172000_harden_admin_market_listing_access.sql` | 2,615 | Changes table access and listing/search function exposure |
| `20261113180000_add_admin_pair_activation_engine.sql` | 15,361 | Adds private audit and pair activation/deactivation logic |
| `20261113180500_fix_market_price_decimal_parser.sql` | 3,096 | Replaces `public.refresh_market_prices()`; must be checked against current live implementation and cap behavior |
| `20261113181000_show_live_prices_for_curated_assets.sql` | 1,332 | Replaces admin listing projection and grants anonymous/authenticated execution |
| `20261113182000_rate_limit_manual_market_refresh.sql` | 1,890 | Adds refresh-control state and request function |
| `20261113183000_index_market_pair_admin_audit.sql` | 289 | Adds two indexes |
| `20261113184000_prevent_curated_ticker_collisions.sql` | 1,467 | Adds private trigger function for symbol uniqueness |
| `20261113190000_admin_on_demand_crypto_asset_refresh.sql` | 3,379 | Adds private rate-limit state and admin asset search/refresh logic |
| `20261115134500_add_kifpool_to_scheduled_exchange_asset_sync.sql` | 7,845 | Alters exchange allowlist and replaces exchange sync processor |
| `20261115134600_avoid_relisting_unchanged_exchange_asset_matches.sql` | 1,294 | Replaces private verified-exchange auto-list trigger function |
| `20261115143000_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql` | 7,049 | Replaces exchange sync processor with Kifpool alias handling |
| `20261115143200_prioritize_exact_name_matches_for_kifpool_assets.sql` | 7,869 | Further replaces the same exchange sync processor |
| `20261115145000_allow_verified_kifpool_rebrand_aliases.sql` | 8,090 | Further replaces the same exchange sync processor |
| `20261115145500_allow_verified_kifpool_additional_name_aliases.sql` | 8,263 | Further replaces the same exchange sync processor |
| `20261115150000_allow_verified_kifpool_exact_id_name_aliases_batch.sql` | 9,094 | Further replaces the same exchange sync processor |
| `20261117130000_stagger_market_price_overflow_and_refresh_exchange_discovery.sql` | 352 | Executes three `cron.alter_job` calls for job IDs 13, 14 and 17; this is operational schedule mutation, not safe to replay as a historical schema reconstruction step |

### Static triage conclusions

1. **No pair can be upgraded to content-equivalent.** The missing applied SQL bytes and trusted hashes are still unavailable.
2. The 352-character scheduler candidate is a clear operational hazard: it changes existing Cron schedules by numeric job ID. Keep it excluded from any replay until the exact live job identity, intended schedule and original applied source are independently established. This report does not execute it.
3. The five successive Kifpool candidates each replace `public.process_iran_exchange_asset_sync()`. Their ordering and cumulative function body are material; matching suffixes do not prove that the Production-applied version is represented by any one candidate.
4. The decimal-parser candidate replaces `public.refresh_market_prices()`; its compatibility with the current live 515-ID cap and price-refresh behavior remains unverified. Do not replay it.
5. The candidate `index_market_pair_admin_audit` file is 289 characters and the conditional-order index candidate is 119 characters; small size is not evidence of equivalence or safety.
6. This is a static source review only. No SQL was executed, no Production/Cron/Supabase state was queried or changed, and no migration status was edited.

The 20 candidate files remain **unverified historical candidates**, not approved replacements for the 20 missing exact-version sources.


## Additional repository-history recovery search — 2026-12-09

A targeted recovery search was run for 11 representative missing exact-version migration paths, spanning the earliest wallet/admin migrations, exchange-asset sync, verified-pair activation, Toman market-history/lease/precision/scheduler migrations, and both Wallex quote-only status migrations.

- GitHub code search returned no matching files for all 12 selected unique migration-name searches (including the wallet/admin and later Toman/Wallex examples).
- GitHub commit search returned no matching source commits for the searched migration descriptions, except two unrelated/adjacent descriptive hits:
  - `61e5490006fd4085a413945701bfcf6087cfe150` is an application UI/admin-panel change, not the missing migration SQL source.
  - `32b3a5afe0f64a6bf648c6502112dde460c2edb2` adds a file under `supabase/drafts/` (`2026-11-30_atomic_toman_history_writer.sql`), not the missing applied migration path/version `20261203213113`; it is explicitly marked DRAFT ONLY and is not evidence of the applied source.
- GitHub REST commit history queried by exact path for 11 representative missing migration filenames returned zero commits for every path.

**Result:** these searches did not recover an authoritative original SQL source for any of the sampled missing migration paths. This is a bounded repository-history search, not proof that no external deployment artifact exists. The 43-source gap remains unresolved; no reconstructed SQL has been substituted for missing history.


## Cross-branch recovery — exact-path Wallex corrective candidate

A scan of relevant Toman, exchange-sync, and Wallex branches found one exact-version filename absent from the current PR branch tree:

- Applied version/name in the captured inventory: `20261206171426_wallex_quote_only_trade_status_corrective`
- Exact-path file found on branch `fix/wallex-no-trade-observation-2026-12-06`: `supabase/migrations/20261206171426_wallex_quote_only_trade_status_corrective.sql`
- Retrieved Git blob SHA: `c70f8489af57e71a452db36a89593c8036795c90`
- Content adds/normalizes `trade_status`, `last_trade_at`, and `quote_fetched_at` on `public.market_toman_prices`; it explicitly clears `last_trade_at` only when equal to `fetched_at`.

**Disposition:** this recovers an exact-path repository copy for 1 of the 43 missing-version entries, so the repository-wide search is not entirely empty. However, the queried exact-path commit-history endpoint returned no commits, and no trusted Production-applied hash or deployment bundle is available. Therefore it is classified as **exact-path branch copy — provenance/application equivalence unverified**, not as proven Production source. It has not been copied into the reconstruction candidate or executed.

All other missing versions remain unresolved. No Production/Supabase/Cron action was performed.


### Broader branch-tree sweep

A further targeted scan inspected the recursive Git trees of 58 repository branches (including the current mainline, Toman/provider, Wallex, exchange-sync, asset-catalog, and UI/build branches) for the exact version prefixes of the 23 gaps that had no candidate counterpart in the current PR tree.

- No additional exact-version migration paths were found in those branch trees.
- The only exact-path recovery found in the prior cross-branch pass remains `20261206171426_wallex_quote_only_trade_status_corrective.sql` on `fix/wallex-no-trade-observation-2026-12-06`.
- This is a bounded scan of 58 selected branch trees, not a guarantee that every Git ref, deleted branch, release artifact, CI artifact, or external deployment bundle was searched.
- The recovered Wallex file remains provenance/application-equivalence unverified; the other 22 of those 23 no-counterpart gaps remain unresolved in this branch-tree sweep.


## CI artifact and release recovery sweep — 2026-12-09

A repository Actions-artifact search checked 1,054 listed artifacts (11 pages of 100 plus the initial page) for names or associated branch names indicating migrations, schema, database backups, Supabase, or migration ledgers. No matching artifact was identified. The four known disposable schema/decimal/signup rehearsal runs (`48287088212`, `48287101987`, `48287101847`, `48287101816`) each report zero uploaded artifacts.

The repository releases endpoint was also inspected; the returned release inventory contains Android debug APK releases, not an authoritative database migration source bundle. No release artifact is being treated as migration evidence.

**Disposition:** this additional CI/release sweep did not recover any of the missing Production-applied SQL or the complete 61-row ledger. It does not prove that no artifact exists outside the searched Actions artifact pages, in deleted/expired artifacts, or in an external backup/deployment system. No artifacts were downloaded or restored; no Production or Supabase operation was performed.


## Targeted GitHub code-index follow-up

A second targeted code-index search queried eight distinctive migration identifiers: the approved-wallet defaults migration, exchange-observation creation, Iran exchange-sync scheduling, verified-pair auto-activation, atomic Toman refresh lease, Toman price precision/view preservation, Vault-backed Toman scheduler, and Wallex quote-only trade status.

- The four older identifiers returned only the historical `supabase/MIGRATION_RECONCILIATION.md` inventory table, not executable migration SQL.
- The four newer Toman/Wallex identifiers returned no indexed code result on the repository default branch.
- No new source file was recovered or promoted.

The code-index endpoint searches the default branch; it is not a complete all-refs search. Prior branch-tree scans remain the evidence for non-default branches. Production provenance and the complete 61-row ledger remain unresolved.


## Critical recovery discovery — PR #75 applied-migration evidence archive

A historical PR-file inventory was expanded to inspect SQL and archive files in PR #75, not only the current default branch. This found the previously overlooked directory `supabase/recovered_migrations/` on branch `audit/56-asset-reconciliation-clean-2026-12-02`.

The archive README and manifest establish:
- Snapshot date: 2026-12-04; archived ledger coverage: **59 versions / 59 SQL files**.
- **55 SQL bodies** were recovered read-only on 2026-12-01 from the Production `supabase_migrations.schema_migrations` rows, using each row's `statements[1]` payload.
- **4 later Toman files** were copied from the PR #76 rollout branch. Their exact deployed SQL-byte parity is explicitly **unverified**, because the ledger stores version/name metadata rather than the SQL bytes for those entries.
- The archive is intentionally outside `supabase/migrations/`; its README says **evidence archive only — never replay**.
- PR #75's documented integrity test recomputes Git blob SHA-1 for all 59 archived files and checks manifest/file coverage. Its recorded CI run #47042731101 passed that archive-integrity check. Integrity confirms the archived bytes match their manifest, not that every file is a safe ordered replay set.

The PR #75 reconciliation document also records a fresh 2026-12-04 comparison of the 59-entry archive against then-current `main`: 18 exact filename overlaps (0 byte-identical blobs), 41 archive filenames absent from main, and 22 main migration filenames absent from the archive. A later content review found 14/18 normalized-text equal; four pairs required further review. These are historical 2026-12-04 comparison figures, not a fresh comparison against the 2026-12-09 branch state.

### Reconciliation against the later 61-row inventory

The newer read-only inventory captured for this report contains 61 applied rows through `20261206171426`. Relative to the 2026-12-04 59-entry archive, the two later versions are:
- `20261206134632_wallex_quote_only_trade_status` — no exact-version SQL source located in the inspected repository refs.
- `20261206171426_wallex_quote_only_trade_status_corrective` — exact-path SQL file exists on PR #79 branch `fix/wallex-no-trade-observation-2026-12-06` (blob `c70f8489af57e71a452db36a89593c8036795c90`), but its deployed-byte parity/provenance remains unverified.

**Corrected source status:** the earlier statement that 43 applied versions lack source was based on comparing the 61-row inventory only with the 40 files in current `main/supabase/migrations/`. It did not account for PR #75's separate evidence archive. The evidence now located is 55 ledger-stored SQL bodies with archive integrity checks, 4 Toman branch snapshots with unverified deployed parity, 1 later Wallex exact-path branch copy with unverified deployed parity, and 1 later Wallex version still missing a source file. Do not describe the 43-file main-branch gap as 43 unrecovered migrations.

This discovery improves source coverage but **does not clear the replay gate**: the archive is not the active migration directory, 4+1 files have unverified applied-byte parity, the 61-row ledger and archive need a single row-by-row reconciliation, and dependency/order/platform semantics plus source-faithful disposable replay and rollback remain open. No recovered SQL was copied into `supabase/migrations/`; no migration was executed; no Supabase/Production object or ledger was changed; no merge or deployment occurred.


## Row-by-row 61-version source reconciliation — 2026-12-09

This reconciliation aligns the 2026-12-04 59-entry archive manifest with the later 61-version applied-ledger inventory captured through 2026-12-06. It is a repository-evidence reconciliation, not a fresh Production query.

### 55 exact ledger-payload archive entries

The following 55 manifest rows have no `source_note`: the archive README states their SQL bodies were recovered read-only from each corresponding Production `schema_migrations.statements[1]` payload. Their archive Git blob SHA values are recorded in `supabase/recovered_migrations/ledger-manifest.json`; the archive-integrity workflow validates each file against that manifest.

| Applied version | Applied name | Archived SQL path | Evidence status |
|---|---|---|---|
| `20261113153808` | `approved_wallet_defaults_fees_and_coin_reviews` | `supabase/recovered_migrations/20261113153808_approved_wallet_defaults_fees_and_coin_reviews.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113154323` | `assign_confirmed_super_admin` | `supabase/recovered_migrations/20261113154323_assign_confirmed_super_admin.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113154736` | `secure_admin_wallet_management` | `supabase/recovered_migrations/20261113154736_secure_admin_wallet_management.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113154750` | `add_admin_role_probe` | `supabase/recovered_migrations/20261113154750_add_admin_role_probe.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113154844` | `use_toman_units_in_admin_credit_ui` | `supabase/recovered_migrations/20261113154844_use_toman_units_in_admin_credit_ui.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113154926` | `move_admin_privilege_logic_to_private_schema` | `supabase/recovered_migrations/20261113154926_move_admin_privilege_logic_to_private_schema.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113161641` | `enforce_active_accounts_in_demo_trade_and_limit_engine` | `supabase/recovered_migrations/20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113162051` | `add_demo_take_profit_stop_loss_engine` | `supabase/recovered_migrations/20261113162051_add_demo_take_profit_stop_loss_engine.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113162130` | `lock_market_price_during_conditional_execution` | `supabase/recovered_migrations/20261113162130_lock_market_price_during_conditional_execution.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113162154` | `record_conditional_reservation_consumption` | `supabase/recovered_migrations/20261113162154_record_conditional_reservation_consumption.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113162233` | `index_conditional_execution_order_reference` | `supabase/recovered_migrations/20261113162233_index_conditional_execution_order_reference.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113163743` | `20261113170000_recover_stalled_crypto_asset_sync` | `supabase/recovered_migrations/20261113163743_recover_stalled_crypto_asset_sync.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113163947` | `20261113171000_add_admin_curated_market_assets` | `supabase/recovered_migrations/20261113163947_add_admin_curated_market_assets.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113164521` | `20261113172000_harden_admin_market_listing_access` | `supabase/recovered_migrations/20261113164521_harden_admin_market_listing_access.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113165725` | `20261113180000_add_admin_pair_activation_engine` | `supabase/recovered_migrations/20261113165725_add_admin_pair_activation_engine.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113165747` | `20261113180500_fix_market_price_decimal_parser` | `supabase/recovered_migrations/20261113165747_fix_market_price_decimal_parser.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113165806` | `20261113181000_show_live_prices_for_curated_assets` | `supabase/recovered_migrations/20261113165806_show_live_prices_for_curated_assets.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113170056` | `20261113182000_rate_limit_manual_market_refresh` | `supabase/recovered_migrations/20261113170056_rate_limit_manual_market_refresh.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113170216` | `20261113183000_index_market_pair_admin_audit` | `supabase/recovered_migrations/20261113170216_index_market_pair_admin_audit.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113170328` | `20261113184000_prevent_curated_ticker_collisions` | `supabase/recovered_migrations/20261113170328_prevent_curated_ticker_collisions.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113173506` | `admin_on_demand_crypto_asset_refresh` | `supabase/recovered_migrations/20261113173506_admin_on_demand_crypto_asset_refresh.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113175312` | `allow_existing_pair_in_admin_asset_listing` | `supabase/recovered_migrations/20261113175312_allow_existing_pair_in_admin_asset_listing.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261113181827` | `add_stop_limit_order_engine` | `supabase/recovered_migrations/20261113181827_add_stop_limit_order_engine.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261114143035` | `get_my_order_reservations_rpc` | `supabase/recovered_migrations/20261114143035_get_my_order_reservations_rpc.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115101709` | `create_exchange_asset_observations` | `supabase/recovered_migrations/20261115101709_create_exchange_asset_observations.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115102729` | `schedule_iran_exchange_asset_sync` | `supabase/recovered_migrations/20261115102729_schedule_iran_exchange_asset_sync.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115102927` | `fix_exchange_sync_response_json_cast` | `supabase/recovered_migrations/20261115102927_fix_exchange_sync_response_json_cast.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115103227` | `auto_list_verified_exchange_assets` | `supabase/recovered_migrations/20261115103227_auto_list_verified_exchange_assets.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115103507` | `schedule_bit24_exchange_asset_sync` | `supabase/recovered_migrations/20261115103507_schedule_bit24_exchange_asset_sync.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115105721` | `admin_exchange_asset_sync_monitoring` | `supabase/recovered_migrations/20261115105721_admin_exchange_asset_sync_monitoring.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115105956` | `restrict_exchange_sync_worker_execution` | `supabase/recovered_migrations/20261115105956_restrict_exchange_sync_worker_execution.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115125926` | `expand_market_price_precision_for_micro_assets` | `supabase/recovered_migrations/20261115125926_expand_market_price_precision_for_micro_assets.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115130430` | `fetch_coin_gecko_market_price_overflow_ids` | `supabase/recovered_migrations/20261115130430_fetch_coin_gecko_market_price_overflow_ids.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115134357` | `add_kifpool_to_scheduled_exchange_asset_sync` | `supabase/recovered_migrations/20261115134357_add_kifpool_to_scheduled_exchange_asset_sync.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115134855` | `avoid_relisting_unchanged_exchange_asset_matches` | `supabase/recovered_migrations/20261115134855_avoid_relisting_unchanged_exchange_asset_matches.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115135818` | `prefer_kifpool_coingecko_id_with_exact_asset_name` | `supabase/recovered_migrations/20261115135818_prefer_kifpool_coingecko_id_with_exact_asset_name.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115140035` | `preserve_kifpool_exact_id_matches_in_unmatched_fallback` | `supabase/recovered_migrations/20261115140035_preserve_kifpool_exact_id_matches_in_unmatched_fallback.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115142131` | `allow_verified_kifpool_legacy_name_aliases` | `supabase/recovered_migrations/20261115142131_allow_verified_kifpool_legacy_name_aliases.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115142357` | `allow_verified_kifpool_kishu_short_name_alias` | `supabase/recovered_migrations/20261115142357_allow_verified_kifpool_kishu_short_name_alias.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115142521` | `allow_verified_kifpool_cfg_jup_exact_id_aliases` | `supabase/recovered_migrations/20261115142521_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115142620` | `prioritize_exact_name_matches_for_kifpool_assets` | `supabase/recovered_migrations/20261115142620_prioritize_exact_name_matches_for_kifpool_assets.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115143015` | `allow_verified_kifpool_rebrand_aliases` | `supabase/recovered_migrations/20261115143015_allow_verified_kifpool_rebrand_aliases.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115143050` | `allow_verified_kifpool_additional_name_aliases` | `supabase/recovered_migrations/20261115143050_allow_verified_kifpool_additional_name_aliases.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115143223` | `allow_verified_kifpool_exact_id_name_aliases_batch` | `supabase/recovered_migrations/20261115143223_allow_verified_kifpool_exact_id_name_aliases_batch.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115143450` | `allow_verified_kifpool_legacy_coin_id_transition` | `supabase/recovered_migrations/20261115143450_allow_verified_kifpool_legacy_coin_id_transition.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261115143827` | `bound_stop_limit_invalid_reservation_retries` | `supabase/recovered_migrations/20261115143827_bound_stop_limit_invalid_reservation_retries.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261116195749` | `fix_iran_exchange_sync_gzip_responses` | `supabase/recovered_migrations/20261116195749_fix_iran_exchange_sync_gzip_responses.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261116195814` | `deduplicate_iran_exchange_sync_rows` | `supabase/recovered_migrations/20261116195814_deduplicate_iran_exchange_sync_rows.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261116200009` | `auto_list_unmatched_iran_exchange_assets` | `supabase/recovered_migrations/20261116200009_auto_list_unmatched_iran_exchange_assets.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261116201639` | `auto_activate_verified_exchange_pairs` | `supabase/recovered_migrations/20261116201639_auto_activate_verified_exchange_pairs.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261116203709` | `limit_primary_coingecko_batch_to_515_ids` | `supabase/recovered_migrations/20261116203709_limit_primary_coingecko_batch_to_515_ids.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261116205451` | `stagger_market_price_overflow_and_refresh_exchange_discovery` | `supabase/recovered_migrations/20261116205451_stagger_market_price_overflow_and_refresh_exchange_discovery.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261121045434` | `digiarz_backpressure_and_exchange_sync_bloat_guards` | `supabase/recovered_migrations/20261121045434_digiarz_backpressure_and_exchange_sync_bloat_guards.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261121045531` | `snapshot_pg_net_unlogged_queue_before_recovery` | `supabase/recovered_migrations/20261121045531_snapshot_pg_net_unlogged_queue_before_recovery.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |
| `20261121050216` | `temporarily_throttle_exchange_asset_processors_20261121` | `supabase/recovered_migrations/20261121050216_temporarily_throttle_exchange_asset_processors_20261121.sql` | Recovered from Production ledger statements; archive SHA-1 integrity recorded |

### Six later applied rows

| Applied version | Applied name | Candidate archived/repository path | Evidence status |
|---|---|---|---|
| `20261203213113` | `add_atomic_toman_market_history_writer` | `20261203120000_add_atomic_toman_market_history_writer.sql` | Branch snapshot from PR #76; deployed-byte parity unverified. |
| `20261203213116` | `add_atomic_toman_refresh_lease` | `20261203121500_add_atomic_toman_refresh_lease.sql` | Branch snapshot from PR #76; deployed-byte parity unverified. |
| `20261204085216` | `widen_toman_price_precision_preserve_view` | `20261204103000_widen_toman_price_precision_preserve_view.sql` | Branch snapshot from PR #76; deployed-byte parity unverified. |
| `20261204085510` | `add_vault_backed_toman_refresh_scheduler` | `20261204110000_add_vault_backed_toman_refresh_scheduler.sql` | Branch snapshot from PR #76; deployed-byte parity unverified. |
| `20261206134632` | `wallex_quote_only_trade_status` | `—` | No source file recovered. |
| `20261206171426` | `wallex_quote_only_trade_status_corrective` | `supabase/migrations/20261206171426_wallex_quote_only_trade_status_corrective.sql` | Exact-path branch copy on PR #79; deployed-byte parity/provenance unverified. |

### Reconciled totals

- **61** applied-ledger versions in the later inventory.
- **55/61** have SQL bodies recovered directly from the Production ledger payload and archived with manifest hashes.
- **4/61** have same-purpose Toman SQL snapshots from PR #76, but the applied ledger stores version/name rather than SQL bytes; exact deployed-byte identity is unverified.
- **1/61** has an exact-path Wallex corrective branch copy, but its Production-applied provenance/byte parity is unverified.
- **1/61** (Wallex quote-only trade status, version `20261206134632`) has no recovered SQL source in the inspected repository evidence.
- Therefore, **60/61 have a candidate SQL body or branch copy**, but only 55 are evidenced as direct ledger-payload recoveries. Do not call all 60 authoritative deployed sources.

### Important interpretation

The 55 direct payload recoveries are the key source recovery; the four Toman snapshots must not be mistaken for exact timestamp matches. Their archive filenames use versions `20261203120000`, `20261203121500`, `20261204103000`, and `20261204110000`, while the later captured ledger inventory uses `20261203213113`, `20261203213116`, `20261204085216`, and `20261204085510`. Mapping is by migration purpose/name only and remains provenance-unverified.

The 59-entry archive's historical integrity result validates archive file bytes against its own manifest; it does not prove that the four Toman snapshots or the later Wallex branch copy are the exact bytes applied in Production. The archive is evidence-only and must remain outside `supabase/migrations/`.

**Replay gate remains BLOCKED.** The 61-row raw ledger export is not present as one authoritative artifact in the current branch; the one Wallex source remains missing; five candidate sources have unverified deployed-byte parity; and dependency/platform semantics, disposable full replay, and rollback rehearsal remain incomplete. No SQL was copied into the live migration directory or executed. No Production/Supabase state, ledger, Cron, Auth, Worker, order engine, merge, or deployment was changed.


## Wallex missing-version exhaustive branch-tree check — 2026-12-09

The complete recursive Git tree for the only branch returned by repository branch search for `wallex` / `trade` (`fix/wallex-no-trade-observation-2026-12-06`, PR #79, head `a4b0561dbbf37e96cf42f5aaef193a7a6cd98b96`) was inspected. The tree is not truncated.

Relevant paths found:
- `supabase/drafts/2026-12-06_wallex_quote_only_trade_status.sql` — explicitly marked DRAFT ONLY; it is not the applied-version migration path and cannot be promoted as the deployed SQL source.
- `supabase/migrations/20261206171426_wallex_quote_only_trade_status_corrective.sql` — corrective follow-up only; blob `c70f8489af57e71a452db36a89593c8036795c90`.
- `docs/WALLEX_QUOTE_ONLY_TRADE_STATUS_2026-12-06.md` — states that the first migration version `20261206134632` and corrective version `20261206171426` are both recorded in migration history, but does not contain the first migration SQL.

No file named or versioned `20261206134632_wallex_quote_only_trade_status.sql` exists anywhere in that complete PR #79 branch tree. Repository commit search for `wallex_quote_only_trade_status`, `20261206134632`, and related distinctive terms also returned no source commit. The branch search surfaced no other Wallex-named branch.

**Disposition:** the first Wallex migration remains the one confirmed missing source among the 61 rows. The PR #79 draft SQL is not a valid substitute. No source was fabricated or reconstructed from the corrective migration. Recover from the original deployment artifact/backup or a trusted copy of the exact applied SQL.

This check did not query or change Supabase Production, the migration ledger, Cron, Auth, Worker, or order engine. No merge or deployment occurred.


## Ready-to-send recovery request (not sent)

Target: Supabase Support, project reference `gfoaubfilhttnwjykaox`.

Request the exact original SQL statement payload (`statements[1]`, if retained) and available deployment/audit provenance for migration version `20261206134632`, name `wallex_quote_only_trade_status`. Ask support to confirm whether the payload is retrievable from the project's migration history or deployment logs, and to provide an integrity hash or other provenance if available. Do not request credentials, secret values, user data, or unrelated database contents.

For completeness, request provenance/hash confirmation (not a substitute for source) for the four Toman branch-snapshot SQL candidates and the Wallex corrective candidate already listed above. The immediate blocker is the exact body for `20261206134632`.

This request is documentation only and has **not** been submitted. No support ticket was opened and no Production query was made.
