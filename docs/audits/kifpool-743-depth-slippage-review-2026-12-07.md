# Kifpool 743-market depth and slippage review — 2026-12-07

## Scope and safety
- Source: read-only public venue preflight artifact from GitHub Actions run 47772561385, artifact 16038477961, generated at 2026-12-07T07:34:28.217Z.
- Candidate input: 727 rows; 713 unique/unambiguous canonical candidates; 14 rejected as invalid/ambiguous.
- Exact active USDT markets: 893; two-sided books: 893; timestamp-known fresh books (provider timestamp <=60s): 743; preflight passes: 743.
- Unique canonical assets among passing markets: 516.
- Passing venue rows: Gate.io 480; KuCoin 263.
- Provider errors: 0.
- Read-only artifact analysis only. No credentials, Supabase, database writes, migrations, deployment, cron/worker changes, order-engine changes, pair activation, or merge.

## Reproducible 100 USDT depth sweep
For each of the 743 fresh preflight-pass markets, use captured top-20 order-book levels:
- Buy: consume asks until 100 USDT quote notional is filled; compute VWAP and compare with mid-price.
- Sell: calculate base quantity equal to 100 USDT / mid-price, consume bids for that quantity, compute VWAP and compare with mid-price.
- Mid-price is the arithmetic mean of best bid and best ask.
- Adverse buy/sell VWAP deviation from mid-price is reported as slippage percent.
- Decimal arithmetic is used for parsing, sweep accumulation, and aggregation. Percentiles use nearest-rank (ceil(p*n)).
- This is a hypothetical captured-book calculation, not an actual fill or guarantee of executable liquidity.

## Results
- 735/743 markets had enough captured top-20 depth to complete both hypothetical 100 USDT sweeps; 8 did not.
- Median spread among the 735 complete markets: 0.4877%; p90: 3.2619%; maximum: 109.4801%.
- Buy-side slippage median: 0.5203%; p90: 4.1062%; maximum: 180.4757%.
- Sell-side slippage median: 0.4968%; p90: 3.8922%; maximum: 75.0656%.
- Both sides at or below 0.5% modeled slippage: 320/743.
- Both sides at or below 1%: 452/743.
- Both sides at or below 2%: 565/743.
- Both sides at or below 3%: 611/743.
- Both sides at or below 5%: 660/743.

## Interpretation and blockers
- A preflight pass establishes only an active market, positive two-sided book, provider timestamp known and <=60 seconds old at capture, and known venue rules/increments.
- The sweep does not establish order-size-specific minimum-notional/quantity-step compatibility, actual fee tier, repeat stability, volatility tolerance, market impact beyond captured levels, venue/account eligibility, or actual execution.
- Wide spreads and high modeled slippage make a substantial subset unsuitable for blanket enablement. Even the 452 markets at <=1% modeled slippage on both sides are not approved for activation.
- Next safe work: repeat snapshots for shortlisted candidates; validate exact-decimal minimum-notional, quantity-step, and price-tick compatibility at representative order sizes; confirm fee and risk gates; then run isolated demo-engine integration tests.

## Decision
No assets or pairs are activated. Keep all candidates non-tradable until every required gate passes and the owner explicitly approves any production change.
