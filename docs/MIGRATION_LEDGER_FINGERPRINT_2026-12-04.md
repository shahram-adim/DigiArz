# Production migration ledger fingerprint — 2026-12-04

Project: `gfoaubfilhttnwjykaox`
Method: read-only `SELECT version, name FROM supabase_migrations.schema_migrations ORDER BY version` and Git tree inspection of `main` at `bd7f26454cdd988133dbf908ec553a4b404d8f4a`. Matching below is by normalized descriptive filename only (strip a leading 14-digit timestamp and underscore); it is not proof of SQL-content equivalence.

## Counts

| Measure | Count |
|---|---:|
| Applied Production ledger entries | 59 |
| SQL migration files in current `main` | 40 |
| Applied entries with a matching descriptive local filename | 38 |
| Of those, exact timestamp-prefix matches | 18 |
| Of those, timestamp-prefix mismatches | 20 |
| Applied entries with no matching local SQL filename | 21 |
| Local SQL files with no matching applied ledger name | 2 |

The arithmetic reconciles: 18 + 20 + 21 = 59 applied entries; 18 + 20 + 2 = 40 local files.

## Applied entries with no matching local SQL source (21)

| Applied version | Applied name |
|---|---|
| 20261113153808 | approved_wallet_defaults_fees_and_coin_reviews |
| 20261113154323 | assign_confirmed_super_admin |
| 20261113154736 | secure_admin_wallet_management |
| 20261113154750 | add_admin_role_probe |
| 20261113154844 | use_toman_units_in_admin_credit_ui |
| 20261113154926 | move_admin_privilege_logic_to_private_schema |
| 20261115101709 | create_exchange_asset_observations |
| 20261115102729 | schedule_iran_exchange_asset_sync |
| 20261115102927 | fix_exchange_sync_response_json_cast |
| 20261115103227 | auto_list_verified_exchange_assets |
| 20261115103507 | schedule_bit24_exchange_asset_sync |
| 20261115105721 | admin_exchange_asset_sync_monitoring |
| 20261115105956 | restrict_exchange_sync_worker_execution |
| 20261116201639 | auto_activate_verified_exchange_pairs |
| 20261121045434 | digiarz_backpressure_and_exchange_sync_bloat_guards |
| 20261121045531 | snapshot_pg_net_unlogged_queue_before_recovery |
| 20261121050216 | temporarily_throttle_exchange_asset_processors_20261121 |
| 20261203213113 | add_atomic_toman_market_history_writer |
| 20261203213116 | add_atomic_toman_refresh_lease |
| 20261204085216 | widen_toman_price_precision_preserve_view |
| 20261204085510 | add_vault_backed_toman_refresh_scheduler |

## Timestamp-prefix mismatches (20)

| Local filename prefix | Applied version | Descriptive name |
|---|---|---|
| 20261113162202 | 20261113162154 | record_conditional_reservation_consumption |
| 20261113162244 | 20261113162233 | index_conditional_execution_order_reference |
| 20261113170000 | 20261113163743 | recover_stalled_crypto_asset_sync |
| 20261113171000 | 20261113163947 | add_admin_curated_market_assets |
| 20261113172000 | 20261113164521 | harden_admin_market_listing_access |
| 20261113180000 | 20261113165725 | add_admin_pair_activation_engine |
| 20261113180500 | 20261113165747 | fix_market_price_decimal_parser |
| 20261113181000 | 20261113165806 | show_live_prices_for_curated_assets |
| 20261113182000 | 20261113170056 | rate_limit_manual_market_refresh |
| 20261113183000 | 20261113170216 | index_market_pair_admin_audit |
| 20261113184000 | 20261113170328 | prevent_curated_ticker_collisions |
| 20261113190000 | 20261113173506 | admin_on_demand_crypto_asset_refresh |
| 20261115134500 | 20261115134357 | add_kifpool_to_scheduled_exchange_asset_sync |
| 20261115134600 | 20261115134855 | avoid_relisting_unchanged_exchange_asset_matches |
| 20261115143000 | 20261115142521 | allow_verified_kifpool_cfg_jup_exact_id_aliases |
| 20261115143200 | 20261115142620 | prioritize_exact_name_matches_for_kifpool_assets |
| 20261115145000 | 20261115143015 | allow_verified_kifpool_rebrand_aliases |
| 20261115145500 | 20261115143050 | allow_verified_kifpool_additional_name_aliases |
| 20261115150000 | 20261115143223 | allow_verified_kifpool_exact_id_name_aliases_batch |
| 20261117130000 | 20261116205451 | stagger_market_price_overflow_and_refresh_exchange_discovery |

## Local-only files (2)

- `20261116203000_add_kucoin_to_scheduled_market_price_refresh.sql`
- `20261116203100_add_gateio_to_scheduled_market_price_refresh.sql`

The prior reconciliation report documents that these two files contain older `refresh_market_prices()` replacements and must not be replayed as-is because they would regress the live 515-ID cap. Preserve that safeguard.

## Consequences

- Do not run `supabase db push`.
- Do not rename files, mark versions applied, delete history rows, or replay local-only migrations based on names.
- Recover authoritative SQL for all 21 source gaps from trusted deployment artifacts/backups.
- For each of the 20 timestamp mismatches, compare full SQL bytes/content hashes against the actual deployed source before deciding whether the local filename is an accurate representation.
- Inspect the two local-only function migrations and keep them excluded from any replay until replaced by a source-faithful, reviewed resolution.
- Only after reconciliation, rehearse a source-faithful migration set on disposable PostgreSQL 17.

This is a read-only reconciliation fingerprint, not a deployment plan. No Production database objects, migration ledger rows, cron schedules, workers, financial records, or permissions were modified.
