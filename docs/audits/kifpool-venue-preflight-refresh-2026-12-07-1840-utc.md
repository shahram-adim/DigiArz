# Kifpool venue preflight refresh — 2026-12-07 18:40 UTC

## Scope and safety

Read-only discovery against Gate.io and KuCoin public market/order-book data. This report is a preflight signal only; it does not authorize enabling or activating any DigiArz demo pair. No Production data was changed, no migration was run, and no Cron or order-engine setting was touched.

## Run evidence

- GitHub Actions run: https://github.com/shahram-adim/DigiArz/actions/runs/47892940981
- Commit under test: `dbf8ab547ea26cb6367d3539e5217324bbba9444`
- Artifact: `kifpool-venue-preflight` (artifact ID `16091708377`)
- Generated at: `2026-12-07T18:40:23.056Z`
- Exact-decimal workflow conclusion: success (31/31 steps).

## Results

- Candidate input: 727; unique unambiguous candidates: 727; ambiguous/invalid rejected: 0.
- Exact active USDT markets: 915.
- Two-sided order books: 915.
- Timestamp-known books fresh within the unchanged 60-second policy: 770.
- Preflight passes: 770.
- Provider errors: none.
- Gate.io: 645 markets, 499 passes, 146 non-passes.
- KuCoin: 271 markets, 271 passes, 0 non-passes.

The 146 Gate.io non-passes comprise 145 markets failing the timestamp-freshness check and one ACE market failing active-market, positive-two-sided-book, and freshness checks. Do not describe all 146 as merely stale: ACE is inactive and has no qualifying two-sided book. The freshness threshold remains 60 seconds.

## Interpretation

The 770 passes are not enabled pairs, not a guarantee of executable fills, and not authorization to activate assets. Venue minimums, increments, liquidity, identity provenance, and demo execution policy still require their separate gates. The previously observed SATS-USDT maximum-order-size issue remains a separate execution-simulator exception and is not cleared by this preflight.

## Decision

No candidate was promoted or activated. No pair was enabled. No Production write, migration, deployment, merge, or order-engine/Cron change was performed.
