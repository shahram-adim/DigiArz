# Migration replay-set reconciliation audit — 2026-12-02

- Repository: shahram-adim/DigiArz
- Branch: audit/56-asset-reconciliation-clean-2026-12-02
- Audited parent: 32610c355591733248ba79085dc253cf558a9e3c
- Source ledger snapshot: Supabase supabase_migrations.schema_migrations via read-only list_migrations snapshot
- Production mutations: none (read-only Git tree and committed manifest inspection).

## Verified counts

- Applied-ledger manifest entries: 55.
- Current `supabase/migrations/*.sql` files: 40.
- Logical filename matches between archive and live directory: 38.
- Exact Git blob matches among those logical matches: 0/38.
- Archived manifest hashes that do not match their archive blobs: 0/55.
- Ledger archive entries without a same-named live migration: 17.
- Live migrations without a same-named ledger archive entry: 2.

## Interpretation

- The recovered archive is internally intact: every archived SQL file's Git blob SHA matches its `ledger-manifest.json` entry.
- The recovered archive is **not** byte-identical to the current migration replay directory: none of the 38 logical filename matches share the same Git blob SHA.
- Seventeen archived ledger entries have no same-named file in `supabase/migrations/`; two live migrations have no same-named archive entry.
- These results establish a reconciliation gap, not which side is correct and not whether the local replay set would recreate Production. Do not copy recovered SQL into `supabase/migrations/`, rename versions, run `db push`, or edit the Supabase migration ledger based on this report.
- Resolve each mismatch against the live Production schema, migration ledger, dependency graph, grants/RLS, and actual function definitions. Require independent review and a disposable full replay plus rollback rehearsal before any deployment proposal.

## Archived entries lacking a same-named live migration

| Ledger version | Ledger name |
|---|---|
| 20261113153808 | `approved_wallet_defaults_fees_and_coin_reviews` |
| 20261113154323 | `assign_confirmed_super_admin` |
| 20261113154736 | `secure_admin_wallet_management` |
| 20261113154750 | `add_admin_role_probe` |
| 20261113154844 | `use_toman_units_in_admin_credit_ui` |
| 20261113154926 | `move_admin_privilege_logic_to_private_schema` |
| 20261115101709 | `create_exchange_asset_observations` |
| 20261115102729 | `schedule_iran_exchange_asset_sync` |
| 20261115102927 | `fix_exchange_sync_response_json_cast` |
| 20261115103227 | `auto_list_verified_exchange_assets` |
| 20261115103507 | `schedule_bit24_exchange_asset_sync` |
| 20261115105721 | `admin_exchange_asset_sync_monitoring` |
| 20261115105956 | `restrict_exchange_sync_worker_execution` |
| 20261116201639 | `auto_activate_verified_exchange_pairs` |
| 20261121045434 | `digiarz_backpressure_and_exchange_sync_bloat_guards` |
| 20261121045531 | `snapshot_pg_net_unlogged_queue_before_recovery` |
| 20261121050216 | `temporarily_throttle_exchange_asset_processors_20261121` |

## Live migrations lacking a same-named archived ledger entry

| Live migration |
|---|
| `20261116203000_add_kucoin_to_scheduled_market_price_refresh.sql` |
| `20261116203100_add_gateio_to_scheduled_market_price_refresh.sql` |

## Logical matches with different content hashes

