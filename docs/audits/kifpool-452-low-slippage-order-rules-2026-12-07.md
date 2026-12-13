# Kifpool low-slippage 452-market order-rule screen — 2026-12-07

## Scope and safety
- Source: public read-only artifact from Actions run 47772561385, artifact 16038477961, generated 2026-12-07T07:34:28.217Z.
- Start set: 743 timestamp-fresh venue-market rows across 516 canonical assets.
- Low-slippage shortlist: 452 venue-market rows (301 unique canonical assets) with enough captured top-20 depth for both hypothetical 100 USDT sweeps and modeled VWAP slippage <=1.0% on both buy and sell sides.
- Venue rows in shortlist: Gate.io 269; KuCoin 183.
- This is offline analysis of public snapshot data, not an order submission or execution test. No credentials, Supabase, DB writes, migrations, deployment, cron/worker changes, order-engine changes, pair activation, or merge.

## Exact-decimal rule screen
For each of the 452 shortlisted market rows:
- Test hypothetical quote sizes of 10, 100 and 1,000 USDT.
- Buy quantity = quote size / best ask, rounded down to venue quantity_step.
- Sell quantity = quote size / mid-price, rounded down to venue quantity_step.
- Check positive quantity, min_base_amount, min_quote_amount, min_funds, max_base_amount, max_quote_amount where supplied.
- Check captured best bid and ask are exact multiples of price_step.
- Use Decimal arithmetic on the exact decimal strings in the artifact.
- This simplified screen does not validate every order type, endpoint-specific quote_increment behavior, actual venue fee tier, balances/reservations, latency, market impact beyond captured levels, or live execution.

## Results
| Quote size | Both-side rule-compatible rows | Failed rows |
|---|---:|---:|
| 10 USDT | 452/452 | 0 |
| 100 USDT | 452/452 | 0 |
| 1,000 USDT | 451/452 | 1 |

- All 452 rows had captured best bid and ask aligned to price_step.
- The only 1,000 USDT failure was KuCoin SATS-USDT (canonical asset satoshis-vision): rounded quantity exceeded max_base_amount on both buy and sell calculations.
- SATS-USDT remains blocked at 1,000 USDT on this snapshot. Do not infer it fails at smaller sizes from this result.

## Interpretation and remaining blockers
- These are snapshot-based static rule checks, not proof of executable orders.
- The modeled 1% slippage threshold is a research filter, not an approved production/demo policy.
- Actual venue fee tier is not verified; the project's 0.1% demo fee must not be presented as the venue's real fee.
- Need repeated time-window snapshots for these shortlisted rows, authoritative venue fee/rule semantics (including quote increments), balance/reservation and exact-decimal fill integration tests in isolated fixtures, plus risk/eligibility review.
- No pair or asset is approved for activation by this report. All remain disabled until all gates pass and the owner separately approves any production change.

## Decision
Advance the 452 venue-market rows / 301 canonical assets to repeat and isolated integration validation only. Keep all candidates non-tradable.
