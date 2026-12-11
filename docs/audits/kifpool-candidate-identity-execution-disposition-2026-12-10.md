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


## Historical visible-depth screening of the captured preflight books

Using only the 763 rows that passed the timestamp/basic preflight in the artifact above, I summed the captured bid-side and ask-side quote notionals (USDT) across the available order-book levels. This is a bounded historical screen, not a current quote or a size-specific execution simulation.

| Minimum visible quote depth on **both** sides | Market rows | Distinct candidate IDs* |
|---:|---:|---:|
| 1,000 USDT | 462 | 316 |
| 5,000 USDT | 153 | 111 |
| 10,000 USDT | 89 | 65 |

At the 1,000-USDT threshold, Gate.io contributed 265 rows and KuCoin 197. Only one of the 763 basic-pass rows carried both chain and contract fields; that identity remains unverified against an official source. The spread distribution across the 763 rows had a median of approximately 0.419%, a 90th percentile of approximately 2.678%, and a maximum of approximately 62.729%.

*Distinct candidate IDs count CoinGecko IDs where present, otherwise base symbols; this is not a count of verified unique on-chain assets.

**Limitations:** this calculation sums only the levels captured in the historical artifact. It does not apply an approved spread ceiling, prove complete book depth, round requested base quantity to venue increments, compute fee-inclusive VWAP/slippage for a specific order, or establish official chain/contract identity. It must not be used as a tradability list or activation approval. A fresh, size-specific execution gate remains mandatory at decision time.


## Fresh read-only venue preflight — 2026-12-11 05:49 UTC

Artifact: `kifpool-venue-preflight` (GitHub Actions artifact ID `16491301524`; SHA-256 `8c7fab575ce25e35e03fe2247e1834860a7b5cd356f2efa056b96307dcbc7cbf`). The captured report was generated at `2026-12-11T05:49:32.870Z`.

- Candidate input: 727 unique/unambiguous records; 0 rejected as ambiguous/invalid.
- Exact active USDT venue markets: 904; all 904 returned positive two-sided books and had minimum market rules plus execution increments.
- Fresh provider timestamps (≤60 seconds): 775 rows; 129 Gate.io rows failed freshness.
- By venue: Gate.io 503/632 passed freshness and basic preflight; KuCoin 272/272 passed.
- The 904 rows represented 647 distinct candidate IDs. 533 assets had at least one basic preflight-passing venue row; 114 represented assets had no passing row. 80 of the 727 input candidates had no row in this active USDT market result.
- Of 775 passing rows, only 1 contained both a chain and contract field; that identity remains unverified. The other 774 passing rows lacked at least one of chain/contract. This does not meet the official-source identity gate.
- Spread distribution among passing rows: median 0.436%, 90th percentile 2.903%, maximum 96.852%. The basic preflight does not impose a spread ceiling or calculate depth for a requested order size; its pass is not an execution/tradability approval.

### Repeated stale Gate.io timestamp diagnostic

- 24 of the 129 stale Gate.io markets were sampled over 3 rounds (72 requests; 0 request errors; no missing or future provider timestamps).
- 15/72 observations were within 60 seconds; 57/72 remained stale. The repeated sample confirms that stale provider timestamps remain a material issue.
- The 129 Gate.io rows that failed freshness remain fail-closed. Do not reuse old order books or infer current tradability from them.

### Historical visible-depth screening of the 2026-12-11 captured books

Using only the 775 rows that passed the timestamp/basic preflight, quote notionals (USDT) were summed across captured bid-side and ask-side levels:

| Minimum visible quote depth on both sides | Market rows | Distinct candidate IDs* |
|---:|---:|---:|
| 1,000 USDT | 448 | 310 |
| 5,000 USDT | 144 | 101 |
| 10,000 USDT | 86 | 59 |

At the 1,000-USDT threshold, Gate.io contributed 262 rows and KuCoin 186. Spread median was approximately 0.436%, 90th percentile 2.903%, and maximum 96.852%.

*Distinct candidate IDs count CoinGecko IDs where present, otherwise base symbols; this is not a count of verified unique on-chain assets.

**Limitations:** this is a captured, time-bounded screening calculation, not a standing tradability list. It does not apply an approved spread ceiling, establish official chain/contract identity, or replace size-specific fee-inclusive VWAP/slippage checks. No candidate is approved for activation. This run was read-only and did not alter Supabase, market prices, pairs, orders, Cron, deployment, or merge.


## Fresh read-only venue preflight — 2026-12-11 05:57 UTC (post-CI artifact)

