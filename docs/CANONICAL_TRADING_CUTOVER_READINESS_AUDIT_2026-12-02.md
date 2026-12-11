# Canonical Trading Cutover Readiness Audit — 2026-12-02

**Status: BLOCKED — draft-only, not production-ready.** This document records a source audit of branch `audit/56-asset-reconciliation-clean-2026-12-02`. It does not authorize or perform a migration, merge, publish, cron change, worker change, or production write.

## Verified implementation boundary

- `canonical_demo_pairs`, canonical quotes, balances, orders, reservations, trades, conditional orders and Stop-Limit records are defined in the draft schema.
- Canonical market/limit entry RPCs and cancellation exist as draft SQL; a canonical limit worker, quote writer, TP/SL + sell Stop-Limit worker, and buy Stop-Limit draft also exist.
- The canonical quote writer explicitly requires integration into the existing CoinGecko refresh response path; that integration is not established by the SQL draft itself.
- The main `index.html` market list has a canonical pair metadata bridge, but the four UI entry paths (market, limit, conditional exit, Stop-Limit) remain on legacy ticker-keyed RPCs. The wallet UI still reads the legacy `wallets.balance_usdt` path. UI order listing, history, cancel and wallet refresh have not been cut over as one canonical lifecycle.
- The pair-candidate sync trigger and seed currently admit only `bit24`, `kifpool`, and `tabdeal`. This is not yet the full requested exchange universe and cannot substantiate importing every asset from all requested Iranian exchanges.

## Blocking safety findings

1. **Mixed reservation accounting is unsafe.** Canonical buy entry/worker SQL uses `wallets.balance_usdt` while calculating held USDT from `canonical_order_reservations`. Until legacy `order_reservations` are reconciled or both engines are isolated behind a single authoritative reservation ledger, canonical and legacy open orders can compete against the same wallet balance. Do not expose canonical buy placement in the current UI.
2. **Balances are split across ledgers.** Canonical base-asset balances are in `canonical_asset_balances`; the current UI still reads legacy wallet/asset balance data. A partial RPC-only cutover could show one balance while the canonical engine reserves another. No such partial cutover is approved.
3. **Lifecycle is incomplete at the UI boundary.** Market/limit/conditional/Stop-Limit submission, wallet refresh, open orders, cancellation and trade history must switch together and be tested against one pair_id-based identity.
4. **Conditional coverage is incomplete.** The current conditional-exit draft is sell-only. Buy-side TP/SL conditional behavior needs an explicit specification and integration tests; Stop-Limit buy support is a separate draft and does not fill that gap.
5. **Quote refresh is not yet an end-to-end live path.** The CoinGecko-ID quote writer needs source-faithful integration and tests proving stale/out-of-order responses cannot refresh tradability.
6. **Exchange inventory coverage is incomplete.** Current canonical candidate sync is limited to Bit24, KifPool and Tabdeal. Other requested exchanges (including Aban Tether, Wallex, Sarmayex, Raastin and others) require source adapters, identity reconciliation and fixtures before their assets can be counted as imported or tradable.
7. **Independent review and rollout evidence are absent.** No PR reviews or review threads are recorded at this audit point. A disposable source-faithful schema/RPC harness, ACL/RLS/dependency audit, migration-ledger reconciliation, rollback rehearsal and independent review remain release gates.

## Required order of work

1. Reconcile both legacy and canonical wallet/reservation accounting, define one authoritative available-balance calculation, and add concurrency tests covering legacy and canonical orders competing for the same funds.
2. Complete canonical wallet/balance/open-order/history/cancel APIs and tests before changing any UI order-entry path.
3. Integrate CoinGecko-ID quote ingestion into the existing refresh flow without changing Cron cadence or the existing order engine; test stale and reordered responses.
4. Complete buy/sell conditional semantics and all order lifecycle workers in disposable PostgreSQL tests.
5. Expand exchange adapters and source fixtures, then reconcile every candidate by canonical asset ID; ambiguous or unmatched rows remain excluded.
6. Switch the UI atomically to pair_id-based market, order, balance, reservation, cancellation and history paths, with regression tests for duplicate tickers.
7. Obtain independent review, verify migration ledger/ACL/RLS/dependencies, rehearse rollback, and only then request separate explicit authorization for any production cutover.

## Release guard

Until every gate above passes and the owner separately authorizes it, keep PR #75 Draft and unmerged. Do not apply draft SQL, enable candidate pairs, alter production data, change Auth/RLS/roles, or modify any Cron/worker schedule. The existing limit-order engine must remain untouched.


## تازه‌سازی زندهٔ Supabase — 2026-12-02، حدود 11:17 UTC (فقط SELECT/catalog)

