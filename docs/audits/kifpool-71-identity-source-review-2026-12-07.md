# Kifpool shortlist identity review — 2026-12-07

Scope: read-only source review of four display/identity flags from the 71-asset Kifpool shortlist. This report does not change catalog rows, aliases, pair rows, or trading eligibility.

## Findings

| Canonical ID | Current catalog observation | Source-backed identity | Safe disposition |
|---|---|---|---|
| `mag7-ssi` | Catalog symbol `MAG7.SSI`; venue base symbol `MAG7SSI` | SoSoValue identifies the product as `MAG7.ssi`; CoinGecko uses ticker `MAG7.SSI`. The venue symbol is punctuation-normalized. | Preserve canonical display ticker `MAG7.SSI`; treat `MAG7SSI` only as a venue-specific market symbol. Verify contract/chain mapping before any execution admission. |
| `chip-2` | Catalog name `USD.AI`; symbol `CHIP` | USD.AI's own CHIP portal describes CHIP as its utility/governance token; its official token announcement gives ticker `CHIP`. | Name/symbol are consistent: display name may be `CHIP` (project `USD.AI`) rather than treating `USD.AI` as the token name. Contract/chain mapping still must be checked against the exact market instrument. |
| `centrifuge` | Catalog name `Centrifuge [OLD]`; symbol `CFG` | Current Centrifuge documentation calls CFG the native Centrifuge ecosystem token and gives the current Ethereum contract `0xcccCCCcCCC33D538DBC2EE4fEab0a7A1FF4e8A94`. The 2025 migration consolidated legacy CFG and WCFG into the current token. | `[OLD]` is stale as a display label for the current token. Keep identity/contract verification as a gate; do not alias legacy contracts to current CFG. |
| `jupiter` | Catalog display name `Jupiter Project`; symbol `JUP` | Jupiter's token API example identifies the canonical Solana mint as `JUPyiwrYJFskUPiHa7hkeR8VUtAeFoSYbKedZNsDvCN`, name `Jupiter`, symbol `JUP`. | Prefer display name `Jupiter`; `Jupiter Project` is a descriptive variant, not the token name. |

## Sources

- SoSoValue MAG7.ssi product page: https://ssi.sosovalue.com/buy/MAG7.ssi
- CoinGecko MAG7.SSI listing: https://www.coingecko.com/en/coins/mag7-ssi
- USD.AI CHIP portal: https://app.usd.ai/chip
- USD.AI official CHIP launch details: https://usd.ai/blog/chip-is-live
- Centrifuge current token documentation: https://docs.centrifuge.io/getting-started/token-summary/
- Centrifuge migration announcement: https://centrifuge.io/blog/cfg-token-migration-2025
- Jupiter Token API documentation/source example: https://github.com/jup-ag/docs/blob/main/tokens/index.mdx

## Safety and remaining checks

- This is metadata/display guidance only, not approval to add or enable any `demo_trading_pairs`.
- Before pair admission, verify each candidate's exact chain/contract or native mint against the exchange instrument and the canonical CoinGecko ID.
- The 71-asset Production catalog crosswalk previously showed 71/71 active catalog entries but 0/71 pair rows. No pair activation is performed here.
- No Supabase writes, migrations, order-engine/Cron changes, merge, or deployment were performed.