| Ledger version | Archive blob | Live path | Live blob |
|---|---|---|---|
| 20261113161641 | `7ee139c0290038f36510fdb5582b7527bf931ad2` | `supabase/migrations/20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql` | `de09b1cd391790fcd9d94708a916cb41cd9ccc9f` |
| 20261113162051 | `77c9a95e014c8fc50019c6bcdd4e431ad439ace1` | `supabase/migrations/20261113162051_add_demo_take_profit_stop_loss_engine.sql` | `3360c21a69b7fae83a7f2494428367d1b7658e81` |
| 20261113162130 | `67ff3c4e69c945f361261bdd5abca08bc36ff45d` | `supabase/migrations/20261113162130_lock_market_price_during_conditional_execution.sql` | `0b582a4d4fee29770976f04761a2f681749a477c` |
| 20261113162154 | `06290a2d779543a9d8e5bfc31ad7785c83a31a1b` | `supabase/migrations/20261113162202_record_conditional_reservation_consumption.sql` | `2e4e1ae09a0db5251030a71bff5edb97af53454c` |
| 20261113162233 | `fab6beaf37bccde30e182c139722161dbbb8353b` | `supabase/migrations/20261113162244_index_conditional_execution_order_reference.sql` | `bd6b7927433273d3dae69ae68f8c33673feb3201` |
| 20261113163743 | `cf23c521d98d18da9bb252a990fa94a641fc2697` | `supabase/migrations/20261113170000_recover_stalled_crypto_asset_sync.sql` | `122db694d7979c631e8dc3196decc289d104afb8` |
| 20261113163947 | `efc4b35c35850d37a3092cb640a54dbcb690fe54` | `supabase/migrations/20261113171000_add_admin_curated_market_assets.sql` | `d236ab3f34ea194f18137d6d474cc6105fea8f8b` |
| 20261113164521 | `e68470ec3eb35336b2bc23ef1bc4575e60cf6e01` | `supabase/migrations/20261113172000_harden_admin_market_listing_access.sql` | `31adf046df44f04976d926280c062228db38c30e` |
| 20261113165725 | `b5523a6e5586c100010a103fc76785d6a7f36c25` | `supabase/migrations/20261113180000_add_admin_pair_activation_engine.sql` | `1473664435f7c70b100fbc7496a51cb3cadab8d0` |
| 20261113165747 | `5f3d1862e30275270616d74bd4b27b7f6221a576` | `supabase/migrations/20261113180500_fix_market_price_decimal_parser.sql` | `03484e05997364de4332e60de8f0222533646277` |
| 20261113165806 | `9331cf8a880b405ebdcbe24491bb6e4532defce1` | `supabase/migrations/20261113181000_show_live_prices_for_curated_assets.sql` | `56afc4506bfefdbadb62519e4b49d651c46dc8ca` |
| 20261113170056 | `3051bd3e23062e120b276f1c0c9284787a5f9c50` | `supabase/migrations/20261113182000_rate_limit_manual_market_refresh.sql` | `e2b81fb1fd0fbc5dce1e6858303204df84b8f882` |
| 20261113170216 | `884fa1694ac397bb9dd47912f5e3090531ed0e50` | `supabase/migrations/20261113183000_index_market_pair_admin_audit.sql` | `cec137963718fc5f4a31dff4ede71aa68b3c7fe3` |
| 20261113170328 | `af4d05c790c78598e0adb9d5ee55911d8eea0dfc` | `supabase/migrations/20261113184000_prevent_curated_ticker_collisions.sql` | `b0d3405946701e6bf82bd47aae26a784d1550a89` |
| 20261113173506 | `db84357735e79c03b554bff29a79d8cacd9a92d2` | `supabase/migrations/20261113190000_admin_on_demand_crypto_asset_refresh.sql` | `fab27f28da6ba24abdd2abbc05d0e20cca664f6f` |
| 20261113175312 | `9a706ed923a15fb7663d5bf53500fc5aa688c094` | `supabase/migrations/20261113175312_allow_existing_pair_in_admin_asset_listing.sql` | `a2c16790c7d881c95acfbb785120977d0cbb5090` |
| 20261113181827 | `a30f673bd2ba14954eeddb2d9af0b7a80c36ecbd` | `supabase/migrations/20261113181827_add_stop_limit_order_engine.sql` | `3f421c6380630d74b846cd66dc7b121786237c0f` |
| 20261114143035 | `9c9064fc9b953c38f04a0c1f004eb2fa45d3692f` | `supabase/migrations/20261114143035_get_my_order_reservations_rpc.sql` | `c105e6a900c901057ca21100eb62e55137aff20c` |
| 20261115125926 | `ce454e40a8947b34836134c52fc6cb89eb14d5d2` | `supabase/migrations/20261115125926_expand_market_price_precision_for_micro_assets.sql` | `9bc6432ea7786cc13a3f934ae50d464778df78d1` |
| 20261115130430 | `fac4210c92b496d4bf619e298c12d2a7306be74e` | `supabase/migrations/20261115130430_fetch_coin_gecko_market_price_overflow_ids.sql` | `760bc1df1c23f016c9790869e1fba53d99a4191f` |
| 20261115134357 | `b352ac09364bdc00b329ace4f6b01d7b13ff08db` | `supabase/migrations/20261115134500_add_kifpool_to_scheduled_exchange_asset_sync.sql` | `90b13f2ff1e39285a609eac9460c5685f9617bc8` |
| 20261115134855 | `d6843d2fa2b58063366886172478da95d08b5ee3` | `supabase/migrations/20261115134600_avoid_relisting_unchanged_exchange_asset_matches.sql` | `dd2aca75549355a265c21f7ea51522d5dc135d5f` |
| 20261115135818 | `b2be0fb64c71e32bfd30dd33df6c2d24f9b6f15c` | `supabase/migrations/20261115135818_prefer_kifpool_coingecko_id_with_exact_asset_name.sql` | `58cd9f230c90fc05aa2f5ebe698e750f3877ebdd` |
| 20261115140035 | `8df0b66d649833bd9c905a02ed1f5a109a822086` | `supabase/migrations/20261115140035_preserve_kifpool_exact_id_matches_in_unmatched_fallback.sql` | `a0714dd11a1e1e0c5d43b22bdfbe3017fc7e537d` |
| 20261115142131 | `255752ef8f5927c0f34debd98e67cb1dc97fa148` | `supabase/migrations/20261115142131_allow_verified_kifpool_legacy_name_aliases.sql` | `f504b43f9b41fc4288a8f0111fa404a101846a7a` |
| 20261115142357 | `ba38000e0784000446c7435ad2caea26dea31095` | `supabase/migrations/20261115142357_allow_verified_kifpool_kishu_short_name_alias.sql` | `7ba1d69e4f79339fa22fedeb4092e1036421c9f5` |
| 20261115142521 | `8bc26f6c97d2d5f3e0f20f419748b9d99398e220` | `supabase/migrations/20261115143000_allow_verified_kifpool_cfg_jup_exact_id_aliases.sql` | `e2c03641587e1b62b1ed8be273d8c7f442ddafa8` |
| 20261115142620 | `3921fb10a70bf475c21db30581b989d1c3903490` | `supabase/migrations/20261115143200_prioritize_exact_name_matches_for_kifpool_assets.sql` | `7c4c98946fd817805facc77c81450ca673a22c96` |
| 20261115143015 | `b47c46e10c0f4511ffd41240009197994d6fcc16` | `supabase/migrations/20261115145000_allow_verified_kifpool_rebrand_aliases.sql` | `b9c8b0b8ae253f7a9ec0958ae1e3341ac8959914` |
| 20261115143050 | `8da0ef3ff9737716dec3c7b3b3a53235faa8daee` | `supabase/migrations/20261115145500_allow_verified_kifpool_additional_name_aliases.sql` | `ca4496053ad4108900a4869bec445f93926b7520` |
| 20261115143223 | `59d6d59beb13b671aad9a2d3c75225b87ce7026d` | `supabase/migrations/20261115150000_allow_verified_kifpool_exact_id_name_aliases_batch.sql` | `536c005ad89709fe022f1173f5a7b773b9c846f3` |
| 20261115143450 | `e8b0a3b2720494303b5a7178e7ddd17647c9cdc6` | `supabase/migrations/20261115143450_allow_verified_kifpool_legacy_coin_id_transition.sql` | `3c6a440dd2bbf03fa1b4f58c884b1860c53f7dd3` |
| 20261115143827 | `6a2bd9075f229742ce4b8c7f32c7815b5bcb24ed` | `supabase/migrations/20261115143827_bound_stop_limit_invalid_reservation_retries.sql` | `b4995398a38dc781383ed1dac1a3c32114983087` |
| 20261116195749 | `b1c33d8de6113c3a8db29d0f7d238068b9dcb17e` | `supabase/migrations/20261116195749_fix_iran_exchange_sync_gzip_responses.sql` | `7f89d113b552896d91101b23e9b4c5b1742428fa` |
| 20261116195814 | `905404c9c087b3478a5c786e9de1240e9f3f91ef` | `supabase/migrations/20261116195814_deduplicate_iran_exchange_sync_rows.sql` | `35e40eb02171d8d8ee063b92861b488cb508285d` |
| 20261116200009 | `f2310c38d54d6427b3103e9c37697088ed762fdf` | `supabase/migrations/20261116200009_auto_list_unmatched_iran_exchange_assets.sql` | `901f6e3004a1fd51995ea159d840ce5b5b39dbeb` |
| 20261116203709 | `c6a87ad809b275eee5a2efa30721d13afd57c1ce` | `supabase/migrations/20261116203709_limit_primary_coingecko_batch_to_515_ids.sql` | `92196e0074700f85d927b0552a9677cd451fef1f` |
| 20261116205451 | `eb407a3e3cc2aabcb126ac7216f7f8fb7627f369` | `supabase/migrations/20261117130000_stagger_market_price_overflow_and_refresh_exchange_discovery.sql` | `7a07a23c1f36e98f5737032082e21485e8897cc3` |

