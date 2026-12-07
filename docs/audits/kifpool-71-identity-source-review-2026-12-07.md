# Kifpool shortlist identity review — 2026-12-07

Scope: read-only source review of four display/identity flags from the 71-asset Kifpool shortlist. This report does not change catalog rows, aliases, pair rows, or trading eligibility.

## Findings

| Canonical ID | Current catalog observation | Source-backed identity / network | Safe disposition |
|---|---|---|---|
| `mag7-ssi` | Catalog symbol `MAG7.SSI`; venue base symbol `MAG7SSI` | SoSoValue product is `MAG7.ssi`; CoinGecko identifies the Base-network token and contract `0x9E6A46f294bB67c20F1D1E7AfB0bBEf614403B55`. | Preserve display ticker `MAG7.SSI`; treat `MAG7SSI` only as a venue-specific market symbol. The verified token contract is on Base. CEX market symbol does not prove that the exchange's deposit/withdrawal network uses this contract. |
| `chip-2` | Catalog name `USD.AI`; symbol `CHIP` | The CHIP Foundation's current official token page lists CHIP on Arbitrum, Ethereum and Base at `0x0C1c1C109FE34733fca54b82d7B46B75CFb71F6e`, and a separate Solana mint `chipCAT7vi5CZtbZsn9z7iMPXvFwyAnKz3QFu8XVuHm`. USD.AI's launch post also documents the EVM OFT token and deployments. | Display token as `CHIP` and project as `USD.AI`. Do not treat the EVM address as a Solana mint; preserve chain-specific identities. Confirm which chain/instrument each venue's CHIP-USDT market actually references before admission. |
| `centrifuge` | Catalog name `Centrifuge [OLD]`; symbol `CFG` | Current Centrifuge docs identify CFG as the Ethereum ERC-20 token at `0xcccCCCcCCC33D538DBC2EE4fEab0a7A1FF4e8A94`. The 2025 migration consolidated legacy Centrifuge Chain CFG and WCFG into this Ethereum token; migration is closed. | `[OLD]` is stale for the current token. Do not map legacy CFG/WCFG contracts to current CFG. Confirm venue market instrument corresponds to the new Ethereum-native CFG. |
| `jupiter` | Catalog display name `Jupiter Project`; symbol `JUP` | Jupiter's official Token API documentation returns name `Jupiter`, symbol `JUP`, mint `JUPyiwrYJFskUPiHa7hkeR8VUtAeFoSYbKedZNsDvCN`, 6 decimals, and verified status on Solana. | Prefer display name `Jupiter`; `Jupiter Project` is a descriptive variant. Canonical token identity is the Solana mint above. |

## Sources

- SoSoValue MAG7.ssi product page: https://ssi.sosovalue.com/buy/MAG7.ssi
- SoSoValue Base token address reference: https://sosovalue.gitbook.io/sosovalue-indices/solution-design/key-addresses-on-base
- CoinGecko MAG7.SSI listing: https://www.coingecko.com/en/coins/mag7-ssi
- CHIP Foundation official token registry (EVM and Solana addresses): https://chipfoundation.ai/
- USD.AI official CHIP launch details and EVM OFT networks: https://usd.ai/blog/chip-is-live
- USD.AI CHIP portal: https://app.usd.ai/chip
- Centrifuge current token documentation: https://docs.centrifuge.io/getting-started/token-summary/
- Centrifuge migration announcement: https://centrifuge.io/blog/cfg-token-migration-2025
- Jupiter Token API documentation/source example: https://github.com/jup-ag/docs/blob/main/tokens/index.mdx
- Solscan JUP token record: https://solscan.io/token/JUPyiwrYJFskUPiHa7hkeR8VUtAeFoSYbKedZNsDvCN

## Safety and remaining checks

- This is metadata/display guidance only, not approval to add or enable any `demo_trading_pairs`.
- For CEX execution, verify exact venue instrument identity, active status, quote asset, min/max size, amount/price increments, fee schedule, and order-book depth. A token contract is not a substitute for matching the exchange's own market instrument.
- For deposits/withdrawals, separately verify the exchange's supported network and contract; do not infer them from a CEX ticker.
- The 71-asset Production catalog crosswalk previously showed 71/71 active catalog entries but 0/71 pair rows. No pair activation is performed here.
- No Supabase writes, migrations, order-engine/Cron changes, merge, or deployment were performed.
