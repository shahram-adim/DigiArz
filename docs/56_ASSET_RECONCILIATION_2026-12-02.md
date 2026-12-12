# 56 unlisted exchange assets — live reconciliation

Snapshot date: 2026-12-02. Scope: active canonical assets observed as active and `matched` at Bit24, Kifpool, or Tabdeal, but absent from `admin_market_listings`.

## Result

- 56 unique canonical CoinGecko IDs.
- 28 ticker groups represented by these 56 candidates; every candidate shares its ticker with at least one other active canonical asset in `crypto_assets`.
- 0 of the 56 currently has any row in `demo_trading_pairs`; 0 enabled pairs.
- All 56 already exist in `crypto_assets`; this is an admission/pair-identity gap, not missing base catalog inserts.

| Exchange provenance | Unique assets |
|---|---:|
| Kifpool only | 24 |
| Tabdeal only | 24 |
| Bit24 + Kifpool | 8 |
| Bit24 only | 0 |
| **Total** | **56** |

Counts are mutually exclusive and deduplicated by CoinGecko ID.

## Canonical inventory

| Ticker | Canonical name in catalog | CoinGecko ID | Observed source(s) |
|---|---|---|---|
| AERO | Aero | `aero` | Tabdeal |
| AERO | Aerodrome Finance | `aerodrome-finance` | Kifpool |
| ALT | ALT | `alt` | Tabdeal |
| ALT | AltLayer | `altlayer` | Kifpool |
| APE | Ape | `ape-3` | Tabdeal |
| APE | ApeCoin | `apecoin` | Bit24, Kifpool |
| BANK | Bank | `bankercoin` | Tabdeal |
| BANK | Lorenzo Protocol | `lorenzo-protocol` | Kifpool |
| BB | BitBoard | `bitboard` | Kifpool |
| BB | BounceBit | `bouncebit` | Kifpool |
| BERT | Bert | `bert` | Tabdeal |
| BERT | Bertram The Pomeranian | `bertram-the-pomeranian` | Kifpool |
| C | C | `c` | Tabdeal |
| C | Chainbase | `chainbase` | Kifpool |
| COW | Cow | `cow` | Tabdeal |
| COW | CoW Protocol | `cow-protocol` | Kifpool |
| DOT | Dot | `dot` | Tabdeal |
| DOT | Polkadot | `polkadot` | Bit24, Kifpool |
| EDEN | EDEN | `eden` | Tabdeal |
| EDEN | OpenEden | `openeden` | Kifpool |
| EDGE | Definitive | `definitive` | Kifpool |
| EDGE | edgeX | `edgex` | Kifpool |
| F | F | `f` | Tabdeal |
| F | SynFutures | `synfutures` | Kifpool |
| GIGA | GIGA | `giga-2` | Tabdeal |
| GIGA | Gigachad | `gigachad-2` | Kifpool |
| GOAT | GOAT | `goat-2` | Tabdeal |
| GOAT | Goatseus Maximus | `goatseus-maximus` | Kifpool |
| LA | LA | `latoken` | Tabdeal |
| LA | Lagrange | `lagrange` | Kifpool |
| MOG | MOG | `mog` | Tabdeal |
| MOG | Mog Coin | `mog-coin` | Kifpool |
| ONE | Harmony | `harmony` | Bit24, Kifpool |
| ONE | One | `one` | Tabdeal |
| OPEN | OPEN | `open` | Tabdeal |
| OPEN | OpenLedger | `openledger-2` | Kifpool |
| PNUT | Peanut the Squirrel | `peanut-the-squirrel` | Kifpool |
| PNUT | Pnut | `pnut` | Tabdeal |
| PUMP | Pump | `pump` | Tabdeal |
| PUMP | Pump.fun | `pump-fun` | Bit24, Kifpool |
| ROBO | Fabric Protocol | `robo-token-2` | Bit24, Kifpool |
| ROBO | ROBO | `robo` | Tabdeal |
| RUNE | Rune | `rune-2` | Tabdeal |
| RUNE | THORChain | `thorchain` | Kifpool |
| RWA | Allo | `allo` | Kifpool |
| RWA | RWA Inc. | `rwa-inc` | Kifpool |
| UNI | Uni | `uni` | Tabdeal |
| UNI | Uniswap | `uniswap` | Bit24, Kifpool |
| UP | Superform | `superform` | Kifpool |
| UP | Unitas | `unitas` | Kifpool |
| WOLF | LandWolf | `landwolf` | Kifpool |
| WOLF | WOLF | `wolf-2` | Tabdeal |
| YFI | yearn.finance | `yearn-finance` | Bit24, Kifpool |
| YFI | YFI | `yfi` | Tabdeal |
| ZEN | Horizen | `zencash` | Bit24, Kifpool |
| ZEN | ZEN | `zen-2` | Tabdeal |

## Important identity note

CoinGecko IDs distinguish these assets, but ticker text does not. Some catalog names are generic ticker-like labels (for example `ALT`, `Ape`, `Bank`, `C`, `F`, `GOAT`, `LA`, `MOG`, `OPEN`, `Pnut`, `ROBO`, `Rune`, `Uni`, `WOLF`, `YFI`, `ZEN`). Those names and each exchange's market contract need independent verification before admission. Do not infer identity from ticker alone.

## Verification update — 2026-12-02

