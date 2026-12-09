# Migration source reconciliation — 2026-12-09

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
| `20261113162154` | `record_conditional_reservation_consumption` | Missing exact-version source |
| `20261113162233` | `index_conditional_execution_order_reference` | Missing exact-version source |
| `20261113163743` | `recover_stalled_crypto_asset_sync` | Missing exact-version source |
| `20261113163947` | `add_admin_curated_market_assets` | Missing exact-version source |
| `20261113164521` | `harden_admin_market_listing_access` | Missing exact-version source |
| `20261113165725` | `add_admin_pair_activation_engine` | Missing exact-version source |
| `20261113165747` | `fix_market_price_decimal_parser` | Missing exact-version source |
| `20261113165806` | `show_live_prices_for_curated_assets` | Missing exact-version source |
| `20261113170056` | `rate_limit_manual_market_refresh` | Missing exact-version source |
| `20261113170216` | `index_market_pair_admin_audit` | Missing exact-version source |
| `20261113170328` | `prevent_curated_ticker_collisions` | Missing exact-version source |
| `20261113173506` | `admin_on_demand_crypto_asset_refresh` | Missing exact-version source |
| `20261115101709` | `create_exchange_asset_observations` | Missing exact-version source |
| `20261115102729` | `schedule_iran_exchange_asset_sync` | Missing exact-version source |
| `20261115102927` | `fix_exchange_sync_response_json_cast` | Missing exact-version source |
| `20261115103227` | `auto_list_verified_exchange_assets` | Missing exact-version source |
| `20261115103507` | `schedule_bit24_exchange_asset_sync` | Missing exact-version source |
| `20261115105721` | `admin_exchange_asset_sync_monitoring` | Missing exact-version source |
| `20261115105956` | `restrict_exchange_sync_worker_execution` | Missing exact-version source |
| `20261115134357` | `add_kifpool_to_scheduled_exchange_asset_sync` | Missing exact-version source |
| `20261115134855` | `avoid_relisting_unchanged_exchange_asset_matches` | Missing exact-version source |
| `20261115142521` | `allow_verified_kifpool_cfg_jup_exact_id_aliases` | Missing exact-version source |
| `20261115142620` | `prioritize_exact_name_matches_for_kifpool_assets` | Missing exact-version source |
| `20261115143015` | `allow_verified_kifpool_rebrand_aliases` | Missing exact-version source |
| `20261115143050` | `allow_verified_kifpool_additional_name_aliases` | Missing exact-version source |
| `20261115143223` | `allow_verified_kifpool_exact_id_name_aliases_batch` | Missing exact-version source |
| `20261116201639` | `auto_activate_verified_exchange_pairs` | Missing exact-version source |
| `20261116205451` | `stagger_market_price_overflow_and_refresh_exchange_discovery` | Missing exact-version source |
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
