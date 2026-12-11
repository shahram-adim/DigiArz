# Kifpool 452 shortlist — repeat stability and depth/slippage audit

**Date:** 2026-12-07  
**Scope:** Public, read-only Gate.io and KuCoin snapshots from the three-round repeat run.  
**Workflow run:** [47778531761](https://github.com/shahram-adim/DigiArz/actions/runs/47778531761)  
**Artifact:** `kifpool-452-shortlist-repeat-evidence` (ID `16040972814`)  
**Artifact SHA-256:** `cea7efdd3f37ef70ac573b2f7e26b40c09f651babb3feeecf3b5e4652e874979`

## Repeat stability

The input shortlist contains 301 unique, unambiguous canonical candidates. Each round observed 494 exact active USDT venue markets. Every round reported 493 two-sided books and all 494 markets had minimum trading rules and execution increments known. Fresh provider timestamps and the full preflight pass count varied slightly:

| Round | Timestamp-fresh books | Preflight passes |
|---|---:|---:|
| 1 | 467 | 466 |
| 2 | 470 | 469 |
| 3 | 472 | 471 |

The intersection of passing rows across all three rounds, keyed by provider + venue symbol + CoinGecko ID, is **454 stable venue-market rows representing 279 distinct assets**. This is not 454 unique assets. Venue breakdown: **255 Gate.io rows** and **199 KuCoin rows**; 175 of the 279 assets have stable markets on both venues. Therefore 22 of the 301 shortlist assets had no stable passing venue row across all three captures.

## Round-3 depth and slippage assessment

Calculations use decimal arithmetic over the captured top-of-book and up to 20 bid/ask levels for each of the 454 stable rows. For each side, the calculation consumes levels until the requested USDT notional is reached, computes volume-weighted execution price, and compares it with the best price on that side. Buy slippage is (VWAP / best ask - 1); sell slippage is (1 - VWAP / best bid). Results exclude fees and latency after capture.

| Target notional | Markets with both sides covered | Buy sides covered | Sell sides covered |
|---:|---:|---:|---:|
| 100 USDT | 454 / 454 | 454 | 454 |
| 500 USDT | 425 / 454 | 434 | 436 |
| 1,000 USDT | 349 / 454 | 372 | 390 |
| 5,000 USDT | 139 / 454 | 170 | 163 |
| 10,000 USDT | 79 / 454 | 93 | 96 |

At 1,000 USDT, 146 of 908 market-side calculations could not reach the target notional within the captured depth. At 5,000 USDT, 575 sides were insufficient; at 10,000 USDT, 719 sides were insufficient.

### Spread and slippage distribution

Spread is measured in basis points from the captured best bid/ask. Across 454 stable rows: median **33.28 bps**, 90th percentile **110.61 bps**, 95th percentile **139.86 bps**; only 181/454 rows (39.9%) were at or below 25 bps, and 69/454 (15.2%) at or below 10 bps.

Across market sides that could fill the full requested 1,000 USDT within the captured levels (762 sides): median estimated slippage **28.45 bps**, 90th percentile **124.65 bps**, 95th percentile **181.37 bps**. At 5,000 USDT, only 333/908 sides could be fully filled; their median slippage was **41.60 bps** and 95th percentile **214.77 bps**. These distributions include thin/outlier books and are not an execution-quality guarantee.

## Interpretation and release gate

- The repeat run establishes short-window persistence of a preflight result for 279 assets on 454 venue markets; it does **not** establish continuous availability.
- The captured books are depth-limited snapshots (at most 20 levels), not complete venue order books. “Insufficient” means the requested notional was not reached within the captured levels.
- The spread and slippage results show that a large fraction of markets are unsuitable for meaningful notional sizes without further filtering. Passing the metadata/timestamp preflight alone is not enough.
- This analysis does not prove that DigiArz's current execution engine can route to or fill against either venue. Current production schema/RPCs still lack the required venue-bound quote/book and fill provenance model.
- No pair activation is authorized by this report. Further work must define conservative liquidity/slippage thresholds, verify venue min-notional/quantity/price increments against the intended demo order sizes, and complete isolated venue-bound execution tests before any production change is proposed.

## Safety

Read-only public market data only. No Supabase access or writes, migrations, production changes, Cron changes, order-engine changes, pair activation, merge, or deployment were performed. PR remains Draft and unmerged.
