# Kifpool repeat-snapshot candidate depth review — 2026-12-07

## Scope and safety
Read-only analysis of the three candidates that passed provider-timestamp freshness in all three repeat rounds: GALFAN, IQ, and KEKIUS. Source artifact: workflow run 47769983847, artifact `kifpool-10-repeat-snapshots` (the actual candidate set contains 8 assets). Snapshots were captured approximately 35 seconds apart. No activation authorization; no Production changes.

## Corrected repeat-snapshot counts
Across 8 candidates, active exact USDT markets and positive two-sided books were present in all 3 rounds. Known fresh provider timestamps / preflight passes were:
- Round 1: 7/8
- Round 2: 5/8
- Round 3: 3/8

The three candidates fresh in every round are GALFAN, IQ, and KEKIUS. Their quote ages (ms) were:
- GALFAN: 7,957; 221; 10,679
- IQ: 13,352; 49,906; 21,663
- KEKIUS: 3,165; 39,727; 28,701

## Book-change check
SHA-256 fingerprints of the captured bid/ask arrays:
- GALFAN: distinct in all three rounds
- IQ: identical in all three rounds
- KEKIUS: rounds 1 and 2 identical; round 3 changed

A fresh provider timestamp does not prove that the underlying order book changed. IQ therefore requires an independent cache/sequence/update check before it can be treated as repeat-market evidence; KEKIUS also needs this check for its first two rounds.

## Modeled order-book sweeps
For each round, exact decimal arithmetic consumed captured asks for buys and bids for sells. Slippage is VWAP deviation from the captured mid-price (buy above mid; sell below mid). This is a hypothetical book sweep, not an execution simulation with queue position, fees, latency, or adverse selection.

### GALFAN
- Spread: approximately 0.6914% in all rounds.
- $10: buy/sell impact 0.3457% in all rounds.
- $100: buy impact 0.5486%, 0.5486%, 0.6227%; sell impact 0.4022%, 0.3998%, 0.3998%.
- $1,000: insufficient captured depth on both sides in every round.

### IQ
- Spread: approximately 0.5347% in all rounds.
- $10: buy/sell impact 0.2673% in all rounds.
- $100: buy impact 0.7602%; sell impact 0.2838% in all rounds.
- $1,000: buy impact 1.1069%; sell impact 0.8156% in all rounds.
- Important caveat: bid/ask arrays were byte-for-byte identical in all three captures despite fresh provider timestamps.

### KEKIUS
- Spread: 4.9762%, 4.9762%, and 4.9245%.
- $10: buy impact 2.4881%, 2.4881%, 2.4723%; sell impact 2.4881%, 2.4881%, 2.4623%.
- $100: buy impact 2.7558%, 2.7558%, 2.7714%; sell impact 2.5096%, 2.5096%, 2.4837%.
- $1,000: buy impact 10.0908%, 10.0908%, 10.1188%; sell impact 5.3115%, 5.3115%, 5.2865%.
- Important caveat: rounds 1 and 2 had identical bid/ask arrays.

## Assessment
- GALFAN: $1,000 depth fails; $100 modeled buy impact exceeds 0.5%; not eligible for activation.
- IQ: best modeled liquidity of these three at $1,000, but identical books across all three captures make freshness/repeatability evidence inconclusive. Require independent book sequence/cache validation and more captures.
- KEKIUS: wide spread and high modeled impact even at $10; reject as a practical candidate under ordinary slippage limits.

No candidate is approved for activation. Next gate: independently verify provider update/sequence semantics, collect additional non-identical snapshots, model actual venue fees and min-notional/precision for each order size, and test the venue-bound execution path in disposable fixtures only.
