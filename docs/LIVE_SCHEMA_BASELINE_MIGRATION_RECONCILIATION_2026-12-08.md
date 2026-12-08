# DigiArz — Live Production Schema Baseline & Migration Reconciliation (2026-12-08)

## Purpose and safety
Read-only metadata baseline for Supabase project `gfoaubfilhttnwjykaox`, captured 2026-12-08. It is not a deployable migration and contains no application data, secrets, or function bodies. No Supabase branch/project was created, no migration was applied, and no migration ledger row was changed.

## Live catalog inventory
Scope: application schemas `public` and `private` only; Supabase platform schemas excluded.

| Object | Live count |
|---|---:|
| Tables | 36 |
| Views/materialized views | 2 |
| Functions | 56 |
| Non-internal triggers | 5 |
| RLS policies | 21 |
| Indexes | 66 |
| Sequences | 4 |
| User-defined enum/composite/domain types | 38 |

Extensions: `pg_cron`, `pg_net`, `pg_stat_statements`, `pgcrypto`, `plpgsql`, `supabase_vault`, `uuid-ossp`.

### Tables captured by verbose catalog introspection
- `public.profiles` — RLS enabled; 5 columns; PK: id
- `public.wallets` — RLS enabled; 5 columns; PK: id
- `public.orders` — RLS enabled; 11 columns; PK: id
- `public.transactions` — RLS enabled; 7 columns; PK: id
- `public.trades` — RLS enabled; 8 columns; PK: id
- `public.asset_balances` — RLS enabled; 6 columns; PK: id
- `public.market_prices` — RLS enabled; 4 columns; PK: symbol
- `private.market_price_sync_requests` — RLS enabled; 3 columns; PK: request_id
- `public.market_fx_rates` — RLS enabled; 6 columns; PK: symbol
- `private.market_fx_sync_requests` — RLS enabled; 3 columns; PK: request_id
- `private.market_fx_sync_state` — RLS enabled; 2 columns; PK: id
- `public.crypto_assets` — RLS enabled; 14 columns; PK: coingecko_id
- `private.crypto_assets_sync_requests` — RLS enabled; 3 columns; PK: request_id
- `private.crypto_assets_sync_state` — RLS enabled; 5 columns; PK: singleton
- `public.demo_trading_pairs` — RLS enabled; 6 columns; PK: pair_symbol
- `public.market_toman_prices` — RLS enabled; 17 columns; PK: id
- `public.market_toman_price_history` — RLS enabled; 11 columns; PK: id
- `public.crypto_asset_catalog_state` — RLS enabled; 3 columns; PK: state_key
- `public.order_reservations` — RLS enabled; 10 columns; PK: id
- `public.demo_trading_fees` — RLS enabled; 5 columns; PK: quote_asset
- `public.coin_reviews` — RLS enabled; 7 columns; PK: id
- `public.coin_review_reports` — RLS enabled; 5 columns; PK: id
- `private.admin_users` — RLS enabled; 4 columns; PK: user_id
- `private.admin_wallet_adjustments` — RLS enabled; 10 columns; PK: id
- `public.conditional_orders` — RLS enabled; 18 columns; PK: id
- `public.admin_market_listings` — RLS enabled; 3 columns; PK: coingecko_id
- `private.market_pair_admin_audit` — RLS enabled; 8 columns; PK: id
- `private.market_price_refresh_control` — RLS enabled; 2 columns; PK: id
- `private.admin_asset_refresh_limits` — RLS enabled; 3 columns; PK: coingecko_id
- `public.exchange_asset_observations` — RLS enabled; 13 columns; PK: id
- `public.exchange_asset_sync_requests` — RLS enabled; 6 columns; PK: request_id
- `public.bit24_exchange_sync_requests` — RLS enabled; 5 columns; PK: request_id
- `private.digiarz_pg_net_queue_backup_20261121` — RLS disabled; 7 columns; PK: none
- `private.digiarz_pg_net_response_backup_20261121` — RLS disabled; 9 columns; PK: none
- `public.toman_market_refresh_lease` — RLS enabled; 4 columns; PK: singleton
- `private.toman_refresh_scheduler_credentials` — RLS enabled; 3 columns; PK: singleton

### Wallet seed cross-check
- `public.wallets.balance_usdt` default: `200`.
- `public.wallets.balance_irr` default: `500000000` (50,000,000 toman).
- Metadata only; existing wallet rows were not changed during this capture.

