# Kifpool 71 shortlist: three-round stability to Production catalog crosswalk (read-only)

Date: 2026-12-07  
PR: #82  
Branch: `feat/kifpool-venue-readonly-preflight-2026-12-06`  
Evidence head: `5924748adc366e8156059ca4f270b02006b2c31b`

## Evidence

The successful repeat workflow run `47816254167` captured three independent public Gate.io/KuCoin snapshots for 71 canonical CoinGecko IDs.

| Round | Exact active USDT markets | Two-sided books | Fresh timestamp | Preflight pass |
|---|---:|---:|---:|---:|
| 1 | 132 | 132 | 130 | 130 |
| 2 | 132 | 132 | 131 | 131 |
| 3 | 132 | 132 | 131 | 131 |

- 0 rejected candidate IDs and 0 provider errors in all rounds.
- Stable intersection: **130 market rows across 70 canonical assets**.
- 60 assets had stable rows on both venues; 6 were Gate.io-only and 4 KuCoin-only.
- The remaining shortlist asset, `marinade` / `MNDE`, had no qualifying market row in these three captures.

Artifact: `kifpool-71-depth-shortlist-repeat-evidence`, ID `16058241070`, SHA-256 `87e9f187456c355ebb7de9a275fc75d6dacce27981f04c0d82efc7c81435256a`.

## Read-only Production catalog crosswalk

Supabase project `gfoaubfilhttnwjykaox` was verified `ACTIVE_HEALTHY`. Read-only SELECTs against `public.crypto_assets` and `public.demo_trading_pairs` found:

- All **71/71** shortlisted CoinGecko IDs already exist in `crypto_assets` and have `is_active = true`.
- **0/71** have any row in `demo_trading_pairs` (therefore 0 enabled pairs).
- This is not a missing-catalog import problem for this shortlist; it is a separate pair-admission/activation gap. No pair should be enabled solely because venue snapshots pass.
- `marinade` exists in the catalog but did not appear in the repeated venue-market snapshots.

## Identity review flags (do not auto-correct)

Exact CoinGecko ID joins succeeded, but some stored display metadata merits a human/source review before any pair admission:
- `mag7-ssi`: catalog symbol `MAG7.SSI`, venue base symbol `MAG7SSI` (punctuation normalization).
- `chip-2`: catalog display name `USD.AI` while the stored symbol / venue base is `CHIP`; confirm current official ticker/name mapping.
- `centrifuge`: catalog display name is `Centrifuge [OLD]`; verify the current asset identity/contract before any activation.
- `jupiter`: catalog display name is `Jupiter Project`; confirm current preferred Persian/English display name.

The exact-ID mapping is stronger than symbol-only matching, but does not replace contract/network identity checks where relevant. No names, symbols, aliases, or IDs were changed.

## Safety and scope

This report is evidence only. No INSERT/UPDATE/DELETE, migration, pair activation, asset import, Supabase function/cron change, order-engine change, merge, or deploy was performed. The public venue captures are point-in-time evidence, not continuous liquidity guarantees or execution authorization. Fees, account/region restrictions, full order validation, and live engine integration remain unverified.

## Next safe work

1. Resolve the four identity/display review flags using authoritative project/venue references.
2. Run complete per-asset order-rule, fee, depth and slippage qualification for the stable 70, then obtain explicit owner approval before any demo pair activation.
3. Keep the 71-asset list out of the enabled trading-pair set until that review and approval are complete.