## Safety boundary

PR #75 remains Draft and unmerged. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth permission change, or order-engine modification was performed.


## Addendum — archive coverage recheck, 2026-12-04

The recovered-migrations archive README now records **59 applied-ledger versions**. This supersedes the older 55-entry archive count in the audit snapshot above for archive coverage only.

Four Toman-related source snapshots were added from PR #76:
- `20261203120000_add_atomic_toman_market_history_writer.sql`
- `20261203121500_add_atomic_toman_refresh_lease.sql`
- `20261204103000_widen_toman_price_precision_preserve_view.sql`
- `20261204110000_add_vault_backed_toman_refresh_scheduler.sql`

Important provenance qualification: the Production migration ledger stores version/name metadata, not the original SQL bytes. The four added files were recovered from the PR #76 rollout branch; their byte-for-byte parity with the SQL actually applied in Production is **unverified**. They are archive evidence, not proof of deployed source.

The 55-entry comparison above remains the result of its original read-only snapshot. Its 40-live-file / 38-logical-match / 17-missing-archive-name / 2-live-only figures must **not** be presented as a freshly recomputed 59-entry comparison. A new read-only ledger snapshot and complete path/hash comparison are still required to establish updated counts.

Do not copy any recovered source into `supabase/migrations/`, rename migration versions, edit the Production ledger, or run `supabase db push`. Before any deployment proposal, perform a source-faithful, dependency-complete disposable PostgreSQL replay and rollback rehearsal, with independent review. No Production mutation was performed for this addendum.


