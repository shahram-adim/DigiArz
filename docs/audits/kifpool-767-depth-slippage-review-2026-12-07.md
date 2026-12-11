# Kifpool 767-market depth and slippage review — 2026-12-07

## Scope and safety
- Source: read-only artifact from GitHub Actions run 47768035344, artifact 16037660302, generated 2026-12-07T07:01:04.850Z.
- Candidate input: 727 rows; 713 unique/unambiguous canonical candidates; 14 rejected as invalid/ambiguous.
- Exact active USDT markets: 893; two-sided books: 893; known fresh provider timestamps <=60s: 767; preflight passes: 767.
- Provider errors: 0.
- This is one public snapshot, not repeat-stability evidence. No credentials, Supabase, database writes, migrations, deployment, cron/worker changes, order-engine changes, pair activation, or merge.

## Reproducible 100 USDT book sweep
For each of the 767 fresh preflight-pass markets, use captured top-20 levels:
- Buy: consume asks until 100 USDT quote notional is filled; compare VWAP with mid-price.
- Sell: calculate base quantity equal to 100 USDT / mid-price, consume bids for that quantity; compare VWAP with mid-price.
- Slippage is adverse VWAP deviation from mid-price, in percent. This is a hypothetical book calculation, not an actual fill.
- Decimal arithmetic is used for parsing and aggregation; the source order-book levels are those captured in the artifact.

## Results
- 757/767 markets had enough captured top-20 depth to complete both hypothetical 100 USDT sweeps; 10 did not.
- Median spread: 0.5083%; maximum: 109.4801%.
- Buy-side slippage median: 0.5501%; maximum: 152.9510%.
- Sell-side slippage median: 0.4928%; maximum: 54.7401%.
- Both sides at or below 0.5% slippage: 332/767.
- Both sides at or below 1%: 472/767.
- Both sides at or below 2%: 584/767.
- Both sides at or below 3%: 631/767.
- Both sides at or below 5%: 670/767.

## Interpretation and blockers
- A preflight pass only establishes active market, two-sided book, provider timestamp freshness, and known venue rules/increments at capture time.
- The sweep does not establish minimum-notional/quantity-step compatibility for every user order, fee tier, repeat stability, volatility tolerance, market impact beyond captured 20 levels, venue eligibility, or actual execution.
- Wide spreads and high slippage make a substantial subset unsuitable for blanket enablement. Even the 472 markets under 1% modeled slippage on both sides are not approved for activation.
- Next safe work: repeat snapshots for shortlisted markets; exact-decimal min-notional/quantity-step/price-tick validation at representative order sizes; explicit fee and risk gates; then isolated demo-engine integration tests. Production rollout requires separate owner approval.

## Decision
No assets or pairs are activated. Keep all candidates non-tradable until every required gate passes and the owner explicitly approves any production change.