## Migration ledger vs repository tree
- Production ledger rows: **61** (first `20261113153808`; latest `20261206171426`).
- SQL files in `main:supabase/migrations/`: **40**.
- Exact version-prefix matches: **18**.
- Applied ledger versions with no exact-version SQL source in main: **43**.
- Local SQL files whose version prefix is not present in Production ledger: **22**.

### Applied versions with missing exact-version source
- `20261113153808` — `approved_wallet_defaults_fees_and_coin_reviews`
- `20261113154323` — `assign_confirmed_super_admin`
- `20261113154736` — `secure_admin_wallet_management`
- `20261113154750` — `add_admin_role_probe`
- `20261113154844` — `use_toman_units_in_admin_credit_ui`
- `20261113154926` — `move_admin_privilege_logic_to_private_schema`
- `20261113162154` — `record_conditional_reservation_consumption`
- `20261113162233` — `index_conditional_execution_order_reference`
- `20261113163743` — `20261113170000_recover_stalled_crypto_asset_sync`
- `20261113163947` — `20261113171000_add_admin_curated_market_assets`
- `20261113164521` — `20261113172000_harden_admin_market_listing_access`
- `20261113165725` — `20261113180000_add_admin_pair_activation_engine`
- `20261113165747` — `20261113180500_fix_market_price_decimal_parser`
- `20261113165806` — `20261113181000_show_live_prices_for_curated_assets`
- `20261113170056` — `20261113182000_rate_limit_manual_market_refresh`
- `20261113170216` — `20261113183000_index_market_pair_admin_audit`
- `20261113170328` — `20261113184000_prevent_curated_ticker_collisions`
- `20261113173506` — `admin_on_demand_crypto_asset_refresh`
- `20261115101709` — `create_exchange_asset_observations`
- `20261115102729` — `schedule_iran_exchange_asset_sync`
- `20261115102927` — `fix_exchange_sync_response_json_cast`
- `20261115103227` — `auto_list_verified_exchange_assets`
- `20261115103507` — `schedule_bit24_exchange_asset_sync`
- `20261115105721` — `admin_exchange_asset_sync_monitoring`
- `20261115105956` — `restrict_exchange_sync_worker_execution`
- `20261115134357` — `add_kifpool_to_scheduled_exchange_asset_sync`
- `20261115134855` — `avoid_relisting_unchanged_exchange_asset_matches`
- `20261115142521` — `allow_verified_kifpool_cfg_jup_exact_id_aliases`
- `20261115142620` — `prioritize_exact_name_matches_for_kifpool_assets`
- `20261115143015` — `allow_verified_kifpool_rebrand_aliases`
- `20261115143050` — `allow_verified_kifpool_additional_name_aliases`
- `20261115143223` — `allow_verified_kifpool_exact_id_name_aliases_batch`
- `20261116201639` — `auto_activate_verified_exchange_pairs`
- `20261116205451` — `stagger_market_price_overflow_and_refresh_exchange_discovery`
- `20261121045434` — `digiarz_backpressure_and_exchange_sync_bloat_guards`
- `20261121045531` — `snapshot_pg_net_unlogged_queue_before_recovery`
- `20261121050216` — `temporarily_throttle_exchange_asset_processors_20261121`
- `20261203213113` — `add_atomic_toman_market_history_writer`
- `20261203213116` — `add_atomic_toman_refresh_lease`
- `20261204085216` — `widen_toman_price_precision_preserve_view`
- `20261204085510` — `add_vault_backed_toman_refresh_scheduler`
- `20261206134632` — `wallex_quote_only_trade_status`
- `20261206171426` — `wallex_quote_only_trade_status_corrective`

### Local SQL files not present in Production ledger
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

### Interpretation
The mismatch is broader than the first missing wallet-named migration. Some local files may be timestamp-renamed or semantic counterparts of applied entries, but names alone do not prove equivalence. Do not run a local migration merely because its name resembles a ledger entry.

## Reconciliation decision
1. Treat this as a point-in-time catalog inventory, not a complete schema dump or authoritative historical reconstruction.
2. Recover original migration SQL from a trusted deployment artifact/backup if available.
3. For each of the 61 ledger entries, map the exact source commit/file (or record source unavailable), then compare effects against live catalog definitions.
4. Build a fresh baseline only from reviewed live catalog DDL, preserving ownership, grants, RLS, triggers, policies, functions, views, indexes, types, sequences, and extension dependencies. Keep it separate from historical migrations.
5. Replay candidate baseline plus reconciled migrations only in disposable PostgreSQL 17 and verify schema equivalence before considering any future deployment.
6. No `supabase db push`, migration ledger edits, Production DDL, or role/ACL/Auth/Cron/Worker changes without separate review and explicit authorization.

