# Kifpool 755-market depth and slippage review — 2026-12-07

## Scope and safety
- Source: read-only public venue/order-book artifact from GitHub Actions run 47769069351, artifact 16036729770, captured at 2026-12-07T07:08:21.637Z.
- Candidate input: 727 rows; 713 unique/unambiguous canonical candidates; 14 rejected as invalid/ambiguous.
- Exact active USDT markets: 893; two-sided books: 893; known fresh provider timestamps <=60s: 755; preflight passes: 755.
- Provider errors: 0.
- Of the 755 passing markets, 492 were on Gate.io and 263 on KuCoin.
- Read-only analysis only. No credentials, Supabase, database writes, migrations, deployment, cron/worker changes, order-engine changes, pair activation, or merge.

## Reproducible 100 USDT book sweep
For each of the 755 fresh preflight-pass markets, use captured order-book levels (up to 20):
- Buy: consume asks until 100 USDT quote notional is filled; compute VWAP and compare with mid-price.
- Sell: calculate base quantity equal to 100 USDT / mid-price, consume bids for that quantity, compute VWAP and compare with mid-price.
- Mid-price is the arithmetic mean of best bid and best ask. Adverse buy/sell VWAP deviation from mid-price is reported as slippage percent.
- Decimal arithmetic is used for parsing and aggregation. This is a hypothetical captured-book calculation, not an actual fill or guarantee of executable liquidity.

## Results
- 748/755 markets had enough captured depth to complete both hypothetical 100 USDT sweeps.
- 2 additional markets completed buy only; 3 completed sell only; 2 completed neither side.
- Median spread among the 748 complete markets: 0.5077%; maximum: 109.4801%.
- Buy-side slippage median: 0.5446%; maximum: 152.9510%.
- Sell-side slippage median: 0.5161%; maximum: 75.0656%.
- Both sides at or below 0.5% modeled slippage: 310/755.
- Both sides at or below 1%: 458/755.
- Both sides at or below 2%: 569/755.
- Both sides at or below 3%: 614/755.
- Both sides at or below 5%: 651/755.

## Interpretation and blockers
- A preflight pass establishes only an active market, a positive two-sided book, a provider timestamp known and <=60 seconds old at capture, and known venue rules/increments.
- The sweep does not establish order-size-specific minimum-notional/quantity-step compatibility, actual fee tier, repeat stability, volatility tolerance, market impact beyond captured levels, venue/legal eligibility, or actual execution.
- A sizeable subset has wide spreads or material modeled slippage. Even the 458 markets at <=1% on both sides are not approved for activation.
- Next safe work: repeat snapshots for shortlisted candidates; validate exact-decimal minimum-notional, quantity-step, and price-tick compatibility at representative order sizes; confirm fee and risk gates; then run isolated demo-engine integration tests.

## Decision
No assets or pairs are activated. Keep all candidates non-tradable until every required gate passes and the owner explicitly approves any production change.
