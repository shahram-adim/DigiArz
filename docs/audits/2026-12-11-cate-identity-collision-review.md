# CATE identity collision and venue-mapping review — 2026-12-11

## Scope and disposition

Read-only review of the two candidate rows that currently contain a chain and contract/mint in `assets/kifpool-candidates-2026-12-06.json`. This is an evidence note only. It does not approve an asset, select a deployment for a venue, or activate a pair.

**Decision: keep both CATE-labelled deployments separate and fail-closed for venue admission.**

## Candidate 1 — Solana CATE

- Candidate symbol: `CATE`
- Chain: `solana`
- Mint: `Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump`
- The candidate's existing source URL is a KuCoin announcement, which is not sufficient to prove the project identity or the exact venue instrument.
- The currently discoverable CATE Army community hub states this Solana mint on its token page and FAQ. However, the page is a community hub; the reviewed material does not independently establish that it is an issuer-controlled official registry. Treat it as a project-associated claim pending provenance verification, not as an accepted official-source classification.
- Solana Explorer independently resolves the address as a Token-2022 mint named Catecoin / CATE. Explorer identity is corroboration, not proof that a centralized venue's CATE market maps to this mint.

## Candidate 2 — BNB-chain CateCoin

- Candidate symbol: `CATECOIN`
- Chain: `bnb`
- Contract: `0xe4fae3faa8300810c835970b9187c268f55d998f`
- The candidate's existing CoinGecko URL is secondary evidence only and cannot satisfy the official-source gate.
- CoinGecko identifies the listed CateCoin deployment as BNB Chain and shows the corresponding contract. This corroborates the candidate metadata but does not establish an issuer-controlled source or venue mapping.

## Collision finding

The two deployments are distinct assets, despite similar names/tickers:
- Solana CATE mint: `Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump`
- BNB-chain CateCoin contract: `0xe4fae3faa8300810c835970b9187c268f55d998f`

Never merge, alias, or resolve them by ticker/name alone.

## Venue mapping and admission

No reviewed source in this bounded audit proves that a specific Kifpool instrument (or a Gate.io / KuCoin CATE market instrument) is explicitly bound to either exact chain+contract identity. A CATE/USDT market symbol is not enough. The public search result for Kifpool did not provide an authoritative instrument-to-contract mapping.

Required before admission:
1. Verify the issuer/project-controlled source and its provenance for each deployment.
2. Obtain an authoritative venue asset/network or instrument registry that binds the exact market/instrument to the exact chain and contract/mint.
3. Separately verify active status, quote asset, increments, min/max order size, fees, fresh two-sided order book, spread, and requested-size depth/slippage.
4. Preserve separate canonical identities for the Solana and BNB-chain deployments.

## Sources reviewed

- CATE Army token/community hub: https://catearmy.com/
- CATE Army FAQ: https://catearmy.com/faq/
- Solana Explorer mint record: https://explorer.solana.com/address/Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump?cluster=mainnet
- CoinGecko CateCoin listing (secondary only): https://www.coingecko.com/en/coins/catecoin
- CATE Army comparison of similarly named deployments: https://catearmy.com/which-catecoin-is-which/

## Safety boundary

Read-only public-source review only. No Supabase or Production writes, pair activation, order submission, Cron/order-engine changes, merge, or deployment.
