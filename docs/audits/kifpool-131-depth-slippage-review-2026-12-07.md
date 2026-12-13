# Kifpool 131-market live recheck: depth and slippage review

- Source run: https://github.com/shahram-adim/DigiArz/actions/runs/47766165462
- Snapshot: 2026-12-07T06:44:45.540Z
- Input: 131 unique, unambiguous canonical candidates
- Venue observed: Gate.io spot USDT (all 131 records)
- Scope: offline analysis of the captured public order-book snapshot; no live execution, no activation, no database writes.

## Snapshot results

- 131/131 matched active USDT markets with two-sided books.
- 131/131 had minimum rule metadata and execution increments.
- 33/131 had provider timestamps within the 60-second policy; 98 had no provider timestamp and therefore fail freshness.
- Among the 33 timestamp-fresh markets, median top-of-book spread was approximately 1.010%; observed range was 0.195% to 9.137%.
- Cumulative quote notional across the captured 20-level book: 31/33 had at least 100 USDT on both bid and ask sides; 2 did not.
- A hypothetical 100-USDT sweep could be fully filled on both sides for 31/33. Only 10/33 had modeled VWAP slippage <=1% on both buy and sell sides.

## Interpretation

A two-sided book and known increments do not establish usable liquidity. Several timestamp-fresh markets have wide spreads or severe modeled slippage; some cannot support a 100-USDT sweep on one side. The 33 are therefore not approved for activation. The 98 missing provider timestamps remain unverified; do not replace provider event time with local capture time or relax the 60-second freshness gate.

## Calculation method and limitations

For each of the 33 timestamp-fresh markets, sum price × quantity across the captured bid and ask levels. Simulate a 100-USDT marketable sweep by consuming asks for a buy and bids for a sell, using decimal arithmetic, and calculate VWAP deviation from the best quote. These are single-snapshot diagnostics, not guaranteed fills or a persistent liquidity assessment. This review does not yet test repeat snapshots, fee impact, minimum notional/amount compatibility for the hypothetical trade, volatility, or the production execution engine.

## Safety

Read-only research only. No Supabase, production schema, market prices, order engine, Cron, deployment, merge, or asset activation was changed. PR remains Draft.