Artifact: `kifpool-venue-preflight` (GitHub Actions artifact ID `16491866488`; SHA-256 `64e8224ea0b350d1d5733bcd9521a08b771068bc68049b7716a025fdc2a88a96`). The captured report was generated at `2026-12-11T05:57:29.263Z`; repeated Gate.io timestamp diagnostic at `2026-12-11T05:57:46.449Z`.

- Candidate input: 727 unique/unambiguous records; 0 rejected as ambiguous/invalid.
- Exact active USDT venue markets: 904; all 904 returned positive two-sided books and had minimum market rules plus execution increments.
- Fresh provider timestamps (≤60 seconds): 776 rows; 128 Gate.io rows failed freshness.
- By venue: Gate.io 504/632 passed freshness and basic preflight; KuCoin 272/272 passed.
- The 904 rows represented 647 distinct candidate IDs. 537 IDs had at least one basic preflight-passing venue row; 110 represented IDs had no passing row. 80 of the 727 input candidates had no row in this active USDT market result.
- Of 776 passing rows, 2 contained both chain and contract fields; neither is approved by this report as official-source-verified. The other 774 rows lacked at least one of chain/contract.
- Spread distribution among passing rows: median 0.429%, 90th percentile approximately 2.793%, maximum 96.138%. The basic preflight does not impose a spread ceiling or calculate depth for a requested order size; its pass is not an execution/tradability approval.

### Repeated stale Gate.io timestamp diagnostic

- 24 of the 128 stale Gate.io markets were sampled over 3 rounds (72 requests; 0 request errors; no missing or future provider timestamps).
- 17/72 observations were within 60 seconds; 55/72 remained stale. Stale Gate.io rows remain fail-closed; do not reuse old books or infer current tradability.

### Historical visible-depth screening of the 2026-12-11 05:57 UTC captured books

Using only the 776 rows that passed the timestamp/basic preflight, quote notionals (USDT) were summed across captured bid-side and ask-side levels:

| Minimum visible quote depth on both sides | Market rows | Gate.io rows | KuCoin rows |
|---:|---:|---:|---:|
| 1,000 USDT | 457 | 266 | 191 |
| 5,000 USDT | 140 | 83 | 57 |
| 10,000 USDT | 84 | 48 | 36 |

These are captured-book screens, not size-specific VWAP/slippage approvals. Distinct candidate IDs are CoinGecko IDs where present, otherwise base symbols; they are not verified unique on-chain assets. No candidate is approved for activation. This run was read-only and did not alter Supabase, market prices, pairs, orders, Cron, deployment, or merge.


## CI completion — 2026-12-11 06:04 UTC

