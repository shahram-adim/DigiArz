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


## Kifpool ingestion and matching implementation review

Reviewed statically (not executed) the existing migration `supabase/migrations/20261116195749_fix_iran_exchange_sync_gzip_responses.sql` at blob SHA `7f89d113b552896d91101b23e9b4c5b1742428fa`.

- The Kifpool ingestion mapping records the market symbol, IRT quote, display name/title, source URL, and original response payload (including `nameId`). It does not populate canonical chain/network or contract/mint identity fields.
- The matching path uses CoinGecko ID plus symbol/name comparisons and a curated alias table; fallback matching includes normalized-name equality and substring comparisons. These are catalog-linking heuristics, not proof of an official chain deployment.
- Consequently, an imported Kifpool observation or a successful CoinGecko match must not be treated as sufficient evidence that the asset's canonical chain/contract is verified or that a venue pair is eligible for trading.
- This was a static source review only. The migration/function was not run; no database, Cron, market price, pair, or order state was changed.

**Required next gate:** collect an official project/issuer/foundation or exchange source for each candidate's chain and contract/mint (or explicitly document that the asset is native/no-contract where applicable), preserve distinct deployments, then run a fresh read-only venue preflight against current market rules and order books. Keep unresolved candidates fail-closed.


## Fresh read-only venue preflight — 2026-12-10 20:23 UTC

Artifact: `kifpool-venue-preflight` (GitHub Actions artifact ID `16451909249`; SHA-256 `d0ac848df77047fc1eaf92dd1289deb60c00e7634b8e6c729c7d11a0ed906055`). The captured report was generated at `2026-12-10T20:23:44.032Z`.

- Candidate input: 727 unique/unambiguous records; 0 rejected as ambiguous/invalid.
- Exact active USDT venue markets: 904; all 904 returned positive two-sided books and had minimum market rules plus execution increments.
- Fresh provider timestamps (≤60 seconds): 763 rows; 141 Gate.io rows failed only the freshness check.
- By venue: Gate.io 491/632 passed freshness and basic preflight; KuCoin 272/272 passed.
- The 904 rows represented 647 distinct candidate IDs. 527 assets had at least one basic preflight-passing venue row; 120 represented assets had no passing row. 80 of the 727 input candidates had no row in this active USDT market result.
- Of 763 passing rows, only 1 contained both a chain and contract field; that row had no CoinGecko ID and remains unverified. The other 762 passing rows lacked at least one of chain/contract. This does not meet the official-source identity gate.
- Spread distribution among passing rows: median 0.419%, 90th percentile 2.681%, maximum 62.729%. The basic preflight does not impose a spread ceiling or calculate depth for a requested order size; its pass is not an execution/tradability approval.

### Repeated stale Gate.io timestamp diagnostic

- 24 of the 141 stale Gate.io markets were sampled over 3 rounds (72 requests; 0 request errors; no missing or future provider timestamps).
- Only 10/72 observations were within 60 seconds; 62/72 remained stale. The repeated sample confirms that stale provider timestamps are not merely a one-off fetch failure.
- The 141 Gate.io rows that failed freshness remain fail-closed. Do not reuse old order books or infer current tradability from them.

**Disposition:** this is a successful read-only market discovery/freshness preflight, not authorization to activate pairs. Before any candidate can be called tradable, require official chain/contract identity evidence, a configured spread policy, requested-size depth/slippage evaluation, and a fresh size-specific execution gate. No Production state, prices, pairs, orders, or Cron were changed.