- GitHub Actions run [46813421864](https://github.com/shahram-adim/DigiArz/actions/runs/46813421864) completed successfully: **32/32 steps passed** on commit `d644953c7d7336b09edeaf5a7c0569468b18f0d8`.
- GitHub Actions run [46814102883](https://github.com/shahram-adim/DigiArz/actions/runs/46814102883) completed successfully: **33/33 steps passed** on commit `d0cbd69ea861fda30327932bcaf9c7ddf5f1a421`.
- The newer run includes source-faithful TP/SL conditional worker collision coverage in addition to the current Market and Limit RPC collision tests, two-session worker/cancellation race coverage for Limit, TP/SL, and Stop-Limit; Stop-Limit parent/child lifecycle and invalid-reservation retry; TP/SL conditional exit lifecycle; and atomic Toman history writer concurrency.

These tests establish regression coverage and current-engine limitations; they do not implement canonical identity in Production or enable any asset.

## Safe next steps

1. Confirm canonical project identity for every exchange market (official project ID/address and exchange market identifier).
2. Migrate price identity from ticker to immutable pair identity, preserving canonical base/quote IDs.
3. Propagate pair identity through order placement, reservations, workers, fills, cancellation, TP/SL, and Stop-Limit parent/child.
4. Test all 56 candidates in disposable PostgreSQL 17 with source-faithful functions and exact-decimal provider fixtures.
5. Only after migration history is reconciled and independent review passes, prepare a separately approved Production rollout.

## Safety

This snapshot used SELECT-only Production queries. No listing, pair, price, order, reservation, wallet, balance, schema, function, trigger, RLS, grant, Cron, or Edge Function was changed. No asset was activated. This report is not deployment approval.


## CI verification update — 2026-12-02

- The full 56-candidate identity matrix passed in Exact decimal workflow runs [#3048](https://github.com/shahram-adim/DigiArz/actions/runs/46814616560) and [#3049](https://github.com/shahram-adim/DigiArz/actions/runs/46814651192).
- In both runs, `Verify canonical pair identity across demo trading lifecycle` completed successfully. The matrix asserts 56 canonical IDs, 28 distinct tickers, 56 distinct base/USDT pair identities, and 56 independently keyed fixture quotes.
- This is a PostgreSQL TEMP-table contract test. It is not a production pair import, market-price sync, activation, or canonical RPC implementation.


## Live Supabase read-only verification — 2026-12-02

Project `gfoaubfilhttnwjykaox`; read-only metadata and SELECT only.

- The 56 canonical candidate IDs are all present in `public.crypto_assets` (56/56).
- None has a row in `public.demo_trading_pairs`; enabled pairs: 0/56.
- Exchange observation provenance for these IDs:
  - Bit24: 16 observation rows, 8 distinct candidate assets; all 16 observations matched.
  - Kifpool: 32 observation rows, 32 distinct candidate assets; all 32 observations matched.
  - Tabdeal: 47 observation rows, 24 distinct candidate assets; all 47 observations matched.
- These counts are observations, not additive unique-asset totals: 8 Bit24 assets overlap with Kifpool. Kifpool has 32 distinct candidates (24 Kifpool-only + 8 shared); Tabdeal has 24 distinct candidates.
- The live schema confirms the existing pair table remains keyed by `pair_symbol` (primary key), with `base_coingecko_id` unique, while `market_prices` remains keyed by `symbol`. This is the current collision barrier.
- No INSERT/UPDATE/DDL, pair activation, migration, worker invocation, cron change, or Production write was performed.


## Fresh live verification — 2026-12-02 (read-only)

A second read-only check of project `gfoaubfilhttnwjykaox` reconfirmed the admission gap:

- Candidate set: **56** unique matched, active, unlisted CoinGecko IDs.
- Present in `crypto_assets`: **56/56**.
- Existing rows in `demo_trading_pairs`: **0/56**.
- Enabled rows in `demo_trading_pairs`: **0/56**.
- Distinct ticker groups: **28**.
- `public.canonical_demo_pairs` does **not** exist in the live schema; canonical pair-ID tables/functions in PR #75 are still Draft-only.
- Live migration ledger currently lists 53 applied versions, ending at `20261121050216` (`temporarily_throttle_exchange_asset_processors_20261121`). The PR's recovered migration archive is not evidence that newer canonical migrations are applied.

No Production writes, migrations, pair activations, cron changes, or worker invocations were performed. Therefore the 56 assets are matched in the source catalog but **not yet admitted as tradable pairs**. Do not mark the asset-addition task complete until the canonical pair model and all trading paths are safely rolled out under explicit approval.


## تازه‌سازی ممیزی زنده — 2026-12-02 (SELECT-only)

برای رفع ابهام درباره عدد ۱۲۷۲ کیف‌پول من، شمارش کامل observationها از شمارش دارایی‌های یکتا و دارایی‌های فهرست‌نشده جدا شد:

| صرافی | کل observationهای ثبت‌شده | observation فعال و matched | دارایی یکتای فعال و matched | از آن‌ها در admin_market_listings | فهرست‌نشده |
|---|---:|---:|---:|---:|---:|
| کیف پول من (Kifpool) | 1272 | 1121 | 1120 | 1088 | 32 |
| بیت ۲۴ (Bit24) | 351 | 291 | 146 | 138 | 8 |
| تبدیل (Tabdeal) | 1138 | 331 | 180 | 156 | 24 |

- بنابراین ۱۲۷۲ عددِ observationهای کیف پول من است، نه ۱۲۷۲ دارایی یکتای جدید برای افزودن. از ۱۱۲۰ دارایی یکتای فعال و matched آن، ۱۰۸۸ مورد از قبل در فهرست مدیریتی هستند و ۳۲ مورد فهرست‌نشده‌اند.
- اجتماع دارایی‌های فهرست‌نشده سه صرافی همچنان ۵۶ شناسه یکتای CoinGecko است: ۳۲ کیف پول من، ۲۴ تبدیل و ۸ بیت۲۴ که همگی با کیف پول من مشترک‌اند؛ بیت۲۴ مورد فهرست‌نشده مستقل دیگری ندارد.
- بازاجرای دقیق query کاندیداها در Production: ۵۶/۵۶ در `crypto_assets`، اما ۰/۵۶ در `demo_trading_pairs` و ۰/۵۶ فعال برای معامله.
- این شمارش‌ها صرفاً inventory و وضعیت فهرست هستند؛ وجود در `admin_market_listings` به‌تنهایی اثبات وجود جفت معاملاتی یا قابلیت معامله نیست.
- هیچ تغییری در Production انجام نشد. Pair identity و مسیرهای قیمت/سفارش/موجودی/رزرو همچنان release blocker هستند.


## دامنه کامل سه صرافی — شکاف pair در Production (SELECT-only، 2026-12-02)

ممیزی جداگانهٔ کل دارایی‌های فعال و matched (نه فقط ۵۶ مورد فهرست‌نشده) نشان می‌دهد:

| صرافی | دارایی یکتای فعال و matched | دارای جفت در demo_trading_pairs | فاقد جفت |
|---|---:|---:|---:|
| Bit24 | 146 | 93 | 53 |
| Kifpool | 1120 | 371 | 749 |
| Tabdeal | 180 | 99 | 81 |

- اجتماع سه منبع: 1185 دارایی یکتای CoinGecko؛ 386 مورد حداقل یک جفت موجود دارند و 799 مورد هیچ جفتی ندارند. اعداد ردیف صرافی‌ها قابل جمع نیستند، چون دارایی‌ها بین صرافی‌ها هم‌پوشانی دارند.
- این 799 مورد، دامنهٔ کامل شکاف pair برای سه صرافی است؛ 56 مورد قبلی فقط subset فهرست‌نشده در `admin_market_listings` بود. بخشی از 743 مورد دیگر در فهرست مدیریتی وجود دارند اما هنوز pair ندارند.
- در کل دیتابیس 422 ردیف جفت وجود دارد و همه 422 ردیف enabled هستند؛ این شمارش به معنی پوشش همهٔ دارایی‌های صرافی‌ها نیست.
- 56 دارایی subset همچنان 28 گروه ticker تکراری دارند؛ در نتیجه ساخت pair بر اساس ticker به‌تنهایی ناامن است.
- نتیجه اجرایی: «افزودن همه ارزهای سه صرافی» هنوز انجام نشده است. برای 799 دارایی بدون pair باید pair identity مستقل، quote mapping، order/balance/reservation/trade/conditional worker و مسیر UI کامل شود. تا پایان این انتقال و تست منبع‌وفادار، هیچ‌یک از pairهای جدید را نباید در Production فعال کرد.
- این بخش فقط حاصل SELECT است؛ هیچ write، migration، activation، cron یا worker اجرا نشده است.
## 2026-12-02 — Full-inventory canonical candidate admission (Draft)

A fresh Production SELECT-only preflight of active+matched Bit24/Kifpool/Tabdeal observations found 1,185 unique active CoinGecko IDs across 1,743 exchange observations. No (exchange, market_symbol) key mapped to more than one CoinGecko ID. Three active IDs have invalid/unsupported display tickers and are deliberately held out until their display identity is reviewed. The remaining 1,182 IDs are eligible for disabled canonical pair candidates.

The canonical draft seed previously excluded assets already present in admin_market_listings, which limited candidate admission to the unlisted subset. The draft seed now includes the entire active+matched inventory, whether already curated or not, and maps all eligible exchange observations to their canonical pair. This expands candidate admission from the 56 unlisted assets to the full 1,182 eligible IDs while preserving duplicate-ticker separation by CoinGecko ID. A regression fixture now marks one of its 56 assets as already present in admin_market_listings and asserts it still receives a canonical candidate.

This is still Draft-only. All candidate pairs remain disabled. No quote is synthesized, no balance/order is created, and no Production table was written. It does not yet make the 1,182 assets tradable: the live price refresh, account/order lifecycle, conditional workers and UI still need the complete canonical pair_id rollout and source-faithful release gates. The three invalid-symbol assets remain excluded pending identity review.

## Fresh live reconciliation — 2026-12-04 (SELECT-only)

A new read-only query against Production project `gfoaubfilhttnwjykaox` updates the 2026-12-02 snapshot. The previous 56-ID unlisted set is a historical snapshot, not the current count.

### Current three-exchange inventory

| Exchange | All observations | Active + matched observations | Unique active + matched CoinGecko IDs |
|---|---:|---:|---:|
| Bit24 | 351 | 291 | 146 |
| Kifpool | 1,272 | 1,122 | 1,121 |
| Tabdeal | 1,140 | 334 | 181 |

- Union: **1,186** unique active + matched canonical IDs.
- Present in `admin_market_listings`: **1,152**; not present: **34**.
- Have at least one row in `demo_trading_pairs`: **409**; have no pair: **777**.
- The 34 currently unlisted IDs have **zero** pair rows; 9 are Kifpool-only, 24 Tabdeal-only, and 1 (Fuel) is shared by Kifpool + Tabdeal. None is Bit24-only or Bit24-shared in this current unlisted set.
- Of the 777 IDs with no pair, **743 are already in admin_market_listings** and still lack a trading pair; the other 34 are unlisted and also lack a pair. Therefore the core blocker is not just listing admission: pair creation and complete pair_id trading cutover remain unfinished.
- All 34 current unlisted candidates have ticker ambiguity in the active canonical catalog (multiple active CoinGecko IDs share the ticker; owner counts range from 2 to 11). Ticker-only identity is unsafe.

### Current unlisted candidates (34)

| Ticker | Name | CoinGecko ID | Source | Active IDs sharing ticker |
|---|---|---|---|---:|
| AERO | Aero | `aero` | Tabdeal | 2 |
| ALT | ALT | `alt` | Tabdeal | 5 |
| APE | Ape | `ape-3` | Tabdeal | 5 |
| BANK | Bank | `bankercoin` | Tabdeal | 5 |
| BB | BounceBit | `bouncebit` | Kifpool | 6 |
| BERT | Bert | `bert` | Tabdeal | 2 |
| C | C | `c` | Tabdeal | 2 |
| C | Chainbase | `chainbase` | Kifpool | 2 |
| COW | Cow | `cow` | Tabdeal | 4 |
| DOT | Dot | `dot` | Tabdeal | 3 |
| EDEN | EDEN | `eden` | Tabdeal | 3 |
| EDGE | Definitive | `definitive` | Kifpool | 4 |
| EDGE | edgeX | `edgex` | Kifpool | 4 |
| F | F | `f` | Tabdeal | 4 |
| F | SynFutures | `synfutures` | Kifpool | 4 |
| FUEL | Fuel | `fuel-2` | Kifpool + Tabdeal | 2 |
| GIGA | GIGA | `giga-2` | Tabdeal | 3 |
| GOAT | GOAT | `goat-2` | Tabdeal | 9 |
| LA | LA | `latoken` | Tabdeal | 2 |
| MOG | MOG | `mog` | Tabdeal | 4 |
| ONE | One | `one` | Tabdeal | 8 |
| OPEN | OPEN | `open` | Tabdeal | 6 |
| PNUT | Pnut | `pnut` | Tabdeal | 4 |
| PUMP | Pump | `pump` | Tabdeal | 3 |
| ROBO | ROBO | `robo` | Tabdeal | 3 |
| RUNE | Rune | `rune-2` | Tabdeal | 2 |
| RWA | Allo | `allo` | Kifpool | 5 |
| RWA | RWA Inc. | `rwa-inc` | Kifpool | 5 |
| UNI | Uni | `uni` | Tabdeal | 3 |
| UP | Superform | `superform` | Kifpool | 9 |
| UP | Unitas | `unitas` | Kifpool | 9 |
| WOLF | WOLF | `wolf-2` | Tabdeal | 11 |
| YFI | YFI | `yfi` | Tabdeal | 2 |
| ZEN | ZEN | `zen-2` | Tabdeal | 6 |

### Interpretation and safety

- Kifpool's **1,272** is the number of observation rows, not 1,272 newly importable unique assets. Current live count is 1,121 unique active + matched CoinGecko IDs; many are already listed and/or overlap other exchanges.
- The current union is 1,186. Rechecking against the exact canonical SQL constraint `^[A-Z0-9]{1,15}# 56 unlisted exchange assets — live reconciliation

Snapshot date: 2026-12-02. Scope: active canonical assets observed as active and `matched` at Bit24, Kifpool, or Tabdeal, but absent from `admin_market_listings`.

## Result

- 56 unique canonical CoinGecko IDs.
- 28 ticker groups represented by these 56 candidates; every candidate shares its ticker with at least one other active canonical asset in `crypto_assets`.
- 0 of the 56 currently has any row in `demo_trading_pairs`; 0 enabled pairs.
- All 56 already exist in `crypto_assets`; this is an admission/pair-identity gap, not missing base catalog inserts.

| Exchange provenance | Unique assets |
|---|---:|
| Kifpool only | 24 |
| Tabdeal only | 24 |
| Bit24 + Kifpool | 8 |
| Bit24 only | 0 |
| **Total** | **56** |

Counts are mutually exclusive and deduplicated by CoinGecko ID.

## Canonical inventory

| Ticker | Canonical name in catalog | CoinGecko ID | Observed source(s) |
|---|---|---|---|
| AERO | Aero | `aero` | Tabdeal |
| AERO | Aerodrome Finance | `aerodrome-finance` | Kifpool |
| ALT | ALT | `alt` | Tabdeal |
| ALT | AltLayer | `altlayer` | Kifpool |
| APE | Ape | `ape-3` | Tabdeal |
| APE | ApeCoin | `apecoin` | Bit24, Kifpool |
| BANK | Bank | `bankercoin` | Tabdeal |
| BANK | Lorenzo Protocol | `lorenzo-protocol` | Kifpool |
| BB | BitBoard | `bitboard` | Kifpool |
| BB | BounceBit | `bouncebit` | Kifpool |
| BERT | Bert | `bert` | Tabdeal |
| BERT | Bertram The Pomeranian | `bertram-the-pomeranian` | Kifpool |
| C | C | `c` | Tabdeal |
| C | Chainbase | `chainbase` | Kifpool |
| COW | Cow | `cow` | Tabdeal |
| COW | CoW Protocol | `cow-protocol` | Kifpool |
| DOT | Dot | `dot` | Tabdeal |
| DOT | Polkadot | `polkadot` | Bit24, Kifpool |
| EDEN | EDEN | `eden` | Tabdeal |
| EDEN | OpenEden | `openeden` | Kifpool |
| EDGE | Definitive | `definitive` | Kifpool |
| EDGE | edgeX | `edgex` | Kifpool |
| F | F | `f` | Tabdeal |
| F | SynFutures | `synfutures` | Kifpool |
| GIGA | GIGA | `giga-2` | Tabdeal |
| GIGA | Gigachad | `gigachad-2` | Kifpool |
| GOAT | GOAT | `goat-2` | Tabdeal |
| GOAT | Goatseus Maximus | `goatseus-maximus` | Kifpool |
| LA | LA | `latoken` | Tabdeal |
| LA | Lagrange | `lagrange` | Kifpool |
| MOG | MOG | `mog` | Tabdeal |
| MOG | Mog Coin | `mog-coin` | Kifpool |
| ONE | Harmony | `harmony` | Bit24, Kifpool |
| ONE | One | `one` | Tabdeal |
| OPEN | OPEN | `open` | Tabdeal |
| OPEN | OpenLedger | `openledger-2` | Kifpool |
| PNUT | Peanut the Squirrel | `peanut-the-squirrel` | Kifpool |
| PNUT | Pnut | `pnut` | Tabdeal |
| PUMP | Pump | `pump` | Tabdeal |
| PUMP | Pump.fun | `pump-fun` | Bit24, Kifpool |
| ROBO | Fabric Protocol | `robo-token-2` | Bit24, Kifpool |
| ROBO | ROBO | `robo` | Tabdeal |
| RUNE | Rune | `rune-2` | Tabdeal |
| RUNE | THORChain | `thorchain` | Kifpool |
| RWA | Allo | `allo` | Kifpool |
| RWA | RWA Inc. | `rwa-inc` | Kifpool |
| UNI | Uni | `uni` | Tabdeal |
| UNI | Uniswap | `uniswap` | Bit24, Kifpool |
| UP | Superform | `superform` | Kifpool |
| UP | Unitas | `unitas` | Kifpool |
| WOLF | LandWolf | `landwolf` | Kifpool |
| WOLF | WOLF | `wolf-2` | Tabdeal |
| YFI | yearn.finance | `yearn-finance` | Bit24, Kifpool |
| YFI | YFI | `yfi` | Tabdeal |
| ZEN | Horizen | `zencash` | Bit24, Kifpool |
| ZEN | ZEN | `zen-2` | Tabdeal |

## Important identity note

CoinGecko IDs distinguish these assets, but ticker text does not. Some catalog names are generic ticker-like labels (for example `ALT`, `Ape`, `Bank`, `C`, `F`, `GOAT`, `LA`, `MOG`, `OPEN`, `Pnut`, `ROBO`, `Rune`, `Uni`, `WOLF`, `YFI`, `ZEN`). Those names and each exchange's market contract need independent verification before admission. Do not infer identity from ticker alone.

## Verification update — 2026-12-02

- GitHub Actions run [46813421864](https://github.com/shahram-adim/DigiArz/actions/runs/46813421864) completed successfully: **32/32 steps passed** on commit `d644953c7d7336b09edeaf5a7c0569468b18f0d8`.
- GitHub Actions run [46814102883](https://github.com/shahram-adim/DigiArz/actions/runs/46814102883) completed successfully: **33/33 steps passed** on commit `d0cbd69ea861fda30327932bcaf9c7ddf5f1a421`.
- The newer run includes source-faithful TP/SL conditional worker collision coverage in addition to the current Market and Limit RPC collision tests, two-session worker/cancellation race coverage for Limit, TP/SL, and Stop-Limit; Stop-Limit parent/child lifecycle and invalid-reservation retry; TP/SL conditional exit lifecycle; and atomic Toman history writer concurrency.

These tests establish regression coverage and current-engine limitations; they do not implement canonical identity in Production or enable any asset.

## Safe next steps

1. Confirm canonical project identity for every exchange market (official project ID/address and exchange market identifier).
2. Migrate price identity from ticker to immutable pair identity, preserving canonical base/quote IDs.
3. Propagate pair identity through order placement, reservations, workers, fills, cancellation, TP/SL, and Stop-Limit parent/child.
4. Test all 56 candidates in disposable PostgreSQL 17 with source-faithful functions and exact-decimal provider fixtures.
5. Only after migration history is reconciled and independent review passes, prepare a separately approved Production rollout.

## Safety

This snapshot used SELECT-only Production queries. No listing, pair, price, order, reservation, wallet, balance, schema, function, trigger, RLS, grant, Cron, or Edge Function was changed. No asset was activated. This report is not deployment approval.


## CI verification update — 2026-12-02

- The full 56-candidate identity matrix passed in Exact decimal workflow runs [#3048](https://github.com/shahram-adim/DigiArz/actions/runs/46814616560) and [#3049](https://github.com/shahram-adim/DigiArz/actions/runs/46814651192).
- In both runs, `Verify canonical pair identity across demo trading lifecycle` completed successfully. The matrix asserts 56 canonical IDs, 28 distinct tickers, 56 distinct base/USDT pair identities, and 56 independently keyed fixture quotes.
- This is a PostgreSQL TEMP-table contract test. It is not a production pair import, market-price sync, activation, or canonical RPC implementation.


## Live Supabase read-only verification — 2026-12-02

Project `gfoaubfilhttnwjykaox`; read-only metadata and SELECT only.

- The 56 canonical candidate IDs are all present in `public.crypto_assets` (56/56).
- None has a row in `public.demo_trading_pairs`; enabled pairs: 0/56.
- Exchange observation provenance for these IDs:
  - Bit24: 16 observation rows, 8 distinct candidate assets; all 16 observations matched.
  - Kifpool: 32 observation rows, 32 distinct candidate assets; all 32 observations matched.
  - Tabdeal: 47 observation rows, 24 distinct candidate assets; all 47 observations matched.
- These counts are observations, not additive unique-asset totals: 8 Bit24 assets overlap with Kifpool. Kifpool has 32 distinct candidates (24 Kifpool-only + 8 shared); Tabdeal has 24 distinct candidates.
- The live schema confirms the existing pair table remains keyed by `pair_symbol` (primary key), with `base_coingecko_id` unique, while `market_prices` remains keyed by `symbol`. This is the current collision barrier.
- No INSERT/UPDATE/DDL, pair activation, migration, worker invocation, cron change, or Production write was performed.


## Fresh live verification — 2026-12-02 (read-only)

A second read-only check of project `gfoaubfilhttnwjykaox` reconfirmed the admission gap:

- Candidate set: **56** unique matched, active, unlisted CoinGecko IDs.
- Present in `crypto_assets`: **56/56**.
- Existing rows in `demo_trading_pairs`: **0/56**.
- Enabled rows in `demo_trading_pairs`: **0/56**.
- Distinct ticker groups: **28**.
- `public.canonical_demo_pairs` does **not** exist in the live schema; canonical pair-ID tables/functions in PR #75 are still Draft-only.
- Live migration ledger currently lists 53 applied versions, ending at `20261121050216` (`temporarily_throttle_exchange_asset_processors_20261121`). The PR's recovered migration archive is not evidence that newer canonical migrations are applied.

No Production writes, migrations, pair activations, cron changes, or worker invocations were performed. Therefore the 56 assets are matched in the source catalog but **not yet admitted as tradable pairs**. Do not mark the asset-addition task complete until the canonical pair model and all trading paths are safely rolled out under explicit approval.


## تازه‌سازی ممیزی زنده — 2026-12-02 (SELECT-only)

برای رفع ابهام درباره عدد ۱۲۷۲ کیف‌پول من، شمارش کامل observationها از شمارش دارایی‌های یکتا و دارایی‌های فهرست‌نشده جدا شد:

| صرافی | کل observationهای ثبت‌شده | observation فعال و matched | دارایی یکتای فعال و matched | از آن‌ها در admin_market_listings | فهرست‌نشده |
|---|---:|---:|---:|---:|---:|
| کیف پول من (Kifpool) | 1272 | 1121 | 1120 | 1088 | 32 |
| بیت ۲۴ (Bit24) | 351 | 291 | 146 | 138 | 8 |
| تبدیل (Tabdeal) | 1138 | 331 | 180 | 156 | 24 |

- بنابراین ۱۲۷۲ عددِ observationهای کیف پول من است، نه ۱۲۷۲ دارایی یکتای جدید برای افزودن. از ۱۱۲۰ دارایی یکتای فعال و matched آن، ۱۰۸۸ مورد از قبل در فهرست مدیریتی هستند و ۳۲ مورد فهرست‌نشده‌اند.
- اجتماع دارایی‌های فهرست‌نشده سه صرافی همچنان ۵۶ شناسه یکتای CoinGecko است: ۳۲ کیف پول من، ۲۴ تبدیل و ۸ بیت۲۴ که همگی با کیف پول من مشترک‌اند؛ بیت۲۴ مورد فهرست‌نشده مستقل دیگری ندارد.
- بازاجرای دقیق query کاندیداها در Production: ۵۶/۵۶ در `crypto_assets`، اما ۰/۵۶ در `demo_trading_pairs` و ۰/۵۶ فعال برای معامله.
- این شمارش‌ها صرفاً inventory و وضعیت فهرست هستند؛ وجود در `admin_market_listings` به‌تنهایی اثبات وجود جفت معاملاتی یا قابلیت معامله نیست.
- هیچ تغییری در Production انجام نشد. Pair identity و مسیرهای قیمت/سفارش/موجودی/رزرو همچنان release blocker هستند.


## دامنه کامل سه صرافی — شکاف pair در Production (SELECT-only، 2026-12-02)

ممیزی جداگانهٔ کل دارایی‌های فعال و matched (نه فقط ۵۶ مورد فهرست‌نشده) نشان می‌دهد:

| صرافی | دارایی یکتای فعال و matched | دارای جفت در demo_trading_pairs | فاقد جفت |
|---|---:|---:|---:|
| Bit24 | 146 | 93 | 53 |
| Kifpool | 1120 | 371 | 749 |
| Tabdeal | 180 | 99 | 81 |

- اجتماع سه منبع: 1185 دارایی یکتای CoinGecko؛ 386 مورد حداقل یک جفت موجود دارند و 799 مورد هیچ جفتی ندارند. اعداد ردیف صرافی‌ها قابل جمع نیستند، چون دارایی‌ها بین صرافی‌ها هم‌پوشانی دارند.
- این 799 مورد، دامنهٔ کامل شکاف pair برای سه صرافی است؛ 56 مورد قبلی فقط subset فهرست‌نشده در `admin_market_listings` بود. بخشی از 743 مورد دیگر در فهرست مدیریتی وجود دارند اما هنوز pair ندارند.
- در کل دیتابیس 422 ردیف جفت وجود دارد و همه 422 ردیف enabled هستند؛ این شمارش به معنی پوشش همهٔ دارایی‌های صرافی‌ها نیست.
- 56 دارایی subset همچنان 28 گروه ticker تکراری دارند؛ در نتیجه ساخت pair بر اساس ticker به‌تنهایی ناامن است.
- نتیجه اجرایی: «افزودن همه ارزهای سه صرافی» هنوز انجام نشده است. برای 799 دارایی بدون pair باید pair identity مستقل، quote mapping، order/balance/reservation/trade/conditional worker و مسیر UI کامل شود. تا پایان این انتقال و تست منبع‌وفادار، هیچ‌یک از pairهای جدید را نباید در Production فعال کرد.
- این بخش فقط حاصل SELECT است؛ هیچ write، migration، activation، cron یا worker اجرا نشده است.
## 2026-12-02 — Full-inventory canonical candidate admission (Draft)

A fresh Production SELECT-only preflight of active+matched Bit24/Kifpool/Tabdeal observations found 1,185 unique active CoinGecko IDs across 1,743 exchange observations. No (exchange, market_symbol) key mapped to more than one CoinGecko ID. Three active IDs have invalid/unsupported display tickers and are deliberately held out until their display identity is reviewed. The remaining 1,182 IDs are eligible for disabled canonical pair candidates.

The canonical draft seed previously excluded assets already present in admin_market_listings, which limited candidate admission to the unlisted subset. The draft seed now includes the entire active+matched inventory, whether already curated or not, and maps all eligible exchange observations to their canonical pair. This expands candidate admission from the 56 unlisted assets to the full 1,182 eligible IDs while preserving duplicate-ticker separation by CoinGecko ID. A regression fixture now marks one of its 56 assets as already present in admin_market_listings and asserts it still receives a canonical candidate.

This is still Draft-only. All candidate pairs remain disabled. No quote is synthesized, no balance/order is created, and no Production table was written. It does not yet make the 1,182 assets tradable: the live price refresh, account/order lifecycle, conditional workers and UI still need the complete canonical pair_id rollout and source-faithful release gates. The three invalid-symbol assets remain excluded pending identity review.

## Fresh live reconciliation — 2026-12-04 (SELECT-only)

A new read-only query against Production project `gfoaubfilhttnwjykaox` updates the 2026-12-02 snapshot. The previous 56-ID unlisted set is a historical snapshot, not the current count.

### Current three-exchange inventory

| Exchange | All observations | Active + matched observations | Unique active + matched CoinGecko IDs |
|---|---:|---:|---:|
| Bit24 | 351 | 291 | 146 |
| Kifpool | 1,272 | 1,122 | 1,121 |
| Tabdeal | 1,140 | 334 | 181 |

- Union: **1,186** unique active + matched canonical IDs.
- Present in `admin_market_listings`: **1,152**; not present: **34**.
- Have at least one row in `demo_trading_pairs`: **409**; have no pair: **777**.
- The 34 currently unlisted IDs have **zero** pair rows; 9 are Kifpool-only, 24 Tabdeal-only, and 1 (Fuel) is shared by Kifpool + Tabdeal. None is Bit24-only or Bit24-shared in this current unlisted set.
- Of the 777 IDs with no pair, **743 are already in admin_market_listings** and still lack a trading pair; the other 34 are unlisted and also lack a pair. Therefore the core blocker is not just listing admission: pair creation and complete pair_id trading cutover remain unfinished.
- All 34 current unlisted candidates have ticker ambiguity in the active canonical catalog (multiple active CoinGecko IDs share the ticker; owner counts range from 2 to 11). Ticker-only identity is unsafe.

### Current unlisted candidates (34)

| Ticker | Name | CoinGecko ID | Source | Active IDs sharing ticker |
|---|---|---|---|---:|
| AERO | Aero | `aero` | Tabdeal | 2 |
| ALT | ALT | `alt` | Tabdeal | 5 |
| APE | Ape | `ape-3` | Tabdeal | 5 |
| BANK | Bank | `bankercoin` | Tabdeal | 5 |
| BB | BounceBit | `bouncebit` | Kifpool | 6 |
| BERT | Bert | `bert` | Tabdeal | 2 |
| C | C | `c` | Tabdeal | 2 |
| C | Chainbase | `chainbase` | Kifpool | 2 |
| COW | Cow | `cow` | Tabdeal | 4 |
| DOT | Dot | `dot` | Tabdeal | 3 |
| EDEN | EDEN | `eden` | Tabdeal | 3 |
| EDGE | Definitive | `definitive` | Kifpool | 4 |
| EDGE | edgeX | `edgex` | Kifpool | 4 |
| F | F | `f` | Tabdeal | 4 |
| F | SynFutures | `synfutures` | Kifpool | 4 |
| FUEL | Fuel | `fuel-2` | Kifpool + Tabdeal | 2 |
| GIGA | GIGA | `giga-2` | Tabdeal | 3 |
| GOAT | GOAT | `goat-2` | Tabdeal | 9 |
| LA | LA | `latoken` | Tabdeal | 2 |
| MOG | MOG | `mog` | Tabdeal | 4 |
| ONE | One | `one` | Tabdeal | 8 |
| OPEN | OPEN | `open` | Tabdeal | 6 |
| PNUT | Pnut | `pnut` | Tabdeal | 4 |
| PUMP | Pump | `pump` | Tabdeal | 3 |
| ROBO | ROBO | `robo` | Tabdeal | 3 |
| RUNE | Rune | `rune-2` | Tabdeal | 2 |
| RWA | Allo | `allo` | Kifpool | 5 |
| RWA | RWA Inc. | `rwa-inc` | Kifpool | 5 |
| UNI | Uni | `uni` | Tabdeal | 3 |
| UP | Superform | `superform` | Kifpool | 9 |
| UP | Unitas | `unitas` | Kifpool | 9 |
| WOLF | WOLF | `wolf-2` | Tabdeal | 11 |
| YFI | YFI | `yfi` | Tabdeal | 2 |
| ZEN | ZEN | `zen-2` | Tabdeal | 6 |

### Interpretation and safety

- Kifpool's **1,272** is the number of observation rows, not 1,272 newly importable unique assets. Current live count is 1,121 unique active + matched CoinGecko IDs; many are already listed and/or overlap other exchanges.
-  (and excluding `USDT` as a base asset) gives **1,183 syntactically eligible IDs** and exactly **3 held out**: `mag7-ssi` (`MAG7.SSI`), `tether` (`USDT`, quote asset), and `well3` (`$WELL`). The earlier 1,182 eligible count is superseded by this current 1,183 result.
- This was SELECT-only. No insert/update/delete, migration, pair activation, Cron/Worker invocation, Edge Function call, or Production trading change occurred.
- Release priority remains: source-faithful canonical pair identity, quote mapping, pair_id through every UI/order/reservation/fill/cancel/history/conditional worker path, shared base-asset balance semantics, complete disposable PostgreSQL replay, independent review, and explicit rollout approval.


## Fresh canonical cutover gate — 2026-12-04 (SELECT-only)

A separate live schema check confirms the pair_id implementation is still not installed in Production:

- `public.canonical_demo_pairs`, `public.canonical_market_quotes`, and `public.canonical_demo_orders` are all absent (`to_regclass` returned NULL).
- `public.demo_trading_pairs` still has primary key `pair_symbol`; `public.market_prices` still has primary key `symbol`. Canonical pair identity in PR #75 remains Draft-only.
- Current `demo_trading_pairs` inventory is **445 rows / 445 enabled / 445 distinct base CoinGecko IDs**. Of the 1,186 active+matched IDs observed across Bit24/Kifpool/Tabdeal, 409 have at least one pair and 777 have none; 36 existing pair bases are outside that current three-exchange active+matched union.
- The 777 missing-pair IDs split into 743 already present in `admin_market_listings` and 34 not listed. Thus listing them alone would still leave the main pair-identity gap unresolved.
- No Production schema or data was changed. No pair was activated, and no order engine, Cron, worker, Auth, RLS, grant, or Edge Function was touched.


## UI trading path audit — 2026-12-04

Read-only source inspection of the current PR #75 `index.html` confirms the canonical adapter is not yet the order-entry identity:

- `loadMarkets()` still reads `market_prices(symbol,price,updated_at)` and `demo_trading_pairs(pair_symbol,is_enabled,base_coingecko_id)`; it then decorates legacy market rows using `DigiArzCanonicalTrading.create(...).listEnabledPairs()`.
- The current `trade()` handler still selects a row by ticker, reads the price from `market_prices` by `symbol`, derives base asset from the `USDT` suffix, and calls legacy RPC `execute_demo_trade({p_symbol,...})`. It does not submit `pair_id`.
- Duplicate ticker rows are fail-closed in the UI, but unique tickers still follow the legacy symbol-based path. Therefore the adapter is currently a display/guard bridge, not an end-to-end pair_id cutover.
- Do not enable additional assets or claim all 1,183 eligible assets are tradable until market/chart/order entry, balances, reservations, workers, fills, cancellation and history all use the same canonical pair_id and shared base-asset ledger.

This was source inspection only. No UI, order engine, RPC, Production schema, or data was changed.


## UI fail-closed guard verification — 2026-12-04

- The browser legacy Market, Limit, conditional-exit and Stop-Limit entrypoints now have a regression assertion that `assertLegacyTickerOrderPath(marketEntry)` executes before each corresponding legacy ticker-based Supabase RPC.
- If a market entry carries `canonical_pair_id`, the legacy path rejects the request before reaching the RPC. This is a containment guard only; it does not implement the canonical `pair_id` order lifecycle.
- The latest CI runs for the guard commits completed successfully: [#3489](https://github.com/shahram-adim/DigiArz/actions/runs/47294931373), [#3490](https://github.com/shahram-adim/DigiArz/actions/runs/47294937203), and [#3491](https://github.com/shahram-adim/DigiArz/actions/runs/47294941391).
- No Production schema/data changes, migrations, pair activations, Cron/Worker changes, merge, or deployment were performed.