- Workflow run: [exact-decimal](https://github.com/shahram-adim/DigiArz/actions/runs/48725084557), head commit `4ac669626e89f939c25bdef1bc249ea2041b668d`.
- Final result: **success**. All 6 check-runs completed successfully: `exact-decimal`, `offline-tests`, `lifecycle-tests`, `identity-audit`, `venue-ledger-stage-c`, and `offline-audit-tests`.
- The exact-decimal workflow completed its 28-step sequence, including the read-only Kifpool venue/order-book preflight, bounded repeated stale Gate.io timestamp sample, and report upload.
- This CI success validates the tested code and captured read-only audit workflow only. It does not establish official chain/contract identity, approve any asset for activation, or authorize Production order execution.
- PR #82 remains Open + Draft + Unmerged. No merge, deployment, Supabase write, market-price/pair/order change, Cron change, or live order submission was performed.


## Focused source cross-check — CATE / CATECOIN (2026-12-11)

A read-only public-source cross-check was performed for the only two candidate rows that currently contain both a chain and contract field.

| Candidate row | Cross-check | Disposition |
|---|---|---|
| `CATE` / Solana / `Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump` | KuCoin's own Alpha announcement independently states the Solana chain, CATE/USDT instrument, and exact address. Solana Explorer resolves that address as a Catecoin Token-2022 mint but labels it **Not verified**. Search also surfaces other unrelated Solana assets named CATE/Catecoin with different mints; name/ticker collisions are material. | Treat the KuCoin announcement as venue-instrument evidence only. Keep project/issuer identity unverified and require a second issuer-controlled source plus exact market-to-mint mapping before any admission. Do not merge other CATE mints. |
| `CATECOIN` / BNB / `0xe4fae3faa8300810c835970b9187c268f55d998f` | CoinDesk's CateCoin page independently reports the same BNB BEP-20 address and separately lists other chain deployments. CoinGecko also resolves the BNB ecosystem token, but both are secondary aggregators rather than issuer-controlled proof. | Address/chain cross-check is consistent, but issuer-controlled source and exact venue instrument mapping remain outstanding. Keep unapproved. |

Sources reviewed:
- KuCoin venue announcement: https://www.kucoin.com/announcement/in-kucoin-alpha-new-listed-token-catecoin-cate
- Solana Explorer record (shows mint and unverified status): https://explorer.solana.com/address/Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump?cluster=mainnet
- CoinDesk CateCoin reference (BNB contract and separate deployments): https://www.coindesk.com/price/catecoin
- CoinGecko CateCoin reference (secondary cross-check): https://www.coingecko.com/en/coins/catecoin

**Outcome:** 2/2 rows have a corroborating external cross-check, but 0/2 meet the issuer-controlled official-source gate on the evidence reviewed here. The remaining 725/727 candidate rows still lack a complete chain + contract/mint pair. This review changes documentation only; no candidate data, Supabase rows, pairs, market prices, orders, Cron, deployment, or activation was changed.


## Candidate universe classification screen — 2026-12-11

A deterministic, offline scan of the exact 727-row candidate JSON (assets/kifpool-candidates-2026-12-06.json, blob SHA 9ba4751894b6a9f6d1c0ed2b0623f33e1160cf6d) was run using only the existing coingecko_id and base_symbol strings. No external identity was inferred.

- Total candidate rows: **727**.
- Rows whose ID/symbol explicitly contains ondo, tokenized-stock, or tokenized-stocks: **58**.
- Duplicate base symbols in this snapshot: **0**.
- Rows without a CoinGecko ID: **1** (the previously reviewed CATE Solana row).

The 58 flagged rows are named as tokenized equities/ETFs (for example ABTON, BABAON, JPMON, URAON, and SHOPON). They should be routed to a separate **tokenized-security / legal-and-product-eligibility review**, not silently treated as ordinary crypto-asset candidates. This string-based screen is a triage flag only: it does not establish issuer, backing, legal status, redemption rights, chain, contract, or permission to list/trade. No rows were removed or rewritten.

**Disposition:** keep all 58 flagged rows fail-closed for DigiArz crypto-spot admission until their product type, official issuer documentation, jurisdictional eligibility, and exact on-chain representation are independently established. Do not activate them as ordinary crypto pairs based solely on CoinGecko IDs or venue symbols.

This was an offline/read-only catalog review. No candidate data, Supabase rows, prices, pairs, orders, Cron, deployment, merge, or activation changed.


## Fresh read-only venue preflight — 2026-12-11 06:25 UTC (latest completed CI artifact)

Artifact: `kifpool-venue-preflight` (GitHub Actions artifact ID `16493361195`; SHA-256 `c1ae159aef5d94a312a2809d7d4f1685f0d4a5e63bb5c8b5c58f32786247ea74`). The venue report was generated at `2026-12-11T06:25:34.414Z`; repeated Gate.io timestamp diagnostic at `2026-12-11T06:25:50.984Z`.

- Candidate input: 727 unique/unambiguous records; 0 rejected as ambiguous/invalid.
- Exact active USDT venue markets: 904. All 904 returned positive two-sided books and had known minimum market rules and execution increments.
- Fresh provider timestamps (≤60 seconds): 772 rows; 132 Gate.io rows failed freshness.
- By venue: Gate.io 500/632 passed freshness/basic preflight; KuCoin 272/272 passed.
- The 904 rows represented 647 distinct candidate IDs (CoinGecko ID, falling back to base symbol). 534 IDs had at least one basic preflight-passing venue row; 113 represented IDs had no passing row. 80 of the 727 input candidates had no row in this active USDT market result.
- Of 772 passing rows, 2 contained both a chain and contract field; neither meets the issuer-controlled official-source identity gate. The other 770 rows lacked at least one of chain/contract.
- Spread distribution among passing rows: median 0.416%, 90th percentile approximately 2.604%, maximum 51.687%. The basic preflight has no approved spread ceiling and does not calculate fee-inclusive execution for a requested order size.
 
### Repeated stale Gate.io timestamp diagnostic

- 24 of the 132 stale Gate.io markets were sampled over 3 rounds (72 requests; 0 request errors; no missing or future provider timestamps).
- Only 7/72 observations were within 60 seconds; 65/72 remained stale. This repeated sample supports keeping stale Gate.io observations fail-closed.
- Do not reuse stale books or infer current tradability from them.

### Historical visible-depth screening of the 2026-12-11 06:25 UTC captured books

Using only the 772 rows that passed the timestamp/basic preflight, quote notionals (USDT) were summed across the captured bid and ask levels:

| Minimum visible quote depth on both sides | Market rows | Gate.io rows | KuCoin rows |
|---:|---:|---:|---:|
| 1,000 USDT | 457 | 267 | 190 |
| 5,000 USDT | 141 | 82 | 59 |
| 10,000 USDT | 83 | 49 | 34 |

These are captured-book screens, not size-specific VWAP/slippage approvals. They do not apply a spread ceiling, round a requested base quantity to venue increments, establish official chain/contract identity, or prove that a particular order size can execute safely.

**Disposition:** this is a successful read-only discovery/freshness preflight only. No candidate is approved for activation. Require official identity evidence, an approved spread policy, and a fresh requested-size fee-inclusive execution gate before any tradability decision. No Supabase writes, market-price/pair/order changes, Cron changes, deployment, merge, or live order submission occurred.


## Official issuer product-type cross-check — Ondo tokenized securities (2026-12-11)

A read-only review of Ondo Finance's official product and legal disclosures was performed after the 58-row string-based tokenized-stock triage.

- Ondo describes Ondo Stocks as on-chain tokens providing **economic exposure** to publicly traded stocks and ETFs; its FAQ explicitly distinguishes these tokens from the underlying stocks, ETFs, or ADRs and says holders do not thereby hold or receive the underlying securities.
- The issuer identifies the token issuer as Ondo Global Markets (BVI) Limited. Its disclosures describe jurisdictional restrictions and eligibility controls; direct mint/redemption requires onboarding and KYC/AML, and is not universally available.
- Ondo's official product page describes backing arrangements and security-agent / verification-agent protections. Those statements are issuer-level product information, not proof that each of the 58 candidate rows is a genuine Ondo-issued token or that a specific candidate's chain and contract are correct.
- The 58-row candidate filter was based on CoinGecko ID/base-symbol strings only. It may include tokenized stocks and ETFs, and the filter does not independently prove that all 58 are issued by Ondo or that each is currently supported.

**Disposition:** classify these flagged records as a separate tokenized-security / RWA review cohort, not ordinary crypto-spot assets. Before any DigiArz product decision, require per-asset official issuer listing, exact chain and contract/mint from issuer-controlled documentation, applicable jurisdiction and product eligibility review, and a separate approved product scope. Do not infer ownership of underlying shares or universal redemption rights from a token ticker. All 58 remain fail-closed; no activation.

Official issuer sources reviewed:
- https://ondo.finance/ondo-stocks
- https://ondi.finance/
- https://app.ondo.finance/

This source cross-check updates documentation only. No candidate JSON, Supabase, prices, pairs, orders, Cron, deployment, merge, or activation was changed.


## Independent issuer-register cross-check — Ondo Global Markets (2026-12-11)

A further read-only check against public financial-authority records corroborates the issuer identity stated in Ondo's disclosures:

- The Estonian Financial Supervision and Resolution Authority register lists **Ondo Global Markets (BVI) Limited**, issuer LEI **984500Z0Q6A5E8BE2B61**, issuer website `https://ondo.finance/`, and prospectus registration identifier **BPWO-68** (registered 2025-11-11; the register also lists supplements dated 2026-05-05 and 2026-08-28).
- The Malta Financial Services Authority hosts the issuer's base prospectus dated 2026-11-11; its issuer section identifies Ondo Global Markets (BVI) Limited and distinguishes it from Ondo Finance Inc., the tokenizer.
- Ondo's published disclosure site at `https://ondi.finance/` states that Ondo Stocks provide economic exposure and do not confer ownership of or rights to receive the underlying stocks/ETFs/ADRs; it also describes jurisdictional eligibility restrictions. The product page at `https://ondo.finance/ondo-stocks` describes the product and onboarding requirements.

**Scope limitation:** these regulator/issuer records corroborate the issuer and product-level disclosures only. They do not map any of the 58 string-flagged candidate rows to an issuer-issued token, prove an individual chain/contract/mint, establish DigiArz's jurisdictional eligibility, or authorize listing. Keep all 58 fail-closed and outside ordinary crypto-spot admission pending per-asset official documentation and separate legal/product approval.

Sources:
- Estonia Financial Supervision and Resolution Authority issuer register: https://www.fi.ee/en/investment/registers/registered-public-offerings/ondo-global-markets-bvi-limited
- Malta Financial Services Authority, Ondo Global Markets (BVI) Limited Base Prospectus dated 11 November 2026: https://www.mfsa.mt/wp-content/uploads/2026/11/Ondo-Global-Markets-BVI-Limited-Base-Prospectus-Document-dated-11-November-2026.pdf
- Ondo disclosure site: https://ondi.finance/
- Ondo Stocks product page: https://ondo.finance/ondo-stocks

This is documentation-only research. No candidate JSON, Supabase, prices, pairs, orders, Cron, deployment, merge, or activation was changed.


## Targeted official-site review of the two records with chain/contract fields — 2026-12-11

A read-only web review was performed for the two candidate rows previously found to contain chain and contract/mint values. This is an evidence classification update, not activation approval.

### CATE — Solana mint

- Candidate mint: `Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump`.
- The site `https://catearmy.com/` calls itself a community hub and publishes this mint as the Solana CATE contract. Its FAQ repeats the same mint and warns that other CATE-named tokens are distinct.
- The source is useful for disambiguation, but the reviewed page identifies itself as a community hub; it does not establish that it is an issuer-controlled project/foundation registry. Therefore this remains **community-source corroboration, not issuer-grade identity proof**.
- A separate official site for the 2021 CateCoin project, `https://catecoin.com/`, describes a multichain token and displays a shortened contract matching the BNB candidate, not the Solana mint. This independently reinforces that the two CATE records must not be collapsed by ticker.

### CATECOIN — BNB Smart Chain

- Candidate contract: `0xe4fae3faa8300810c835970b9187c268f55d998f`.
- The project site `https://catecoin.com/` describes CateCoin as released in 2021, identifies it as multichain (BNB, Ethereum and Base), and displays a shortened BNB contract whose visible prefix/suffix match the candidate address.
- This is **official-site corroboration of project/network and partial contract string**, but the page extraction did not expose the full address. Exact full-address confirmation against the project's linked explorer/audit document is still required before marking the identity verified.

### Disposition

- Do not merge the Solana CATE and 2021 BNB CateCoin identities; ticker/name collision is confirmed by the project's own multichain site and the separate Solana community hub.
- Keep the Solana CATE row awaiting issuer-grade evidence.
- Keep the BNB CATECOIN row pending exact full-address confirmation from the official site's linked explorer/audit source.
- Neither row is approved for pair activation or trading. Fresh market rules, requested-size fee-inclusive execution, and policy gates remain separate requirements.

Sources reviewed:
- https://catearmy.com/ (community hub; publishes Solana mint)
- https://catearmy.com/faq/ (community FAQ; same mint and disambiguation)
- https://catecoin.com/ (project site; 2021 multichain CateCoin and shortened contract)
- https://www.coinbase.com/price/catecoin (secondary cross-check of BNB/Ethereum/Base address listings; not used as issuer proof)

Documentation-only change. No candidate JSON, Supabase, market prices, pairs, orders, Cron, deployment, merge, or activation was changed.


## Machine-queue policy re-evaluation — 2026-12-11

The repository's strict `build-kifpool-identity-enrichment-queue.mjs` policy was applied directly to the current 727-row candidate JSON at this commit. Exact result: **727 total; 2 rows have chain + contract/mint fields; 725 have neither; 0 meet the queue's complete official-source criteria**. There are no partial chain/contract pairs in this snapshot. This is a deterministic re-evaluation of the checked-in candidate file, not a live venue or Production query.

The two rows are:

- **CATE / Solana:** the candidate file currently cites a KuCoin Alpha announcement and a verification date, but has no explicit `identity_source_type`. The strict queue therefore leaves it awaiting official-source review. The separate CateArmy page is a community hub and does not upgrade the row to issuer-grade evidence.
- **CATECOIN / BNB:** the candidate file cites CoinGecko, which the strict queue explicitly treats as secondary-only evidence. The project site corroborates the BNB network and only a shortened contract string; the full candidate address is not completely exposed in the reviewed page text. Keep the row pending exact full-address confirmation from an issuer-linked explorer/audit record.

**No admission decision changes:** both rows remain `awaiting_official_source_review`; 725 other rows remain without chain/contract identity. No ticker-based inference, pair activation, trading enablement, Production mutation, or order-engine/Cron change is permitted by this report.

Reproduction command from repository root:

```sh
node scripts/build-kifpool-identity-enrichment-queue.mjs assets/kifpool-candidates-2026-12-06.json /tmp/kifpool-identity-enrichment-queue.json
```

This is documentation-only. Candidate data and all runtime/Production state remain unchanged.
