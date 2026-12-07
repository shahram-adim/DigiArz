# Kifpool repeat shortlist — provisional liquidity gates

**Date:** 2026-12-07  
**Evidence:** Three-round repeat artifact `kifpool-452-shortlist-repeat-evidence`, run [47778531761](https://github.com/shahram-adim/DigiArz/actions/runs/47778531761).  
**Base audit:** [repeat stability and depth/slippage report](./kifpool-452-repeat-stability-depth-slippage-2026-12-07.md)

## Provisional screening policy (not activation policy)

For a conservative *review queue* only, a venue market is retained when all conditions hold on the round-3 snapshot and the same venue market passed preflight in all three rounds:

1. Exact active USDT market, unambiguous canonical asset mapping, fresh provider timestamp, positive two-sided book, known minimum rules and known quantity/price increments in all three captures.
2. Round-3 quoted spread no greater than **25 bps**.
3. Both buy and sell sides can fill **1,000 USDT** within the captured 20 levels.
4. Both estimated buy and sell VWAP slippage at 1,000 USDT are no greater than **50 bps** relative to the corresponding best quote.

All notional and VWAP calculations use decimal arithmetic over provider-native price/size strings. Slippage excludes fees, latency, market impact beyond the captured 20 levels, and subsequent book changes.

## Result

| Gate | Venue-market rows |
|---|---:|
| Stable across all three preflight rounds | 454 |
| Spread <= 25 bps | 181 |
| Both sides fill 1,000 USDT within captured depth | 349 |
| Both sides fill 1,000 USDT and each side slippage <= 50 bps, plus spread <= 25 bps | **111** |

The 111 rows represent **78 distinct canonical assets**: 60 Gate.io rows and 51 KuCoin rows. This is a review shortlist only; 111 venue markets are not 111 unique assets.

For the 454 stable rows, the captured round-3 rule metadata supports a 1,000-USDT sizing check for 453 markets on each side after flooring the derived base quantity to the venue quantity increment and checking min/max base and quote constraints. One KuCoin market (`SATS-USDT`) exceeds the reported max base amount for a single 1,000-USDT order at the captured ask/bid; it must be excluded from a single-order 1,000-USDT tier or separately assessed for split-order semantics. This rule sizing check is independent of depth availability.

## Decision and limits

- Adopt these numbers only as an initial conservative *screening threshold* for prioritizing further isolated testing. They are not a final production risk policy.
- Do not activate pairs based on this report. Venue execution integration, fee treatment, quote freshness at order acceptance, exact limit/market order semantics, partial fills, reservation accounting, and persisted venue/fill provenance remain unproven.
- The captured book has at most 20 levels and represents a single short-lived observation. It is not a guarantee of executable liquidity.
- Recheck with multiple time windows/days and define per-asset minimum liquidity, max spread, max slippage, minimum notional, and risk limits before any future activation proposal.
- The 78-asset shortlist is not approved for trading; it is a candidate set for the next isolated test stage only.

## Safety

Public market data and offline decimal calculations only. No Supabase access or writes, schema changes, migrations, production changes, Cron changes, order-engine changes, pair activation, merge, or deployment were performed. PR remains Draft and unmerged.
