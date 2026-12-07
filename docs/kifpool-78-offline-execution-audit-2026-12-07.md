# Kifpool 78-asset offline execution audit

**Date:** 2026-12-07  
**Evidence:** Three captured public preflight rounds, workflow [47778531761](https://github.com/shahram-adim/DigiArz/actions/runs/47778531761), with round-3 books up to 20 levels.

## Results

- Stable venue-market rows across all rounds: **454**.
- Rows with enough captured depth for 1,000 USDT on both sides: **349**.
- Rows passing spread <=25 bps and buy/sell VWAP slippage <=50 bps at 1,000 USDT: **111**.
- Distinct canonical assets: **78** (60 Gate.io rows, 51 KuCoin rows).

The 78 symbols are recorded in `assets/kifpool-78-execution-candidates-2026-12-07.txt`.

## Rule sizing exception

All 454 stable rows were separately checked for a 1,000-USDT single-order size, floored to venue quantity increments and checked against min/max base and quote rules. **KuCoin SATS-USDT** exceeds the published maximum base amount for a single 1,000-USDT order on both sides. It is not in the 111-row liquidity shortlist because its spread exceeds 25 bps. Do not treat it as a valid single-order candidate.

## Method and limitations

Reproduce with `python scripts/kifpool_execution_audit.py round-1.json round-2.json round-3.json --output audit.json`. All arithmetic uses Python `Decimal` over provider-native price/size strings. Depth is consumed in book order to reach 1,000 USDT; VWAP slippage is measured against best ask/bid and spread against midpoint. Rule sizing is a separate best-quote estimate.

Fees, latency, book movement and impact beyond the captured 20 levels are excluded. Captured books are historical evidence, not current quotes or execution guarantees.

## Safety decision

This is a review queue for further isolated tests only, not approval to activate pairs. No Production/Supabase writes, migrations, Cron/order-engine changes, merge, or deployment. PR remains Draft and unmerged.
