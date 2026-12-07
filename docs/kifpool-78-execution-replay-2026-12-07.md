# Kifpool 78-asset isolated execution replay

**Date:** 2026-12-07  
**Source fixture:** three-round public capture artifact from workflow [47778531761](https://github.com/shahram-adim/DigiArz/actions/runs/47778531761)  
**Replay CI:** [47782696261](https://github.com/shahram-adim/DigiArz/actions/runs/47782696261)  
**Evidence artifact:** `kifpool-78-execution-replay-evidence`, artifact ID `16043098317`, SHA-256 `8080b6539b2f690b0f1b23b13400671053db067ea79f9dd6ff1758e676864a59`.

## Results

- 454 venue markets passed all three read-only preflight rounds.
- 349 of those had at least 1,000 USDT depth on both sides when venue quantity increments were respected.
- 111 market rows passed the provisional spread/slippage screen, representing 78 distinct assets (60 Gate.io rows, 51 KuCoin rows).
- The offline replay sized and simulated both buy and sell for every shortlisted market: **222/222 full fills**, with 0.1% assumed quote fee.
- Each fill retains provider, venue symbol, provider timestamp, order-book ID when supplied, and a SHA-256 hash of the captured snapshot when no provider ID exists.

## Actual quote amounts after depth consumption

The quantity is derived from a 1,000-USDT target at the best quote, floored to the venue quantity step. The actual simulated execution amount therefore moves with the captured book:

| Side | Actual quote range | Aggregate simulated fee |
|---|---:|---:|
| Buy | 999.9426–1,004.4382404 USDT | 111.16901161799244 USDT |
| Sell | 995.07505–999.99999357 USDT | 110.82147781523558 USDT |

These values are important: **this replay is not a strict 1,000-USDT quote-budget guarantee**. Buy execution can exceed the nominal target after walking the book; sell proceeds can be lower. A production-ready quote-budget/reservation contract must cap buy spend and define sell quantity/proceeds explicitly before venue execution is considered.

The replay consumed 630 ask-side and 620 bid-side levels across the 222 orders; no replay used more than 18 of the 20 captured levels.

## Venue rule exception

The 1,000-USDT single-order size check found one exception across the 454 stable markets: KuCoin `SATS-USDT` exceeds its reported maximum base amount. It is not in the 111-row liquidity shortlist and was rejected by the rule gate; no split-order workaround was applied.

## Reproduction

```bash
node --test scripts/isolated-venue-execution-sim.test.mjs
node scripts/kifpool-venue-execution-replay.mjs round-1.json round-2.json round-3.json replay.json
```

All calculations use fixed-scale BigInt arithmetic. The replay uses captured historical books and a 30-second simulated age relative to each provider timestamp so the freshness check is deterministic. Fee rate is a simulation assumption of 0.1%, not a verified live venue fee schedule.

## Safety and decision

This is offline evidence for engineering review only. It is not a live quote, an execution guarantee, or approval to activate any pair. No provider order was submitted; no Supabase/Production writes, migrations, Cron or order-engine changes, merge, or deployment occurred. PR #82 remains Draft and unmerged.