## Fresh 59-version reconciliation — 2026-12-04 (read-only)

A new Production applied-ledger snapshot was retrieved with `list_migrations` and independently counted: **59 ledger rows**. The archive manifest contains **59 entries** and the recovered-migrations directory contains **59 SQL files**. The four Toman entries remain branch-recovered source snapshots whose exact deployed SQL parity is unverified.

A fresh GitHub directory comparison was performed between the 59 archive SQL files on `audit/56-asset-reconciliation-clean-2026-12-02` and the current `main` `supabase/migrations/` directory:
- Recovered archive SQL files: **59**
- Current main migration SQL files: **40**
- Exact filename overlaps: **18**
- Exact Git blob SHA matches among overlaps: **0**
- Same-filename files with differing Git blob SHAs: **18**
- Archive filenames absent from current main: **41**
- Current-main migration filenames absent from archive: **22**

These are exact filename and Git blob comparisons, not normalized-SQL equivalence checks. A differing blob SHA proves byte-level Git object difference, but does not by itself establish semantic difference; likewise different filenames may encode equivalent migrations or version/name drift. The 18 overlaps must be reviewed by SQL diff, and the 41/22 unmatched sets must be reconciled by version, ledger name, content fingerprint, and dependency—not copied or renamed automatically.

The earlier 55-entry / 38 logical-match figures above are historical results from their original snapshot and are superseded for current directory-coverage counts by this fresh comparison. The present comparison does not establish a safe replay order or a complete dependency graph.

**Replay status: NOT RUN.** No source-faithful disposable PostgreSQL instance is available through the current connected tools without provisioning additional infrastructure; no Supabase branch or paid compute was created. Static inventory and provenance checks only. Next safe task is SQL-content normalization/diff for the 18 same-name overlaps, then dependency mapping and a user-cost-neutral disposable PostgreSQL CI harness. No Production migration, SQL write, ledger edit, Cron/Worker change, Auth/RLS/ACL change, order-engine change, merge, or deployment was performed.


### First content-level check of a same-filename overlap — 2026-12-04

The highest-risk same-name overlap `20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql` was fetched from both the recovered archive and current `main`. The archive contains four leading provenance comments; after those four lines, its remaining **694 lines are byte-for-byte identical** to the complete 694-line current-main file. This explains one of the differing Git blob SHAs: the archive wrapper comments, not SQL body drift. This is a content-level result for **one file only**; it must not be generalized to the other 17 overlaps. The recovered file remains archival evidence and must not be replayed.


### Content-level comparison of all 18 same-filename overlaps — 2026-12-04

All 18 same-filename archive/main pairs were fetched and compared after removing full-line SQL comments and normalizing whitespace. Results:
- **14/18** have equal normalized SQL text (including the previously documented first file).
- **4/18** have normalized SQL differences and require manual review:
  - `20261113162051_add_demo_take_profit_stop_loss_engine.sql`
  - `20261113162130_lock_market_price_during_conditional_execution.sql`
  - `20261115125926_expand_market_price_precision_for_micro_assets.sql`
  - `20261115135818_prefer_kifpool_coingecko_id_with_exact_asset_name.sql`