- Migration ledger زنده: **55 نسخهٔ اعمال‌شده**؛ آخرین نسخه `20261121050216` با نام `temporarily_throttle_exchange_asset_processors_20261121`. آرشیو SQL بازیابی‌شدهٔ PR صرفاً شواهد است و به معنی replay یا تطبیق نهایی نیست.
- شمارش زنده: `crypto_assets=19,054`، `demo_trading_pairs=422`، `market_prices=1,050`، `admin_market_listings=1,219` و **1,185** شناسهٔ یکتای فعال و matched در سه منبع Bit24/Kifpool/Tabdeal.
- در Production هیچ‌یک از `canonical_demo_pairs`، `canonical_market_quotes`، `canonical_asset_balances`، RPC بازار canonical یا worker سفارش Limit canonical وجود ندارد. پس کد canonical فعلی فقط Draft است و نمی‌تواند از رابط زنده فراخوانی شود.
- تعریف واقعی Production برای `execute_demo_trade` و `place_limit_order` دوباره با `pg_get_functiondef` خوانده شد: هر دو موجودی USDT را از `wallets.balance_usdt` می‌خوانند و فقط رزروهای `public.order_reservations` را از آن کم می‌کنند. در مقابل، RPCهای Draft canonical رزروهای `canonical_order_reservations` را می‌خوانند. چون هر دو موتور به همان `wallets.balance_usdt` دست می‌زنند، دو دفترکل رزرو می‌توانند موجودی قابل‌خرج مشترک را دوبار تخصیص دهند؛ این ریسک با snapshot منبع زنده تأیید شد، نه صرفاً حدس از کد Draft.
- نتیجهٔ ایمنی: پیش از هر cutover باید یک مدل escrow/available-balance مشترک برای رزروهای USDT و تمام مسیرهای legacy و canonical طراحی و در تست‌های هم‌زمان دو نشست اثبات شود. به‌روزرسانی یک‌طرفهٔ canonical کافی نیست؛ تا آن زمان مسیرهای سفارش UI باید از canonical RPC دور بمانند.
- بررسی Supabase Advisors در همان بازه: 2 تابع SECURITY DEFINER قابل اجرا برای anon، 23 مورد برای authenticated، حفاظت رمز عبور افشاشده غیرفعال، 11 هشدار RLS initplan، 15 مورد RLS-enabled بدون policy (INFO)، 9 FK بدون index، 2 جدول backup خصوصی بدون PK و 11 unused index. این‌ها یافته‌های موجود در Production هستند و در این مرحله هیچ‌کدام تغییر داده نشدند؛ هر تغییر Auth/RLS/grant نیازمند بررسی مجزا و مجوز انتشار است.
- Health advisor در این snapshot هیچ lint فعالی گزارش نکرد. این نتیجه جایگزین تست بار، بررسی منابع یا بازبینی امنیتی مستقل نیست.
- تمام این بررسی‌ها SELECT/catalog-only بودند؛ هیچ DDL/DML، migration، balance/order change، cron/worker invocation یا تنظیم Auth/RLS انجام نشد.


## Follow-up verification — shared USDT escrow and wallet summary adapter (2026-12-02)

This section supersedes blocking finding 1 above for the current Draft branch only:

- A private shared-reservation aggregate now counts outstanding USDT reservations from both `order_reservations` and `canonical_order_reservations`. Both legacy and canonical entry/worker Draft paths use the shared wallet-row lock and aggregate before spending.
- Disposable PostgreSQL integration and two-session race tests prove that legacy and canonical entries cannot each reserve the same wallet funds concurrently; worker tests verify that one engine cannot spend funds reserved by the other.
- CI run [#3299](https://github.com/shahram-adim/DigiArz/actions/runs/46899165415) passed all 41 steps, including the shared escrow integration and race checks.
- An authenticated-only Draft RPC, `get_my_demo_wallet_summary()`, now reports wallet balance, total reserved, available and over-reserved state. The browser adapter validates its decimal invariants without floating-point arithmetic. Its new integration assertion was corrected in commit `099782f78821166658aebb6783cc50136ece76c4`; CI run [#3307](https://github.com/shahram-adim/DigiArz/actions/runs/46901059013) is still running and is not yet a passing release result.
- This is not a Production fix: no SQL was applied to Production, and the UI must not call the new wallet RPC until an explicitly approved migration exists.

Remaining release blockers are unchanged: the main UI still uses legacy ticker-keyed entry, wallet, order, cancellation and history paths; canonical and legacy base-asset balance/history presentation is not atomically unified; quote ingestion is not fully integrated end-to-end; exchange discovery coverage is incomplete; source-faithful DDL/ACL/RLS/dependency and migration-ledger reconciliation plus independent review remain outstanding. Keep all canonical pairs disabled and PR #75 Draft/unmerged.


## CI #3307 final result — 2026-12-02

- Run [#3307](https://github.com/shahram-adim/DigiArz/actions/runs/46901059013) completed with **SUCCESS: 41/41 workflow steps** on commit `099782f78821166658aebb6783cc50136ece76c4`.
- The run passed exact-decimal and browser integration, the 56-asset identity/quote checks, the 1,182-candidate disposable inventory rehearsal, shared legacy/canonical USDT escrow integration and entry race, atomic widening rollback/lock-timeout checks, Market/Limit/Stop-Limit/TP-SL isolated lifecycle tests, two-session worker/cancellation races, Toman history concurrency, duplicate-ticker Limit RPC checks, and source-pinned quote-refresh rehearsal.
- This validates the tested Draft SQL and disposable PostgreSQL harness only. It does not deploy the SQL, make the canonical schema/RPCs available in Production, or enable candidate pairs.
- The current UI still invokes legacy ticker-based order-entry, wallet, order-list, cancellation and history paths. A partial switch is explicitly blocked by `tests/canonical-ui-cutover-guard.test.js`; the canonical wallet summary RPC must not be called by the live UI before an approved migration.
- The next implementation gate remains an atomic `pair_id` UI lifecycle (market selection/chart identity, all order entry types, wallet and base balances, legacy+canonical open orders/history, and type-aware cancellation), followed by browser integration and duplicate-ticker regression tests. Buy-side TP/SL conditional support, full exchange-source coverage, production-faithful DDL/ACL/RLS/dependency and migration-ledger reconciliation, rollback rehearsal and independent review remain release blockers.
- PR #75 remains **open / Draft / unmerged**. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth change was performed.



## Latest verification and live UI call-site audit — 2026-12-02

- CI run [#3309](https://github.com/shahram-adim/DigiArz/actions/runs/46901762170) completed with **SUCCESS: 41/41 workflow steps**. The run completed the two-session Limit worker/cancellation, TP-SL execution/cancellation and Stop-Limit child execution/cancellation races; the captured-Production Stop-Limit trigger-versus-cancel race; parent/child lifecycle; invalid-reservation retry; TP-SL lifecycle; atomic Toman history concurrency; duplicate-ticker Limit RPC; and source-pinned quote-refresh rehearsal. No failed steps were reported.
- A fresh read of `index.html` confirms the bridge currently attaches canonical pair identity to eligible market rows, but the live trading lifecycle is still legacy/ticker-keyed: `trade()` reads `market_prices` by symbol and calls the legacy market entry RPC; `placeLimitOrder()`, `placeConditionalExitOrder()`, and `placeStopLimitOrder()` call legacy symbol-based RPCs; `loadWallet()` reads `wallets.balance_usdt` directly; open orders and cancellation use legacy `orders`/RPCs; history reads legacy `trades`. The canonical adapter already exposes pair_id-only placement, wallet summary, balances, open orders, history and cancellation APIs, but these APIs are not wired into the live UI.
- The current form model also exposes only sell-side TP/SL conditional exits; canonical buy-side conditional semantics are not implemented. Stop-Limit buy/sell Draft support is separate and does not close this conditional-order gap.
- PR review submissions and inline review threads were checked again: both lists are empty. Independent review remains outstanding.
- Consequently, no claim is made that the UI cutover or all-assets tradability is complete. The remaining release gates are: implement and test the complete atomic pair_id UI lifecycle (including legacy-history preservation and engine/type-aware cancellation); add buy-side conditional semantics or explicitly exclude that feature from the release scope; complete source-faithful Production DDL/ACL/RLS/trigger/dependency and migration-ledger reconciliation; complete exchange-source ingestion coverage; obtain independent review; rehearse rollback.
- PR #75 remains open / Draft / unmerged. This commit is documentation-only. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth change, or order-engine modification was performed.


## Verification after latest audit commit — 2026-12-02

- CI run [#3310](https://github.com/shahram-adim/DigiArz/actions/runs/46902181839) completed with **SUCCESS** on HEAD `899f2dca78cc4a4e4d27f8e476d897ef5439bc79`.
- Re-read of the live UI call sites confirms that `trade()`, `placeLimitOrder()`, `placeConditionalExitOrder()`, and `placeStopLimitOrder()` still invoke legacy ticker-keyed RPCs; `loadWallet()` reads `wallets.balance_usdt`; `loadOpenOrders()` reads legacy `orders`; `loadHistory()` reads legacy `trades`; and `openChart(symbol)` accepts ticker only.
- The canonical adapter is present and exposes pair_id-only placement, wallet summary, canonical balances, open orders, history and cancellation. These methods are not yet wired into the live UI. The UI guard intentionally rejects partial cutover.
- Production catalog evidence recorded above states that canonical schema/RPCs are absent in Production. Therefore enabling these methods from the live UI now would fail and/or risk inconsistent balances/history. No such wiring or production change was made.
- Remaining hard gates: (1) deployable, source-faithful canonical schema/RPC plus shared-escrow compatibility after explicit authorization; (2) atomic UI lifecycle including mixed legacy/canonical history and engine-aware cancellation; (3) buy-side conditional semantics; (4) quote refresh and full requested exchange-source coverage; (5) complete DDL/ACL/RLS/dependency + migration-ledger audit and rollback rehearsal; (6) independent review.
- PR #75 remains open / Draft / unmerged. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth change, or order-engine modification was performed.


## Follow-up verification — CI #3311 (2026-12-02)

- Workflow run [#3311](https://github.com/shahram-adim/DigiArz/actions/runs/46902617057) completed with **SUCCESS (41/41 steps)** on commit `685b5b3993ce4ec45a8ccd86c7ac02d0ca0c27dd`.
- The run passed exact-decimal/browser integration, 56-asset canonical identity and quote checks, 1,182-candidate disposable inventory rehearsal, duplicate-ticker Market/Limit/TP-SL RPC checks, shared legacy/canonical USDT escrow and entry race, atomic widening rollback/lock-timeout, Limit/Stop-Limit/TP-SL lifecycle tests, worker/cancellation two-session races, Toman history concurrency, and source-pinned quote-refresh rehearsal.
- This is test-harness evidence only. It does not deploy canonical schema/RPCs to Production, switch the live UI, or prove that every requested Iranian exchange has been reconciled and is tradable.
- Current UI cutover blockers remain: live ticker-keyed entry/chart/cancel/list/history paths; canonical adapter not wired into the live UI; mixed legacy/canonical history and engine-aware cancellation; buy-side conditional semantics; full exchange source coverage; production-faithful DDL/ACL/RLS/dependency and migration-ledger audit; rollback rehearsal; independent review.
- PR #75 remains open, Draft, and unmerged. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth permission change, or order-engine modification was performed.


## CI #3313 and chart ambiguity guard — 2026-12-02

- GitHub Actions run [#3313](https://github.com/shahram-adim/DigiArz/actions/runs/46903039530) completed **SUCCESS (41/41 steps)** on commit `631e51010fc19e578a51af69abafe3b02731ceff`.
- A follow-up UI safety correction now enables chart-page Buy/Sell controls only when exactly one market row matches the selected ticker and that row is neither auto-discovered nor marked `identity_ambiguous`. This closes a presentation-level gap where chart controls could appear enabled even though the order RPCs already rejected ambiguous symbols.
- Regression assertions were added to `tests/canonical-ui-cutover-guard.test.js` for exactly-one-row and non-ambiguous chart gating.
- The chart remains ticker-addressed, and the live order/wallet/history/cancellation lifecycle remains legacy. This is a narrow fail-closed UI correction, not the canonical pair_id cutover.
- The two code/test commits following #3313 require a fresh CI run before this correction is considered verified.
- PR #75 remains Draft and unmerged. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth permission change, or order-engine modification was performed.


## Migration archive integrity gate and fresh inventory check — 2026-12-02

- Re-read Supabase migration ledger with read-only metadata access: **55 applied versions** remain present; no migration was applied or edited.
- Re-read the three-exchange active+matched inventory with a SELECT-only query. Current counts remain Bit24 **146 total / 93 with a pair / 53 without**; Kifpool **1,120 / 371 / 749**; Tabdeal **180 / 99 / 81**. These per-exchange counts overlap and must not be summed into unique assets.
- Added `supabase/recovered_migrations/ledger-manifest.json`, a metadata-only mapping of all 55 applied versions to the recovered SQL archive filenames and Git blob hashes. Added `tests/recovered-migration-archive-guard.test.js` to verify version uniqueness/order, all 55 files present, and immutable archive blob hashes during CI. This protects the recovered evidence archive; it does not make the archive replayable or resolve migration drift by itself.
- The 1,182-candidate scale fixture remains a disposable scale rehearsal. It synthesizes enough fixture assets to reach 1,182 and must not be described as a source-faithful import of all 1,182 live exchange IDs.
- Latest previously completed code CI remains [#3316](https://github.com/shahram-adim/DigiArz/actions/runs/46903664227), **SUCCESS (41/41)** on commit `fadaf6ebf5e198ff0f2fb9c7580e00875165c0ff`. The new archive-integrity test is after that run and requires a fresh CI result on the current head.
- Current Production remains ticker-keyed: 799 of 1,185 unique exchange-observed active+matched assets across the three sources have no legacy pair (Bit24 53, Kifpool 749, Tabdeal 81; overlap means the unique total is not the sum). Canonical pair candidates and trading paths remain Draft-only.
- PR #75 remains open / Draft / unmerged. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth permission change, or order-engine modification was performed.


## Recovered migration archive guard — CI verification — 2026-12-02

- The first archive-guard run, [#3317](https://github.com/shahram-adim/DigiArz/actions/runs/46904661119), caught a JavaScript regex syntax error in the new test itself. The test was corrected; no application or database code was implicated.
- Follow-up run [#3318](https://github.com/shahram-adim/DigiArz/actions/runs/46904725230) completed **SUCCESS (41/41 steps)** on code commit `078680cecb5f7a1bf6216f787d81a618322c7190`. The archive integrity guard ran as part of the exact-decimal/browser test step and passed; all PostgreSQL lifecycle, shared escrow, race, rollback, quote and inventory fixture steps also passed.
- The manifest records 55 applied migration versions and their archived Git blob hashes. This proves integrity of the committed evidence archive against the manifest; it does not prove that the local `supabase/migrations/` replay set is reconciled or safe to deploy.
- Current branch head also contains a subsequent documentation-only commit `b4552f63e7d92626b896c4c3e859114ee81a442a`; a fresh CI run on that exact head is still required for final-head confirmation.
- Production inventory remains 1,185 unique active+matched assets, 386 with legacy pairs, 799 without; 1,182 have valid display symbols for disabled canonical candidate admission and 3 remain held out. No new pair was activated.
- PR #75 remains open / Draft / unmerged. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth permission change, or order-engine modification was performed.


## Final-head verification — CI #3320 — 2026-12-02

- Workflow [#3320](https://github.com/shahram-adim/DigiArz/actions/runs/46905109901) completed **SUCCESS (41/41 steps)** on the exact branch head `4e2e64b1259260fc2b4d92eeae079156ab894272`.
- The recovered-migration archive manifest/test are included in this run; exact-decimal/browser integration, PostgreSQL arithmetic, 56-ID matrix, 1,182-candidate scale rehearsal, collision harness, shared escrow, widening rollback/lock-timeout, Market/Limit/TP-SL/Stop-Limit lifecycle and two-session races, Toman history concurrency, and source-pinned quote refresh all passed.
- This confirms the branch's Draft test suite and archive integrity only. It does not reconcile the live migration replay set, implement the pair_id UI cutover, create/enable Production pairs, or make all 1,182 candidates tradable.
- Fresh read-only Production inventory remains: 1,185 unique active+matched IDs, 386 with legacy pairs, 799 without; 1,182 pass the display-symbol candidate filter and 3 are held out. No ambiguous exchange-market key was found in the current active+matched observation snapshot; 28 ticker groups are duplicated.
- PR #75 remains open / Draft / unmerged; independent review is still absent. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth permission change, or order-engine modification was performed.


## Production-derived full-inventory fixture added — 2026-12-02

- Captured a SELECT-only snapshot of the actual active+matched Bit24/Kifpool/Tabdeal inventory: **1,185 unique assets and 1,745 distinct exchange market observations**. The fixture contains public asset/source metadata only; no users, balances, orders, secrets, or financial records.
- Added `supabase/tests/canonical_full_inventory_production_snapshot.sql`. In a disposable PostgreSQL database it clears only the synthetic canonical fixture rows, reloads the 1,185 real inventory IDs and 1,745 market observations, and exercises the candidate-admission triggers. It asserts 1,182 disabled canonical pairs, 1,741 source aliases, 28 duplicate ticker groups, exact per-exchange asset/market counts, and that the three held-out identities (MAG7.SSI, USDT/Tether, and $WELL) are not admitted as base pairs.
- Updated the CI workflow to run this Production-derived snapshot instead of relying solely on the synthetic 1,182-row scale fixture. The synthetic scale SQL remains available as a separate stress fixture.
- This is a more representative disposable rehearsal, not a Production import or pair activation. GitHub Actions run [#3324](https://github.com/shahram-adim/DigiArz/actions/runs/46906777996) completed SUCCESS (41/41 steps) on the exact commit `4ebeecca79ef6b0ce05155573d44d11886aceb32`, validating this Production-derived snapshot fixture in disposable PostgreSQL.
- No Production write, migration, pair activation, Cron/Worker/Auth change, merge, or deployment was performed.


## Canonical UI adapter lifecycle read coverage — 2026-12-02

- Extended `src/canonical-pair-trading.js` with `listAllOrders`, `listConditionalOrders`, and `listStopLimitOrders`; Stop-Limit results now return their parent and child order snapshots linked by canonical order IDs and retain `pair_id` / CoinGecko identity. `listOpenOrders` already includes `order_type`.
- Added adapter regression coverage for conditional parent association, Stop-Limit parent/child linkage, and canonical order-type reads in `tests/canonical-pair-trading.test.js`.
- This closes a missing read-adapter capability only. The live UI still reads the legacy ticker-keyed ledgers and calls legacy RPCs. The adapter is not yet wired into the visible order forms, wallet, order lists, cancellation, history or balances; the canonical backend is still Draft-only and all candidate pairs remain disabled.
- The atomic cutover remains blocked until all read/write paths can switch together, the SQL draft is production-faithful and reviewed, and rollback is rehearsed. No Production migration/write, pair activation, merge, publish, or Cron/Worker/Auth permission change was performed.

## Final-head CI verification — run #3330 — 2026-12-02

- GitHub Actions workflow [#3330](https://github.com/shahram-adim/DigiArz/actions/runs/46939194976) completed **SUCCESS** on the exact branch head `f502164303fca4d13a39a62812fad55f841bc2b6`.
- The `exact-decimal` job completed successfully, including browser/static integration checks, PostgreSQL arithmetic and Toman regressions, 56-asset identity and lifecycle rehearsals, the Production-derived 1,185-asset inventory fixture, shared USDT escrow and two-session race checks, exact-decimal preflight/lock-timeout/rollback checks, and Market/Limit/Stop-Limit/TP-SL lifecycle coverage.
- This is a successful Draft CI verification only. It does not complete the visible UI `pair_id` cutover, reconcile/deploy Production migrations, enable canonical pairs, or make all assets tradable.
- PR #75 remains open / Draft / unmerged. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth permission change, or order-engine modification was performed.


## Live Production catalog recheck — 2026-12-02 (read-only)

- Supabase project `gfoaubfilhttnwjykaox` reports `ACTIVE_HEALTHY` on PostgreSQL 17.11.
- A direct read-only catalog query confirms all six canonical relations are absent in Production: `canonical_demo_pairs`, `canonical_market_quotes`, `canonical_demo_orders`, `canonical_order_reservations`, `canonical_asset_balances`, and `canonical_demo_trades`.
- The live migration ledger remains exactly **55 applied versions**, latest `20261121050216`. No canonical cutover migration is recorded.
- The current branch HEAD `e7aa135c7ce25203eb64fd8058e7b616a2a724fc` has no associated `push` or `pull_request` workflow run in the current GitHub Actions lookup. CI #3330 is successful on its earlier implementation commit `f502164303fca4d13a39a62812fad55f841bc2b6`, not on this docs-only HEAD.
- The live UI call-site and guard test still confirm that all four order-entry paths, wallet reads, order/history reads and cancellation remain legacy/ticker-keyed. No safe partial pair_id switch is possible while the Production canonical relations are absent.
- Release decision: **do not apply the Production migration yet**, despite the owner's explicit migration authorization. The requested cutover is not implementation-ready: the live UI lifecycle is not wired atomically, latest-head CI is absent, and independent review is absent. Authorization does not waive these technical safety gates.
- This recheck used only project metadata, catalog inspection and GitHub reads. No SQL DDL/DML, migration, balance/order write, Cron/Worker/Auth/RLS change, merge, or publish was performed.


## 2026-12-03 — Fresh Production and exact-head verification (read-only)

- GitHub branch head at the start of this check: `3cc9b59a20e1e9394e0269c56869c36bd1523fa1`.
- Exact-head GitHub Actions results: Push run [#3357](https://github.com/shahram-adim/DigiArz/actions/runs/46964892052) and Pull Request run [#3358](https://github.com/shahram-adim/DigiArz/actions/runs/46964904066) both completed with conclusion `success`. These validate the branch's current Draft test workflow, not Production readiness.
- Fresh Supabase project metadata: `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.018, region `us-west-2`.
- Fresh SELECT-only Production counts: `crypto_assets=19,054`, enabled legacy `demo_trading_pairs=422`, `market_prices=1,050`, and `admin_market_listings=1,219`.
- A fresh catalog check found **zero** canonical relations among the eight expected canonical tables and **zero** public `place_canonical_*` entry RPCs. The Production UI therefore cannot call the Draft canonical adapter.
- Fresh `list_migrations` still reports exactly **55 applied versions**, latest `20261121050216`. The migration ledger is not reconciled for a canonical cutover; do not apply the draft SQL or run `supabase db push`.
- A fresh PR review check found no submitted reviews and no inline review threads. Independent review remains outstanding.
- The live `index.html` still calls legacy ticker-keyed market, Limit, conditional, Stop-Limit, wallet, open-order, cancellation and history paths. The canonical adapter is loaded and market rows receive a pair identity bridge, but the complete UI lifecycle has not been switched.
- Release decision remains **BLOCKED**. Required gates: implement and test the atomic `pair_id` UI lifecycle; unify legacy/canonical base-asset balance and reservation semantics; complete buy-side TP/SL conditional behavior; prove source-faithful quote refresh; reconcile the full migration/DDL/ACL/RLS/trigger/dependency state; complete exchange-source ingestion coverage; obtain independent review; rehearse rollback.
- This check used GitHub reads and Supabase project metadata, migration listing and SELECT/catalog queries only. No DDL/DML, migration, balance/order write, pair activation, Cron/Worker/Auth/RLS change, merge, or publish was performed. The existing limit-order engine and schedules remain untouched.


## Exact PR-head CI confirmation — 2026-12-03

- Re-read PR #75 from GitHub: it remains **open / Draft / unmerged**, targeting `main`, at head `d4f92a7454c70a4477236f27500c4c32127caaeb`.
- Pull-request workflow run [#46969821935](https://github.com/shahram-adim/DigiArz/actions/runs/46969821935) for that exact head completed with **SUCCESS**. The `exact-decimal` job completed **42/42 steps**, with no failed steps.
- Passing coverage includes browser/static integration, PostgreSQL exact-decimal and Toman regressions, canonical pair identity and relational constraints, 56-asset lifecycle/quote checks, Production-derived 1,185-asset fixture rehearsal, shared legacy/canonical USDT escrow and two-session placement race, Market/Limit/TP-SL/Stop-Limit lifecycle tests, worker/cancellation concurrency, and migration rollback/lock-timeout rehearsals.
- This is Draft/disposable-CI evidence only. It does not create Production canonical tables/RPCs, switch the visible UI from ticker-keyed ledgers, activate assets, reconcile the migration replay set, or constitute independent SQL/security review.
- Corrected step count: the verified job contains **42 steps** (not 40).
- PR #75 remains blocked from merge/deployment. No Production migration/write, pair activation, merge, publish, Cron/Worker/Auth/RLS change, or order-engine modification was performed.


## Follow-up verification — 2026-12-03

- Exact PR-head documentation commit `f02598bcce1921a4e177e4cb79eaae08d9787e08` now has Pull Request workflow [#46971429579](https://github.com/shahram-adim/DigiArz/actions/runs/46971429579) completed **SUCCESS**; the `exact-decimal` job completed with no failed steps. This confirms the documentation commit preserves the Draft test suite; it is not evidence that the missing UI cutover has been implemented.
- Fresh read-only Supabase catalog recheck: canonical table count **0**, canonical public RPC count **0**, enabled legacy pairs **422**, `market_prices` rows **1,050**, `admin_market_listings` rows **1,219**. Migration ledger remains **55** versions, latest `20261121050216`.
- Reconfirmed that the conditional-exit SQL draft explicitly supports **sell exits only**; buy-side TP/SL is not enabled. The visible UI still uses ticker-keyed legacy order, wallet, reservation, cancellation and history paths.
- PR #75 remains open / Draft / unmerged. The release gates remain: atomic UI pair_id lifecycle; shared base-asset balance and reservation semantics; buy-side TP/SL; source-pinned quote refresh; full migration/DDL/ACL/RLS/trigger/dependency reconciliation; exchange-source ingestion coverage; independent review; rollback rehearsal.
- No Production DDL/DML, migration, order/balance write, pair activation, Cron/Worker/Auth/RLS change, merge, publish, or order-engine modification was performed.


## Fresh Supabase read-only verification — 2026-12-03 (follow-up)

- Project metadata: `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.018`, region `us-west-2`.
- Fresh `list_migrations`: exactly **55** applied versions; latest `20261121050216`. No canonical cutover migration is recorded.
- Fresh `list_tables` across `public` and `private`: **34** listed tables; **zero** canonical relations. The live core remains ticker-keyed (`wallets`, `orders`, `trades`, `asset_balances`, `market_prices`, `demo_trading_pairs`, `order_reservations`, `conditional_orders`).
- Supabase issue checks report security, performance and health checks complete. Warning findings include: two `SECURITY DEFINER` public functions executable by `anon` (`get_admin_market_listings()` and `get_exchange_discovered_market_assets()`); 23 authenticated-executable `SECURITY DEFINER` functions; leaked-password protection disabled; and 11 RLS init-plan performance findings.
- Read-only `pg_proc` inspection confirms both anon-callable functions have `EXECUTE` granted to `anon`, `authenticated` and `service_role`. Their current result sets are curated/discovered asset and market metadata; this check does not establish that the grants are unintended. Preserve current behavior until an independent reviewer confirms the intended public/admin access contract and exact grants.
- No Auth, RLS, function grant, DDL, DML, migration, pair activation, Cron/Worker, merge or deployment setting was changed. Do not treat these warnings as permission to alter Production security settings.
- Release remains blocked by the atomic pair_id UI lifecycle, base-asset balance reconciliation, buy-side conditional semantics, source-pinned refresh and exchange coverage, migration replay-set reconciliation, independent review and rollback rehearsal.


## Correction — conditional order scope as of 2026-12-03

The earlier notes above that say all buy-side Stop-Limit behavior is unsupported are superseded by the Draft implementation added before this checkpoint:

- `supabase/drafts/2026-12-02_canonical_stop_limit_buy_v2.sql` implements pair_id-based buy and sell Stop-Limit placement, reservation transfer to the child limit order, execution and cancellation lifecycle.
- `supabase/tests/canonical_stop_limit_buy_v2_integration.sql` exercises buy-side reservation in USDT, parent-to-child transfer, four-slice fills, invalid trigger/limit relationships, and partial-fill cancellation/history reconciliation.
- The current PostgreSQL 17 CI workflow executes this integration file in its canonical demo-trading rehearsal. Exact-head run `47039115669` passed.
- **Still unsupported:** buy-side TP/SL conditional exits. The existing conditional-exit draft is intentionally sell-side only for spot long-position exits. Do not silently add buy TP/SL without specifying whether it represents short-position cover, a new buy entry, or margin/futures behavior. If launch scope remains spot-only, explicitly exclude buy-side TP/SL from the release contract; otherwise define and test the position/reservation semantics first.

This correction does not change the remaining release gates: atomic UI pair_id lifecycle, shared base-asset reconciliation, source-faithful schema/dependency harness, canonical quote/worker cutover, migration replay rehearsal, exchange coverage, independent review and rollback rehearsal.


## Exact PR-head verification — 2026-12-03 (latest checkpoint)

- PR #75 remains open, Draft, and unmerged. Verified head commit: `747ce5aa4594721d3630be4bbdad826be032e81d`.
- GitHub Actions run [47039480365](https://github.com/shahram-adim/DigiArz/actions/runs/47039480365) for the exact head completed with **SUCCESS**.
- Re-inspected `index.html` and `tests/canonical-ui-cutover-guard.test.js`: the UI still uses legacy ticker-keyed order entry, wallet, open-order, cancellation and history paths; the guard explicitly prevents partial canonical RPC activation while the shared USDT/base-asset reservation lifecycle is incomplete.
- This success does not close the UI cutover or shared-ledger gates and does not establish live tradability for candidate assets. The next safe engineering work remains an isolated, fully tested shared-ledger/identity lifecycle implementation, followed by source-faithful disposable-PostgreSQL replay and independent review.
- No Production SQL write, migration, pair activation, Auth/RLS/grant change, Cron/Worker/order-engine change, merge, or deployment was performed.


## Cross-ledger entry regression and live empty-ledger check — 2026-12-03

- Added disposable PostgreSQL regressions proving canonical Market and Limit buy entry reject when a legacy order_reservations USDT hold leaves insufficient free wallet balance; rejected calls must leave no canonical order and no wallet delta.
- Added a matching regression proving canonical buy Stop-Limit placement also rejects against the same legacy USDT hold and leaves no parent/stop rows or wallet delta.
- Exact code head 56784333c10fd7a94a8771490bd07191248eaa5f passed both GitHub Actions events: Push run [47041912372](https://github.com/shahram-adim/DigiArz/actions/runs/47041912372) and Pull Request run [47041917485](https://github.com/shahram-adim/DigiArz/actions/runs/47041917485), both SUCCESS. The full workflow completed all 40 recorded steps, including PostgreSQL canonical Limit/Stop-Limit integrations and race regressions.
- A fresh SELECT-only Production count found zero rows in asset_balances, orders, trades, order_reservations, and conditional_orders at capture time. This means there are currently no rows in those tables to backfill/quarantine in this snapshot; it does not remove the need for a future safe identity/reservation model or prove there are no balances represented elsewhere.
- Production inspection was read-only. No schema, financial row, permission, Auth/RLS, Cron/Worker, order-engine, migration, pair activation, merge, or deployment change was made.
- Remaining blockers are unchanged: full pair_id UI lifecycle, canonical base-balance model and historical identity contract, buy-side TP/SL semantics, complete source-faithful schema/dependency and 55-version replay reconciliation, full exchange ingestion/coverage, independent review, and rollback rehearsal.
