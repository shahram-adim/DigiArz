# Kifpool venue preflight refresh — 2026-12-07 18:43 UTC

## Scope and safety

Read-only discovery against Gate.io and KuCoin public market/order-book data. A preflight pass is not authorization to enable or activate a DigiArz demo pair. No Production data was changed, no migration or deployment was performed, and no Cron or order-engine setting was touched.

## Run evidence

- GitHub Actions run: https://github.com/shahram-adim/DigiArz/actions/runs/47893555619
- Commit under test: `285df42d5d0ee17e4b3fb22307dfae6159393371`
- Artifact: `kifpool-venue-preflight`, artifact ID `16093242606`
- Generated at: `2026-12-07T18:43:36.318Z`
- Exact-decimal/preflight workflow: success, 31/31 steps.
- All five workflows for this commit completed successfully: identity audit, exact-decimal/preflight, reservation-ledger lifecycle, Kifpool execution audit, and venue execution simulator.

## Results

- Candidate input: 727; unique unambiguous candidates: 727; ambiguous/invalid rejected: 0.
- Exact active USDT markets: 915; two-sided books: 915.
- Timestamp-known books fresh within the unchanged 60-second policy: 770.
- Preflight passes: 770; provider errors: none.
- Gate.io: 645 markets, 499 passes, 146 non-passes.
- KuCoin: 271 markets, 271 passes, 0 non-passes.
- Of the 146 Gate.io non-passes, 145 are active markets with two-sided books that fail the 60-second timestamp freshness check; one ACE market is inactive and lacks a qualifying two-sided book.
- Do not label all 146 as stale: ACE is the inactive/no-book exception. The 60-second freshness threshold was not relaxed.

## SATS-USDT execution note

Both Gate.io `SATS_USDT` and KuCoin `SATS-USDT` pass this venue preflight and expose market-rule metadata. This does not resolve the separately observed offline execution-simulator maximum-order-size exception for `SATS-USDT`; that exception remains open pending a targeted simulator fixture/retest. Do not treat the preflight pass as proof that all order sizes are executable.

## Decision

No candidate was promoted or activated. No pair was enabled. No Production write, migration, deployment, merge, or order-engine/Cron change was performed.