This is a whitespace/comment-normalized textual comparison, not a SQL parser or semantic-equivalence proof. The four differing pairs may contain meaningful drift; do not overwrite either source. The 14 matching pairs have identical normalized text but still require provenance/dependency validation before any replay. No migration replay was run.


### Manual triage of the four initially flagged pairs — 2026-12-04

A token-level pass (remove full-line comments and whitespace; preserve SQL tokens and statement order) narrowed the four cases:

1. `20261113162051_add_demo_take_profit_stop_loss_engine.sql`: same token count/length, but statement order differs around `deactivate_my_account()` versus the function privilege statements / cron scheduling. Treat as **ordering drift; manual dependency review required**, not a byte-equivalent replay candidate.
2. `20261113162130_lock_market_price_during_conditional_execution.sql`: archive and main differ only by the final statement terminator in the recovered stored text; function body, including `FOR SHARE` on the market-price read, matches. This is **terminator-only textual variance**, not evidence of different function logic.
3. `20261115125926_expand_market_price_precision_for_micro_assets.sql`: substantive wrapper differences: recovered source has explicit `BEGIN;` / `COMMIT;` and `DROP VIEW public.market_prices_with_toman;`; main uses `DROP VIEW IF EXISTS` and omits the explicit transaction wrapper. The ALTER/CREATE/GRANT body otherwise aligns. **Do not substitute one for the other** without validating migration-runner transaction behavior and whether the view exists.
4. `20261115135818_prefer_kifpool_coingecko_id_with_exact_asset_name.sql`: token-level comparison after whitespace removal is equal; line-count and earlier normalized comparison discrepancies were formatting/line-wrap artifacts. Treat as **token-equivalent**, not a semantic or provenance proof.

No migration was executed and no Production state was changed. The 14/18 normalized-equality tally remains the broad comparison result; this triage refines the four exceptions but does not authorize replay. CI run `47346563355` was still in progress at the last status poll.


### Follow-up correction and CI status — 2026-12-04

A line-position check refined item 1 above: in the recovered file, the three function privilege statements precede `deactivate_my_account()`; in current `main`, `deactivate_my_account()` precedes those privilege statements. In both versions, `cron.schedule('digiarz-conditional-orders', ...)` remains the final statement. No direct SQL dependency between the account-deactivation function definition and those grants/revokes was found. This is ordering drift, not a demonstrated behavior change; transaction/failure-atomicity behavior still needs a controlled replay to prove.

The current-main precision migration's `DROP VIEW IF EXISTS` is more tolerant of an absent view than the recovered applied source's `DROP VIEW`. The available repository history does not establish whether the view existed immediately before this migration in the applied environment; therefore retain the precondition as **unverified**. The recovered file's explicit `BEGIN/COMMIT` and current-main file's lack of those statements are also not declared equivalent without confirming the actual migration execution wrapper.

CI run `47346563355` for commit `a794f07783b49a00a0a661d670a9fb74de808ec0` completed **successfully**. A newer run `47346773656` for commit `bbed2cd6acd098f7bc21e6fcee48316f21ae7dc6` was **in progress** at the last poll. These workflow checks use disposable PostgreSQL 17 for their listed regression scripts; they do not, by themselves, prove replay of the recovered migration archive. No Production migration or data mutation was performed.


## 2026-12-04 isolated replay harness extension

Added disposable PostgreSQL 17 CI replay coverage for both sides of the two previously triaged migration comparisons:

- The recovered and current `20261115125926_expand_market_price_precision_for_micro_assets.sql` sources are exercised with the View present (recovered source) and absent (current source). A negative case asserts that the recovered source fails when the View is absent and that the transaction leaves the original `numeric(28,8)` column and absent View unchanged.
- The recovered and current `20261113162051_add_demo_take_profit_stop_loss_engine.sql` sources are each replayed against a minimal isolated dependency fixture inside an explicit transaction wrapper. Assertions verify the conditional-order table, expected RPC signatures, and client read-only grants.

New fixture/assertion files:
- `supabase/tests/migration_replay_market_prices_setup.sql`
- `supabase/tests/migration_replay_market_prices_verify.sql`
- `supabase/tests/migration_replay_market_prices_rollback_verify.sql`
- `supabase/tests/migration_replay_conditional_setup.sql`
- `supabase/tests/migration_replay_conditional_verify.sql`
- `supabase/tests/migration_replay_conditional_rollback_verify.sql`

