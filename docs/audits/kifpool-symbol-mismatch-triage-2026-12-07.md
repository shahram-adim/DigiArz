# Kifpool symbol-mismatch triage — 2026-12-07

Scope: 15 candidate rows whose base_symbol differs from the CoinGecko symbol in the read-only 727-candidate cross-check. This is a review queue, not an identity approval. No ticker-based identity inference, network selection, pair activation, or Production write is permitted.

| Candidate index | Candidate symbol | CoinGecko identity / symbol | Evidence reviewed | Disposition |
|---:|---|---|---|---|
| 41 | ANDYETH | Andy / ANDY | Etherscan identifies an Ethereum token named Andy (ANDY): https://etherscan.io/token/0x9b42e52f70e726f87c43646df8fb1ad251ed9704 | Unresolved: ANDYETH may be a venue quote-suffix convention; do not map to ANDY without Kifpool market metadata and issuer evidence. |
| 77 | BASISCASH | Basis Cash / BAC | CoinGecko page identifies Basis Cash as BAC and displays the Ethereum contract: https://www.coingecko.com/en/coins/basis-cash | Unresolved: candidate ticker is a descriptive alias, not a symbol match. Obtain venue pair mapping and official issuer confirmation. |
| 82 | BELONG | Belong / LONG | CoinGecko identifies Belong as LONG and shows BNB contract: https://www.coingecko.com/en/coins/belong | Unresolved: do not infer BELONG = LONG from name similarity. |
| 122 | CATECOIN | CateCoin / CATE | Candidate already contains BNB contract 0xe4fae3faa8300810c835970b9187c268f55d998f, but its identity_source_url is CoinGecko, not an official issuer source. | Reopen verification: existing metadata does not satisfy official-source policy; preserve contract as unverified until issuer source is attached. |
| 123 | CWIF | CatwifHat / CIF | CoinGecko cross-check returned Solana mint G3vWvAaXPHCnncnyAbq6yBRXqfRtEV3h7vExzasZeT6g. Solscan identifies CWIF at a different mint, 7atgF8KQo4wJrD5ATGX7t1V2zVvykPJbFfNeVf1icFv1: https://solscan.io/token/7atgF8KQo4wJrD5ATGX7t1V2zVvykPJbFfNeVf1icFv1 | High-priority conflict: two different Solana mints surfaced. Block automatic mapping; obtain official project token address and venue instrument identity. |
| 160 | CRWN | Crown by Third Time Games / CROWN | CoinGecko identifies the asset as CROWN on Solana: https://www.coingecko.com/en/coins/crown-by-third-time-games | Unresolved: symbol difference may be venue alias; obtain issuer/venue proof. |
| 169 | CYRUS | CYRUS / CRS | CoinGecko secondary mapping reports CRS, not CYRUS. | Unresolved: no official issuer evidence captured in this review. |
| 210 | EDGEX | edgeX / EDGE | CoinGecko secondary mapping reports EDGE, not EDGEX. | Unresolved: no official issuer evidence captured in this review. |
| 249 | GALFAN | Galatasaray Fan Token / GAL | CoinGecko lists several deployments (Base, Chiliz, Solana) for GAL. | Unresolved: multiple deployments; require Kifpool pair network and official issuer confirmation before choosing any contract. |
| 358 | MAG7SSI | MAG7.ssi / MAG7.SSI | SoSoValue index documentation lists MAG7.ssi on Base at 0x9E6A46f294bB67c20F1D1E7AfB0bBEf614403B55: https://sosovalue.gitbook.io/sosovalue-indices/solution-design/key-addresses-on-base | Strong secondary/issuer-documentation lead; still capture a dated official issuer URL and confirm the venue network before using. |
| 528 | REKTCOIN | $REKT / REKT | Secondary directory reports many distinct REKT tokens across several chains, including multiple Base contracts: https://chaindaddy.io/rekt/all | High-priority ambiguity: ticker is non-unique. Do not select any contract without issuer + venue instrument proof. |
| 543 | RWAINC | RWA Inc. / RWA | CoinGecko lists same contract on Arbitrum, Base and BNB Chain: https://www.coingecko.com/en/coins/rwa-inc | Unresolved: venue network must be proven; retain separate network deployments even where address bytes match. |
| 546 | SAFFRONFI | saffron.finance / SFI | Official Saffron site identifies the native token as SFI: https://saffron.finance/ . A third-party disclosure lists SFI contract 0xb753428af26E81097e7fD17f40c88aaA3E04902c: https://app.blockworks.com/projects/saffron-finance/disclosures | Issuer source supports the token name/ticker, but contract proof remains secondary. Need official contract registry or issuer documentation. |
| 621 | SUPERFORM | Superform / UP | Superform Foundation disclosures list Ethereum 0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33 and Base 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B: https://www.superformfoundation.org/pdfs/up-disclosures.pdf | Issuer-documentation evidence found for UP deployments. Candidate symbol SUPERFORM is not the token ticker; venue market metadata is still required to determine whether this row represents UP. |
| 696 | WELL3 | WELL3 / $WELL | CoinGecko secondary mapping reports $WELL, not WELL3. | Unresolved: no official issuer evidence captured in this review. |

