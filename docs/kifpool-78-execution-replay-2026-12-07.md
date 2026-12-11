# Kifpool 78-asset isolated execution replay

**Date:** 2026-12-07  
**Source fixture:** three-round public capture artifact from workflow [47778531761](https://github.com/shahram-adim/DigiArz/actions/runs/47778531761)  
**Replay CI:** [47783003585](https://github.com/shahram-adim/DigiArz/actions/runs/47782919885)  
**Evidence artifact:** `kifpool-78-execution-replay-evidence`, artifact ID `16043119270`, SHA-256 `e8853bfd3ba715e22f1e63e920bdd42d539ac542d0efebd93730fe7fe8aef941`.

## Results

- 454 venue markets passed all three read-only preflight rounds.
- 349 of those had at least 1,000 USDT depth on both sides when venue quantity increments were respected.
- 111 market rows passed the provisional spread/slippage screen, representing 78 distinct assets (60 Gate.io rows, 51 KuCoin rows).
- The offline replay sized and simulated both buy and sell for every shortlisted market: **222/222 full fills**, with 0.1% assumed quote fee.
- Each fill retains provider, venue symbol, provider timestamp, order-book ID when supplied, and a SHA-256 hash of the captured snapshot when no provider ID exists.

## Actual quote amounts after depth consumption

The buy replay now enforces a **hard 1,000-USDT quote-spend ceiling**, consuming asks only while the next venue-valid quantity increment remains within budget. The maximum unused budget caused by quantity-step granularity was 0.61776 USDT.

Sell quantity is sized to 1,000 USDT at the best bid, then bids are consumed; realized proceeds can be lower because of spread and depth.

| Side | Actual quote range | Aggregate simulated fee |
|---|---:|---:|
| Buy (hard spend cap) | 999.38224–999.9999999999997 USDT | 110.9979925083968156 USDT |
| Sell (best-bid target size) | 995.07505–999.99999357 USDT | 110.8214778152355879 USDT |

The replay produced **222/222 full simulated side orders** across 111 markets, with an assumed 0.1% fee. It consumed 630 ask-side and 620 bid-side levels; no order used more than 18 of the 20 captured levels. Fees are calculated on the actual simulated quote amount.

This is still not a production reservation contract: sell quantity/proceeds policy, fee-asset selection, venue fee schedules, quote freshness at acceptance, latency and book movement must be integrated and tested before any live venue execution design can be approved.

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
