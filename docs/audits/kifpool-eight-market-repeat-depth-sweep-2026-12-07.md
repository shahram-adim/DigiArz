# Kifpool eight-market repeat depth sweep — 2026-12-07

## Scope and method
Read-only analysis of the three-round Gate.io artifact from workflow run 47770947605 (artifact 16037424831). Eight exact active USDT markets were captured, with up to 20 bid and 20 ask levels per round. Each hypothetical sweep uses exact decimal arithmetic over the captured levels and a 10, 100, or 1,000 USDT notional. Buy impact is buy VWAP above captured mid; sell impact is captured mid above sell VWAP. This excludes fees, latency, queue priority, adverse selection, and any execution guarantee. Insufficient depth means the captured 20 levels could not complete the requested notional.

Fresh provider timestamp counts (<=60s): round 1 5/8, round 2 7/8, round 3 6/8. All eight markets had active-market, two-sided-book, known market rules, and known execution-increment checks pass in all three rounds. No provider errors. A stale timestamp still disqualifies a capture from freshness-gated use even when the book exists.

## Slippage results (percent)
Each cell is buy / sell impact. NA means insufficient captured depth on that side.

| Market | Round | Spread | 10 USDT | 100 USDT | 1,000 USDT |
|---|---:|---:|---:|---:|---:|
| CGN | 1 | 0.6787 | 0.3393 / 0.3564 | 0.4360 / 0.9153 | 1.2539 / 3.2189 |
| CGN | 2 | 0.4184 | 0.2092 / 0.2092 | 0.4304 / 0.7549 | 1.3384 / 3.0437 |
| CGN | 3 | 0.5749 | 0.2874 / 0.2874 | 0.4556 / 0.8962 | 1.3073 / 3.3866 |
| CRU | 1 | 0.4000 | 0.2000 / 0.2000 | 0.4967 / 0.5135 | NA / NA |
| CRU | 2 | 0.4000 | 0.2000 / 0.2000 | 0.4967 / 0.5135 | NA / NA |
| CRU | 3 | 0.4000 | 0.2000 / 0.2000 | 0.4967 / 0.5135 | NA / NA |
| GALFAN | 1 | 1.0731 | 0.5366 / 0.5366 | 0.6950 / 0.5966 | NA / NA |
| GALFAN | 2 | 1.0952 | 0.5476 / 0.5476 | 0.7060 / 0.5881 | NA / NA |
| GALFAN | 3 | 1.0952 | 0.5476 / 0.5476 | 0.8223 / 0.5681 | NA / NA |
| IQ | 1 | 0.5538 | 0.2769 / 0.2769 | 0.6070 / 0.2769 | 0.8935 / 0.8090 |
| IQ | 2 | 0.5347 | 0.2673 / 0.2673 | 0.9195 / 0.2838 | 1.3021 / 0.8156 |
| IQ | 3 | 0.5347 | 0.2673 / 0.2673 | 0.9195 / 0.2838 | 1.3021 / 0.8156 |
| KEKIUS | 1 | 4.6142 | 2.3172 / 2.3071 | 2.8862 / 2.3286 | 10.3575 / 5.0690 |
| KEKIUS | 2 | 4.6142 | 2.3172 / 2.3071 | 2.8862 / 2.3286 | 10.3575 / 5.0690 |
| KEKIUS | 3 | 4.5623 | 2.2913 / 2.2812 | 2.9018 / 2.3027 | 10.3856 / 5.0438 |
| NCN | 1 | 0.2261 | 0.1130 / 0.1130 | 0.3307 / 0.2700 | 1.7873 / 2.7302 |
| NCN | 2 | 0.2261 | 0.1130 / 0.1130 | 0.3307 / 0.2700 | 1.7873 / 2.7302 |
| NCN | 3 | 0.2261 | 0.1130 / 0.1130 | 0.3307 / 0.2700 | 1.7873 / 2.7302 |
| VERT | 1 | 0.3761 | 0.1880 / 0.1880 | 0.5106 / 0.5640 | 23.4141 / 71.1461 |
| VERT | 2 | 0.3761 | 0.1880 / 0.1880 | 0.5106 / 0.5640 | 23.4141 / 71.1462 |
| VERT | 3 | 0.3761 | 0.1880 / 0.1880 | 0.5106 / 0.5640 | 23.4141 / 71.1462 |
| ZKL | 1 | 0.9350 | 0.4675 / 0.4675 | 0.9102 / 0.7090 | 2.9070 / 3.2120 |
| ZKL | 2 | 0.9350 | 0.4675 / 0.4675 | 0.9102 / 0.7090 | 2.9070 / 3.2120 |
| ZKL | 3 | 0.9350 | 0.4675 / 0.4675 | 0.9102 / 0.7090 | 2.9070 / 3.2120 |

## Findings
- NCN has the lowest modeled spread (0.2261%) and low modeled impact through 100 USDT, but 1,000 USDT impact rises to about 1.79% buy and 2.73% sell. Its captured bid/ask arrays and sequence ID were unchanged across all three rounds even though round 3's provider timestamp was fresh; this needs longer independent observation before relying on stability.
- CRU has a 0.4% spread and near-0.5% modeled impact at 100 USDT, but the captured top 20 levels do not support 1,000 USDT on either side. Sequence ID and captured book were unchanged in all three rounds, and round 3 timestamp was stale.
- CGN supports all three modeled notionals, but 1,000 USDT impact is about 1.25–1.34% buy and 3.04–3.39% sell; sell-side depth is materially weaker.
- IQ supports 1,000 USDT in this capture, but round 2 and 3 sequence IDs and books were identical; 100 USDT buy impact is about 0.92% in those rounds.
- GALFAN does not support 1,000 USDT; 10 USDT impact is already about 0.54–0.55%.
- KEKIUS has a 4.56–4.61% spread and more than 2.28% impact even at 10 USDT; reject under ordinary low-slippage thresholds.
- VERT has modest spread but extreme 1,000 USDT impact (about 23.4% buy and 71.1% sell); this is a depth warning despite apparently attractive top-of-book spread.
- ZKL has identical captured book and sequence ID in all rounds; 100 USDT buy impact is about 0.91% and 1,000 USDT about 2.91–3.21%. Freshness failed in round 3.

## Gate decision
This is a screening artifact, not activation evidence. No market is approved. Before any activation, require repeated fresh captures with independently validated provider update semantics, order-size-specific min/max and precision checks, fee-inclusive slippage and depth limits, and venue-bound execution tests in disposable fixtures. No Production writes, migrations, order-engine/Cron changes, merge, deployment, or pair activation were performed.
