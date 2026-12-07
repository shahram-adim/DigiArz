# Kifpool 525-asset depth screen (read-only, 2026-12-07)

## Scope and evidence
- Source: GitHub Actions run 47771573392, artifact `kifpool-venue-preflight`, generated 2026-12-07T07:27:06Z.
- Candidate input: 727 rows; 713 unique unambiguous input mappings; 14 rejected as invalid/ambiguous.
- Venue rows: 894. Exact active USDT markets: 893; two-sided positive books: 893; known minimum rules: 894.
- Fresh timestamped rows and preflight passes: 752, representing 525 unique canonical assets (Gate.io 489 rows; KuCoin 263 rows).
- Venue coverage by canonical asset: 227 on both venues, 262 Gate.io only, 36 KuCoin only.
- Provider errors: 0.

## Snapshot depth calculation
Used the 20 bid and 20 ask levels returned in each passing row. Quote notional at each level is price × base quantity. For a buy, quote notional is consumed from asks; for a sell, from bids. Impact is volume-weighted average execution price versus the best ask (buy) or best bid (sell). These are indicative top-20-level snapshot calculations, not a live execution test.

| Measure | Result |
|---|---:|
| Median spread | 0.4950% |
| 75th percentile spread | 1.2763% |
| 90th percentile spread | 3.8066% |
| 95th percentile spread | 7.2108% |
| 99th percentile spread | 19.4813% |
| Maximum spread | 109.4801% |

### Quote-notional depth coverage and estimated impact

| Order notional | Side | Covered rows | Insufficient top-20 depth | Median impact | 90th percentile impact |
|---:|---|---:|---:|---:|---:|
| 100 USDT | Buy | 747/752 | 5 | 0.1247% | 3.0565% |
| 100 USDT | Sell | 746/752 | 6 | 0.1022% | 2.8563% |
| 1,000 USDT | Buy | 487/752 | 265 | 0.4550% | 3.8167% |
| 1,000 USDT | Sell | 492/752 | 260 | 0.3564% | 2.0543% |

Venue split for 1,000 USDT top-20 coverage:
- Gate.io: 282/489 buy; 283/489 sell.
- KuCoin: 205/263 buy; 209/263 sell.

## Decision
This screen shows that a timestamp-fresh, active market and positive two-sided book are not sufficient to establish useful execution liquidity. A substantial portion of rows cannot cover 1,000 USDT within the captured 20 levels; spread and impact tails are also wide. Do not approve any of these 525 assets for activation from this report alone.

## Required next gates
1. Apply explicit per-asset spread, side-specific slippage, minimum-notional, step-size, and maximum-order policies.
2. Repeat independent snapshots over time for the broader candidate set; reject stale, unchanged/cached-looking, crossed, or inconsistent books.
3. Validate venue identity and quote timestamp through the isolated execution adapter, then run isolated depth-consumption, reservation, fee, idempotency, and fill-provenance tests.
4. Keep Production read-only. No schema/RPC migration, pair activation, Cron/order-engine change, merge, or deployment is authorized by this audit.

This document is an offline analysis of a public read-only artifact. It is not trading advice or activation authorization.
