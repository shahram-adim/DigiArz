# Three-exchange 56-asset collision review — 2026-12-01

## Scope and live evidence
- Production project: `gfoaubfilhttnwjykaox` (PostgreSQL 17.11, ACTIVE_HEALTHY).
- Read-only inspection only. The live query reproduces exactly **56 unlisted canonical IDs in 28 duplicate-ticker groups** across Bit24, Kifpool and Tabdeal.
- PR #73 remains open, Draft, unmerged. CI run #2976 (`46723155824`) is green on the audited head.
- No Production writes, migrations, pair activation, price writes, order-engine changes, wallet/balance changes, or deployment were made.

## What the source records prove
- Kifpool observations include exchange-provided names, Persian names, `nameId`, and market/base symbols. This is stronger identity evidence than a ticker-only match.
- Bit24 observations include exchange-provided `base_coin.name`, `base_coin.fa_name`, base symbol and market name.
- Tabdeal observations in this dataset contain market ticker/pair and price fields, but no independent asset name or contract identity. Therefore a Tabdeal record matched only by ticker cannot independently disambiguate two projects sharing a ticker.
- Similar prices across providers are not sufficient proof of canonical identity.
- The 28 groups have no existing curated listing owner or enabled pair for these candidate IDs; however, the existing catalog trigger checks symbol collisions across the full `crypto_assets` table, not just curated rows.

## Collision inventory

| Ticker | Candidate A | Candidate B | Current source evidence |
|---|---|---|---|
| AERO | `aerodrome-finance` — Aerodrome Finance | `aero` — Aero | Kifpool identifies Aerodrome; Tabdeal provides ticker only. CoinGecko currently documents Aero as the rebranded/migrated successor to Aerodrome Finance, so these IDs may represent a project migration rather than two independent assets. Requires canonical alias handling. |
| ALT | `altlayer` — AltLayer | `alt` — ALT | Kifpool names AltLayer; Tabdeal ticker-only |
| APE | `apecoin` — ApeCoin | `ape-3` — Ape | Bit24 and Kifpool independently identify ApeCoin; Tabdeal ticker-only |
| BANK | `lorenzo-protocol` — Lorenzo Protocol | `bankercoin` — Bank | Kifpool names Lorenzo Protocol; Tabdeal ticker-only |
| BB | `bouncebit` — BounceBit | `bitboard` — BitBoard | Kifpool identifies both distinct names; CoinGecko identifies BitBoard as BB, so both are real same-ticker candidates |
| BERT | `bertram-the-pomeranian` — Bertram The Pomeranian | `bert` — Bert | Kifpool names Bertram; Tabdeal ticker-only |
| C | `chainbase` — Chainbase | `c` — C | Kifpool names Chainbase; Tabdeal ticker-only |
| COW | `cow-protocol` — CoW Protocol | `cow` — Cow | Kifpool names CoW Protocol; Tabdeal ticker-only |
| DOT | `polkadot` — Polkadot | `dot` — Dot | Bit24 and Kifpool independently identify Polkadot; Tabdeal ticker-only |
| EDEN | `openeden` — OpenEden | `eden` — EDEN | Kifpool names OpenEden; Tabdeal ticker-only |
| EDGE | `definitive` — Definitive | `edgex` — edgeX | Kifpool identifies both projects; same ticker collision remains real |
| F | `synfutures` — SynFutures | `f` — F | Kifpool names SynFutures; Tabdeal ticker-only |
| GIGA | `gigachad-2` — Gigachad | `giga-2` — GIGA | Kifpool names Gigachad; Tabdeal ticker-only |
| GOAT | `goatseus-maximus` — Goatseus Maximus | `goat-2` — GOAT | Kifpool names Goatseus Maximus; Tabdeal ticker-only |
| LA | `lagrange` — Lagrange | `latoken` — LA | Kifpool names Lagrange; Tabdeal ticker-only |
| MOG | `mog-coin` — Mog Coin | `mog` — MOG | Kifpool names Mog Coin; Tabdeal ticker-only |
| ONE | `harmony` — Harmony | `one` — One | Bit24 and Kifpool independently identify Harmony; Tabdeal ticker-only |
| OPEN | `openledger-2` — OpenLedger | `open` — OPEN | Kifpool names OpenLedger; Tabdeal ticker-only |
| PNUT | `peanut-the-squirrel` — Peanut the Squirrel | `pnut` — Pnut | Kifpool names Peanut the Squirrel; Tabdeal ticker-only |
| PUMP | `pump-fun` — Pump.fun | `pump` — Pump | Bit24 and Kifpool independently identify Pump.fun; Tabdeal ticker-only |
| ROBO | `robo-token-2` — Fabric Protocol | `robo` — ROBO | Bit24 and Kifpool independently identify Fabric Protocol; Tabdeal ticker-only |
| RUNE | `thorchain` — THORChain | `rune-2` — Rune | Kifpool names THORChain; Tabdeal ticker-only |
| RWA | `allo` — Allo | `rwa-inc` — RWA Inc. | Kifpool identifies both as separate names; same ticker group |
| UNI | `uniswap` — Uniswap | `uni` — Uni | Bit24 and Kifpool independently identify Uniswap; Tabdeal ticker-only |
| UP | `superform` — Superform | `unitas` — Unitas | Kifpool identifies both as separate names; same ticker group |
| WOLF | `landwolf` — LandWolf | `wolf-2` — WOLF | Kifpool names LandWolf; Tabdeal ticker-only |
| YFI | `yearn-finance` — yearn.finance | `yfi` — YFI | Bit24 and Kifpool independently identify Yearn Finance; Tabdeal ticker-only |
| ZEN | `zencash` — Horizen | `zen-2` — ZEN | Bit24 and Kifpool independently identify Horizen; Tabdeal ticker-only |

