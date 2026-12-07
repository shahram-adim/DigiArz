# Kifpool 741-row depth, slippage and order-rule screen — 2026-12-07

## Source and safety
- Source: successful Exact Decimal workflow run #4183, artifact `kifpool-venue-preflight` (ID `16057766597`), generated `2026-12-07T12:00:19.944Z`.
- Artifact SHA-256: `0a1071a8be44db5254a8573a1dbac42cfb4081addfbc035bdecea429d71d9efc`.
- Input: 727 Kifpool candidate rows; 713 unique/unambiguous canonical candidates; 14 rejected as ambiguous/invalid.
- The artifact contains 892 venue-market rows; 741 passed all active-market, two-sided-book, fresh timestamp, known minimum-rule and execution-increment checks. Passing rows: 480 Gate.io and 261 KuCoin, representing 515 distinct canonical assets.
- Read-only captured public order books, up to the levels present in the artifact. No credentials, paid APIs, Supabase, DB writes, migrations, production changes, deployment, cron/worker changes, order-engine changes, pair activation, or merge.

## Method
- All depth and notional calculations use Python Decimal over the captured decimal strings; no binary floating-point arithmetic is used for the calculations.
- For each passing market, simulate quote-notional sweeps against asks (buy) and bids (sell), consuming captured levels until the target is reached or the captured book is exhausted.
- Depth coverage is counted independently for buy and sell; “both” requires both sides to reach the full target.
- VWAP slippage is measured against the best ask for buys and best bid for sells. It excludes fees, latency, market movement after capture, and depth beyond the captured levels.
- Static order-rule compatibility is checked at 10, 100 and 1,000 USDT using venue quantity_step, min_base_amount, min_quote_amount, min_funds, max_base_amount and max_quote_amount where supplied. Buy sizing references best ask; sell sizing references mid-price; quantity is rounded down to quantity_step. This is a simplified sizing screen, not endpoint-complete order validation.

## Results

### Spread and depth
Across 741 passing venue-market rows:
- Median spread: 46.19 bps; 90th percentile: 315.13 bps; 95th percentile: 598.50 bps.
- 206/741 rows (27.8%) have spread <=25 bps; 69/741 (9.3%) have spread <=10 bps.

| Target notional | Buy sides covered | Sell sides covered | Both sides covered |
|---:|---:|---:|---:|
| 10 USDT | 741 | 741 | 741 |
| 100 USDT | 737 | 734 | 731 |
| 500 USDT | 619 | 621 | 573 |
| 1,000 USDT | 507 | 488 | 434 |
| 5,000 USDT | 197 | 175 | 145 |
| 10,000 USDT | 106 | 107 | 87 |

At 1,000 USDT, among sides that could reach the full target, median modeled slippage was 43.63 bps for buys and 38.98 bps for sells. Only 507 buy sides and 488 sell sides had enough captured depth; the rest are not counted as successful full-notional sweeps.

### Strict liquidity shortlist
Applying all three snapshot filters — both sides cover the target, spread <=25 bps, and buy/sell VWAP slippage <=50 bps — gives:

| Target notional | Venue-market rows | Distinct assets | Gate.io rows | KuCoin rows |
|---:|---:|---:|---:|---:|
| 100 USDT | 160 | 121 | 91 | 69 |
| 500 USDT | 120 | 87 | 67 | 53 |
| 1,000 USDT | 101 | 71 | 56 | 45 |

The 101 rows / 71 assets at 1,000 USDT are provisional research candidates only. They are not approved or enabled pairs.

### Static venue order-rule sizing
| Quote target | Both-side rule-compatible rows | Failed rows |
|---:|---:|---:|
| 10 USDT | 741/741 | 0 |
| 100 USDT | 741/741 | 0 |
| 1,000 USDT | 738/741 | 3 |

The three 1,000-USDT failures are KuCoin BRISE-USDT, SATS-USDT and VINU-USDT: rounded base quantity exceeds the reported max_base_amount. Keep these blocked at this target unless a fresh venue rules response and sizing check proves compatibility. No captured best-price or consumed-level price-step violations were observed in the 1,000-USDT sizing screen.

## Interpretation and remaining blockers
- A fresh timestamp and valid metadata do not imply adequate liquidity: only 434/741 rows covered both sides for 1,000 USDT, and only 101 rows met the combined 25-bps spread / 50-bps VWAP-slippage research filter.
- The order books are snapshots and depth-limited. “Insufficient” means the requested notional could not be reached within the captured levels; it does not prove the full live venue book is empty.
- The 741-row result is a single capture, not repeated stability evidence. It must not be conflated with the separate three-round 454-row stability study.
- Fee tier, endpoint-specific quote increment semantics, account/region eligibility, balance/reservation behavior, continuous freshness, and live execution remain unverified.
- Existing isolated execution replay and venue gate code are not wired into the live order engine. No candidate is authorized for activation by this report.

## Decision
Retain all 741 rows as non-enabled research data. The 101-row 1,000-USDT strict shortlist may proceed only to repeated read-only snapshots and isolated fixture validation. Keep BRISE, SATS and VINU blocked at 1,000 USDT. Any runtime integration, pair activation, or Production change requires separate explicit owner approval.