## Outcome

- 15/15 mismatches triaged into explicit review dispositions.
- No mismatch was auto-corrected or promoted to verified identity.
- One material mint conflict flagged for CWIF.
- Multiple-deployment / non-unique ticker risks explicitly flagged for GALFAN, RWAINC and REKTCOIN.
- Superform and MAG7.ssi have useful issuer-documentation leads; Saffron's official site confirms SFI nomenclature, but contract verification remains incomplete.
- Candidate 122 (CATECOIN) must not be treated as officially verified merely because its current source URL points to CoinGecko.
- Remaining candidates require official issuer/token-registry URLs and independent Kifpool market metadata. All rows remain ineligible for pair activation.

Generated from read-only public-source research on 2026-12-07. CoinGecko and explorers are cross-check sources unless explicitly identified as issuer documentation. This document does not establish tradability or liquidity.


## Supplemental public-source verification — 2026-12-07

This addendum records additional public evidence found after the original triage. It does not silently promote any candidate to verified identity or authorize venue matching/pair activation.

### CWIF — stronger evidence for the Solana CWIF mint, conflict remains quarantined
- Catwifhat's community-maintained project site displays the shortened mint `7atg...cFv1` and identifies the asset as Catwifhat $CWIF: https://catwifhatsolana.com/ . The same site explicitly says it is maintained by community members and that there is no formal team; treat it as corroborative, not conclusive issuer proof.
- BitMart's exchange help article independently identifies Catwifhat, ticker CWIF, Solana token type, and links the explorer mint `7atgF8KQo4wJrD5ATGX7t1V2zVvykPJbFfNeVf1icFv1`: https://bitmart.zendesk.com/hc/en-us/articles/23467056312475-Catwifhat-CWIF .
- SolanaTerminal also associates CWIF with that same mint: https://www.solanaterminal.com/solana/token/cwif/7atgF8KQo4wJrD5ATGX7t1V2zVvykPJbFfNeVf1icFv1 .
- The previously observed CoinGecko artifact mint `G3vWvAaXPHCnncnyAbq6yBRXqfRtEV3h7vExzasZeT6g` remains a conflicting identity. Keep the candidate blocked until the Kifpool instrument is matched to the exact mint and the upstream candidate's canonical identity is corrected through its own provenance process. Do not select by ticker alone.

### CATECOIN — official-site corroboration, but full chain/address binding still needs capture
- The CateCoin project website identifies CATE, describes the project as launched in 2021, and displays the shortened contract `0xe4fae3faa8300...9187c268f55d998f`; it also describes multichain availability across BNB, Ethereum, and Base: https://catecoin.com/ .
- This corroborates the existing BNB candidate address prefix/suffix and project naming, but the page rendering available during this review does not expose a complete address-to-network mapping. Keep the candidate queued pending a complete official contract registry or independently captured official chain-specific address. Do not treat the CoinGecko-only provenance as sufficient by itself.

### REKT — exchange network evidence, not unique token identity
- KuCoin's listing announcement identifies its REKT/USDT market as supporting ETH-ERC20: https://www.kucoin.com/announcement/en-rekt-rekt-gets-listed-on-kucoin . This establishes the network for that specific KuCoin market, not a universal mapping for every asset using REKT.
- Multiple unrelated REKT tickers/contracts remain possible. Require the exact Kifpool instrument and a full chain-specific contract before associating any candidate with this KuCoin-listed token.

## Supplemental outcome
- CWIF now has convergent secondary evidence for mint `7atgF8KQo4wJrD5ATGX7t1V2zVvykPJbFfNeVf1icFv1`, but the competing mint remains a hard conflict; no automatic correction.
- CATECOIN has an official-site corroboration lead but incomplete full chain/address capture; remains queued.
- REKT has venue-specific Ethereum network evidence from KuCoin, but remains ambiguous across the wider ticker namespace.
- No candidate was activated, no pair was enabled, and no Production data was changed.