## Resolution outcome
1. **Do not collapse the 56 candidates into 28 assets merely because the ticker matches.** Kifpool/Bit24 evidence confirms multiple distinct projects in several groups.
2. **Do not accept Tabdeal's ticker-only CoinGecko assignment as canonical proof.** The observation matcher needs a review state for ticker-only ambiguity and should not mark it `matched` solely on ticker equality.
3. AERO is a special case: CoinGecko currently says Aerodrome Finance was rebranded to Aero and migrated to a new token page. Treat the two IDs as a possible migration/alias relation, not as two simultaneously tradable assets, until contract/migration provenance is verified.
4. The current Production schema has one curated ticker guard and the refresh/order/price paths still rely on ticker text. It cannot safely display and price all 56 distinct canonical assets with the existing one-ticker-one-identity assumption.
5. **No safe Production catalog insert is available for the full set under the present schema.** Bypassing the guard, fabricating alternate tickers, or enabling pairs would risk incorrect price routing. This is not a refusal to add the assets; it identifies the required implementation boundary.

## Required implementation before all 56 can be admitted
- Introduce canonical asset identity in the display catalog independently of the exchange ticker.
- Store provider market symbols as exchange-specific aliases, not as the canonical asset ticker.
- Key market-price records and refresh mapping by canonical asset/pair identity; reject duplicate source mappings before upsert.
- Propagate immutable pair identity through order placement, trades, reservations, workers, conditional orders, Stop-Limit parent/child, cancellation and admin controls before any pair activation.
- Add source-faithful tests for ambiguous ticker-only matching, alias/rebrand migration, duplicate price targets and full order lifecycle.
- Reconcile the 17 missing applied migration sources, 20 timestamp mismatches and two legacy local price-function migrations before preparing any deployable migration.

## Safety boundary
This review is based on live Production SELECTs plus exchange-provided observation payloads and current public CoinGecko pages. It did not alter observations, canonical symbols, catalog rows, pairs, prices, financial records, functions, triggers, ACLs, RLS, cron or workers. PR #73 remains Draft; no merge/deploy/db push is authorized.
