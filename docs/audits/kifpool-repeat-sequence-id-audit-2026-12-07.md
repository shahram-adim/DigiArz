# Kifpool repeat snapshot and sequence-ID audit — 2026-12-07

## Scope and safety
Three independent read-only Gate.io order-book captures were collected about 35 seconds apart for the same 8 candidate USDT markets. Source: workflow run 47770947605, artifact 16037424831 (`kifpool-10-repeat-snapshots.zip`; actual input set is 8 markets). The Gate.io request used `with_id=true` and the report retained `order_book_id`. No Production changes and no activation authorization.

## Capture and preflight results
All 8 candidates were unambiguous exact active USDT markets with positive two-sided books and known minimum market rules in every round. No provider errors were reported.

| Round | Fresh provider timestamps / preflight passes | Quote freshness gate |
|---|---:|---|
| 1 | 5/8 | <=60 seconds |
| 2 | 7/8 | <=60 seconds |
| 3 | 6/8 | <=60 seconds |

The freshness threshold was not relaxed. A fresh timestamp is necessary but does not by itself establish liquidity stability or execution quality.

## Gate.io order-book sequence IDs and bid/ask fingerprints
Each row shows the three `order_book_id` values and SHA-256 prefixes for the normalized captured bid/ask arrays, in round order.

| Market | order_book_id (R1, R2, R3) | Bid/ask SHA-256 prefix (R1, R2, R3) |
|---|---|---|
| CGN_USDT | 113066855, 113066863, 113066865 | 707be09e7fac, e9e5123a061a, 8cb53081902a |
| CRU_USDT | 680991851, 680991851, 680991851 | 1f9b3fe4c181, 1f9b3fe4c181, 1f9b3fe4c181 |
| GALFAN_USDT | 176331562, 176331564, 176331574 | cf7f38b8b448, aec1c31fe495, 75d008cd4353 |
| IQ_USDT | 151125919, 151125938, 151125938 | e2c51ba619fe, a9408a685ab1, a9408a685ab1 |
| KEKIUS_USDT | 834833508, 834833510, 834833514 | 67244dea4f45, 67244dea4f45, b16534091489 |
| NCN_USDT | 210116700, 210116700, 210116702 | bfce5a5ae3dd, bfce5a5ae3dd, bfce5a5ae3dd |
| VERT_USDT | 93697541, 93697543, 93697543 | 3107be473634, fac2a6b61533, fac2a6b61533 |
| ZKL_USDT | 347965462, 347965462, 347965462 | f90c87d956de, f90c87d956de, f90c87d956de |

## Interpretation
- CGN and GALFAN: sequence IDs and captured bid/ask arrays changed in all three rounds.
- KEKIUS: sequence ID changed each round, while rounds 1 and 2 had identical captured bid/ask arrays. The sequence ID indicates intervening order-book updates, but not necessarily changes in the captured top levels.
- IQ: sequence ID and captured book changed between rounds 1 and 2; both remained the same in round 3.
- CRU and ZKL: sequence IDs and captured bid/ask arrays remained unchanged across all three rounds. This is inconclusive: it can reflect no relevant book updates or an upstream/cache behavior; more observation is required.
- NCN: sequence ID and captured book remained the same in rounds 1 and 2, then changed in round 3.
- VERT: sequence ID and captured book changed between rounds 1 and 2, then remained the same in round 3.

Sequence IDs improve observability but do not alone prove that a response was uncached or that a market is suitable for trading. Keep the provider timestamp <=60s gate and require additional independent captures, actual fee/min-notional validation, depth/slippage thresholds, and venue-bound execution tests.

## CI verification
- Read-only venue preflight run 47770926019: success; report artifact 16037999291.
- Three-round repeat snapshot run 47770947605: success; artifact 16037424831.
- Exact-decimal/integration run 47770932971: success (commit b22f10c...).
- Exact-decimal/integration run 47770952748: success on PR head 3518b38c6d32f7c79c6eeaf0d7897693ab8fb843. All listed test, disposable-PostgreSQL atomicity/lock-timeout/rollback, two-session race, and isolated Limit/Stop-Limit/TP-SL lifecycle steps passed.

## Decision
No market is approved for activation by this audit. No PR merge, deployment, Supabase migration, Production write, order-engine/Cron modification, or pair activation was performed. Continue only with read-only evidence collection and isolated fixture testing until all venue-specific execution gates are satisfied and the owner explicitly approves any Production change.
