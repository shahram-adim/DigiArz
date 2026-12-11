# Kifpool 10-market repeat snapshot: fee and minimum-order review

Date: 2026-12-07  
Evidence: GitHub Actions run [47767359932](https://github.com/shahram-adim/DigiArz/actions/runs/47767359932), artifact `kifpool-10-repeat-snapshots` (three public read-only snapshots, 35 seconds apart).

## Scope and safety

This is an offline review of captured public Gate.io order-book snapshots. It does not call private fee endpoints, submit orders, access Supabase, write production data, activate pairs, or alter the order engine. The project's 0.1% demo fee is used only as a modeling assumption; actual venue fee tier and tokenized-stock eligibility are not verified.

## Repeat freshness

| Market | Fresh provider timestamps (<=60s) | Spread range | Gate.io minimum quote | Minimum base | Quantity step | Price step |
|---|---:|---:|---:|---:|---:|---:|
| CSCOON_USDT | 3/3 | 0.5604–0.5695% | 3 USDT | 0.001 | 0.001 | 0.01 |
| PEPON_USDT | 3/3 | 0.9152–1.0729% | 3 USDT | 0.001 | 0.001 | 0.01 |

Only these two of the ten candidates were fresh in all three captures. The other eight must not be described as repeat-fresh on this evidence.

## Hypothetical 100 USDT depth sweep

For each captured book, a hypothetical 100 USDT buy was swept through asks; a sell of base quantity equivalent to 100 USDT at the mid-price was swept through bids. The table shows book VWAP slippage versus mid, then the approximate total one-way impact including a 0.1% fee assumption.

| Market | Buy slippage | Buy incl. 0.1% fee | Sell slippage | Sell incl. 0.1% fee |
|---|---:|---:|---:|---:|
| CSCOON | 0.2802–0.2848% | 0.3802–0.3848% | 0.2802–0.2848% | 0.3799–0.3845% |
| PEPON | 0.4576–0.5365% | 0.5576–0.6365% | 0.7262–0.8048% | 0.8255–0.9040% |

All six hypothetical sweeps completed within the captured 20-level books. This does not prove executable fills: no live order, venue fee tier, market impact beyond captured levels, latency, minimum-notional rounding, or repeat-period liquidity stability was tested.

## Decision

- CSCOON and PEPON qualify only for the next isolated validation stage, not activation.
- Both are Ondo tokenized-stock instruments (Cisco and PepsiCo); legal/product eligibility, issuer/venue restrictions, corporate-action handling, and any geographic restrictions remain unverified and are blockers before considering user-facing demo availability.
- Require a longer multi-window sample, authoritative fee and precision validation, exact min-notional/quantity rounding tests, and symbol/asset identity review.
- Do not weaken the 60-second provider-timestamp gate.
- No production, database, migration, cron, worker, deployment, merge, or order-engine changes were made.