Workflow changes are in `.github/workflows/exact-decimal-tests.yml`. Latest branch head at this note: `ddcdf5be62c8a4483e64bed0ed27c0b72381d27f`; CI run `47347585142` was observed in progress, so no replay result is claimed yet. The explicit transaction wrapper validates rollback behavior under that wrapper; it does not independently prove the exact transaction policy used by the historical Supabase migration runner. The ordering difference in the TP/SL migration is not yet a separately injected mid-file failure test.

All execution targets are disposable CI PostgreSQL databases. No Supabase Production writes, migration replay, ledger edits, Cron/Worker changes, order-engine changes, merge, or deployment were performed.


### CI result — 2026-12-04

The isolated replay harness completed successfully in GitHub Actions run `47347585142` (commit `ddcdf5be62c8a4483e64bed0ed27c0b72381d27f`): overall conclusion `success`. Both newly added replay steps passed:
- `Replay recovered and current market-price migrations in disposable PostgreSQL`
- `Replay recovered and current TP-SL migration sources in isolated PostgreSQL`

This confirms the two source variants pass the stated fixture-based checks under the CI PostgreSQL 17 environment and explicit test setup. It does not establish historical production schema parity beyond the fixture, nor prove the exact transaction policy of the historical Supabase migration runner. No Production operation was performed.

## 2026-12-04 — TP/SL migration failure-injection rollback coverage

- The PR CI run for the preceding replay additions completed successfully: [47347962101 — SUCCESS](https://github.com/shahram-adim/DigiArz/actions/runs/47347962101), on commit `95b2c5c2e438dd5e67b20a603709fb9a20b33c8e`.
- Added a follow-up CI step that replays both the recovered and current `20261113162051_add_demo_take_profit_stop_loss_engine.sql` sources inside an explicit disposable-PostgreSQL transaction, then injects a deliberate division-by-zero failure after the migration statements.
- Each variant must fail specifically at the injected statement; the existing rollback verifier then asserts that `conditional_orders`, `deactivate_my_account()`, and the conditional placement RPC did not survive the rollback.
- This specifically tests rollback of the differing REVOKE/CREATE statement ordering under the explicit transaction wrapper used by this CI harness. It does **not** establish Supabase's historical migration-runner transaction policy or prove Production schema parity.
- The other reviewed differences remain classified as: `20261113162130` terminator-only around the same function body/row lock; `20261115135818` token-equivalent after whitespace normalization; and `20261115125926` still has a substantive DROP VIEW / transaction-wrapper difference already covered by separate positive/negative replay fixtures.
- No Production access or mutation was performed for this test. No migration ledger edits, Cron/Worker/order-engine changes, merge, or deployment.

### Follow-up source comparison — 2026-12-04

A fresh readback of both sides confirms `20261113162130_lock_market_price_during_conditional_execution.sql` is byte-format-normalized equivalent after comment/whitespace normalization (including the same function body and row-lock clause). The Kifpool identity migration `20261115135818_prefer_kifpool_coingecko_id_with_exact_asset_name.sql` remains token-equivalent after whitespace removal; formatting/line-wrap is the only observed difference. These are source comparisons, not Production replay claims.

### CI result confirmation — 2026-12-04

The three relevant GitHub Actions runs completed successfully with no failed steps:
- PR run `47348414266` on `1de7152d754d3d99de526dad06bbfa876a538610`
- push run `47348402292` on `1de7152d754d3d99de526dad06bbfa876a538610`
- push run `47348590048` on `430e2b32d96dc3559a3ae0d44e625b6c05289223`

This confirms the CI workflow, including the isolated TP-SL replay and injected-failure rollback checks, passed. It does not establish historical Supabase migration-runner transaction policy or authorize Production changes.

### Market-price precision migration rollback failure injection — 2026-12-04

Added a disposable PostgreSQL CI step for both recovered and current `20261115125926_expand_market_price_precision_for_micro_assets.sql` sources. It starts with the original `numeric(28,8)` column and an existing view, injects a deliberate division-by-zero failure before the recovered source's explicit `COMMIT` (and after the current source inside an explicit test transaction), then asserts the original column type and view are restored. This specifically tests atomic rollback behavior for the observed source differences: recovered uses explicit `BEGIN/COMMIT` and `DROP VIEW`; current uses `DROP VIEW IF EXISTS` without an explicit wrapper. The CI test is isolated and does not establish historical Supabase runner policy.
