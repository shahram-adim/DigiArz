# Kifpool candidate identity and execution disposition

Generated: 2026-12-10  
Branch: `feat/kifpool-venue-readonly-preflight-2026-12-06`  
Evidence commit: `c8c4d2163d79371d095711202721ea7657d65ce6`

## Decision

**No candidate is approved for Production activation by this audit.** The execution replay is historical offline evidence, not a current market-data freshness check or a Production execution authorization.

## Candidate identity audit (727 candidates)

- Complete chain + contract/mint identity: **2 / 727**.
- Complete identity with HTTPS source and verification date: **2 / 727**.
- CoinGecko fallback-only identity: **725 / 727**.
- Partial chain/contract pairs: **0**.
- Duplicate or metadata issues detected by this audit: **0**.
- CoinGecko cross-check: 726 candidates had CoinGecko IDs; 725 matched by ID; 15 symbol mismatches were flagged.
- CoinGecko supplied secondary platform contract entries for 650 candidates; 326 candidates had multiple platform deployments.

CoinGecko platform/contract data is secondary evidence only. It does not select the official deployment and does not replace an official project, issuer, foundation, or exchange asset/network source. In particular, multiple deployments must remain distinct until the official deployment is verified.

**Disposition:** 725 candidates remain in the official-source review queue. The 2 complete identities still require the same source-backed review before any activation decision. No chain or contract is inferred from a ticker.

## Historical execution replay (111 venue markets / 78 assets)

The offline replay used a three-round captured public-market fixture. Its summary reports:

- 454 stable market rows; 349 passed the both-sides 1,000-USDT depth screen.
- 111 shortlisted venue markets across Gate.io (60) and KuCoin (51), representing 78 candidate assets.
- 222 simulated side orders and 222 full simulated fills.
- Fee assumption: 0.1%.
- One sizing exception: `KuCoin|SATS-USDT` — `above_max_base_amount`.

**SATS-USDT disposition:** exclude this venue market from the current replay shortlist under the captured maximum-base-amount rule. This does not establish that the SATS asset itself is universally non-tradable on other venues.

### Freshness limitation

The replay's order-book timestamps range from `2026-12-07T08:16:11.356Z` to `2026-12-07T08:16:52.940Z`. They are historical snapshots, not fresh evidence as of 2026-12-10. Therefore the 78-asset / 111-market replay cohort is **not a current tradability list**. A new read-only venue preflight with fresh provider timestamps, current market rules, identity evidence, spread, and requested-size depth is required before reconsideration.

## Safety boundary

- Offline/read-only evidence only; no Supabase writes, RPC execution, market-price updates, pair activation, Cron changes, order submission, deployment, or merge.
- PR #82 must remain Open + Draft + Unmerged.
- This report is an audit disposition, not an approval to activate any asset or venue market.