## Limitations
- This inventory does not include full CREATE statements, complete function bodies, policy expressions, grants, default privileges, RLS enable/force flags, or all dependencies. Additional read-only catalog extracts are required before calling it a full schema baseline.
- Counts are restricted to `public` and `private`; Supabase-managed schemas are intentionally excluded.
- Exact filename/version matching is mechanical, not semantic equivalence analysis.


## Expanded catalog extraction — 2026-12-08
Additional read-only extracts were captured from the live Production catalogs and committed separately:
- `docs/schema-baseline/LIVE_TABLES_POLICIES_TRIGGERS_2026-12-08.json`: 36 application tables with columns, defaults, constraints, indexes, RLS flags; 21 policies; 5 non-internal triggers.
- `docs/schema-baseline/LIVE_FUNCTION_DEFINITIONS_2026-12-08.json`: 56 function definitions with owner, SECURITY DEFINER and function configuration metadata. A lightweight scan found no obvious credential markers (password/secret/API-key/Bearer/private-key/JWT prefix); this is not a formal secret scan.
- `docs/schema-baseline/LIVE_ACL_DEFAULTS_EXTENSIONS_SEQUENCES_DEPENDENCIES_2026-12-08.json`: 7 extension versions/schemas; 2 schema ACLs; 42 relation ACL entries; 6 default-ACL entries; 4 sequence definitions/ownership links; 49 relation-to-relation dependencies; 56 function ACL entries.
- All three JSON extracts were fetched back from GitHub after creation to verify persisted content.
- The extraction covers the requested table-level privileges, default privileges, sequence settings/ownership, installed extension versions, and relation dependencies. It is still not a turnkey restore bundle: role definitions/memberships, grants on types and routines in full grantor/grantee form, event triggers, publications/subscriptions, policies on platform schemas, and routine-to-object dependency graph still need explicit review. Function source text can also contain application-specific constants; review before sharing outside this repository.
- No Production writes, migration execution, `db push`, role/ACL/Auth/Cron/Worker changes, or new paid infrastructure were performed.


## Types, views and platform event-trigger inventory — 2026-12-08
- Added `docs/schema-baseline/LIVE_TYPES_VIEWS_EVENT_TRIGGERS_ROUTINE_DEPENDENCIES_2026-12-08.json` (corrected and re-fetched after initial export): 38 named user-defined enum/composite/domain types with their labels/attributes/base types/constraints; 2 view definitions including options and owners; 6 enabled platform event triggers with owner, event/tag filters, handler identity and handler function definitions.
- The six event triggers are owned by `supabase_admin` and include platform handlers for GraphQL, pg_cron, pg_net and PostgREST DDL/drop watches. They are platform-managed: do not disable, replace, or reproduce them in an application migration.
- PostgreSQL dependency catalogs do not provide a complete executable dependency graph for all PL/pgSQL routine references; static text references and dynamic SQL are not comprehensively represented. The earlier relation-to-relation dependency list is only partial evidence, not a full restore ordering.
- The JSON file was fetched back from GitHub after correction; the type objects include schema/name identifiers. No Production writes, migration execution, `db push`, or changes to platform event triggers/roles/ACL/Auth/Cron/Worker.


## Expanded role and grant inventory — 2026-12-08
Added `docs/schema-baseline/LIVE_ROLE_MEMBERSHIPS_EXPANDED_GRANTS_2026-12-08.json`, extracted from live catalogs using SELECT-only queries:
- 15 non-built-in role metadata records (login/superuser/create-role/create-db/inherit/replication/BYPASSRLS/connection-limit flags; no password hashes or authentication secrets).
- 21 role-membership edges with grantor, ADMIN/INHERIT/SET options.
- 611 expanded relation privilege records; 136 function EXECUTE privilege records; 10 schema privilege records; 76 user-defined type privilege records.
- File was fetched back from GitHub and parsed to verify persisted JSON and expected record counts.
- This is a snapshot of grants/memberships, not a role-provisioning script. Never replay role attributes or memberships automatically: Supabase platform roles and grants are provider-managed and changing them can break platform services. No role, grant, ACL, Production object, Auth, Cron, or Worker setting was changed.
