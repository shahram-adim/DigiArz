# Future automatic asset admission — Kifpool, Bit24 and Tabdeal

Date: 2026-11-30  
Scope: DigiArz PR #70, Draft only.

## Owner requirement

Any new asset subsequently published by Kifpool (کیف‌پول من), Bit24 (بیت۲۴), or Tabdeal (تبدیل) must be discovered automatically by the existing scheduled exchange-discovery pipeline and admitted to the DigiArz asset catalogue/listing without a manual per-asset request.

This is a continuing requirement, not a one-time import of the current snapshots.

## Required lifecycle

1. **Recurring discovery:** every scheduled run must fetch the current complete provider catalogue/market set using the verified provider contract and pagination. Compare it with prior observations so newly added assets are detected; unchanged rows must be idempotent and must not create duplicate observations/listings.
2. **Canonical identity:** resolve each new asset to exactly one canonical `crypto_assets.coingecko_id` using provider identity fields and reviewed exact aliases. Do not use ticker-only matching where symbols collide. Preserve provider symbol, English name, Persian name, provider ID/slug and raw source payload.
3. **Automatic catalogue admission:** when identity is unique and canonical metadata is valid, make the asset visible in DigiArz's curated asset catalogue/listing on the next processing cycle. Reuse an existing canonical asset; never create a second canonical row for the same asset.
4. **Safe unresolved handling:** unmatched or ambiguous assets must be retained as observations and surfaced as pending/review-needed rather than silently discarded or incorrectly attached to another asset. They must not be presented as verified canonical listings until identity is resolved.
5. **Trading evidence remains separate:** catalogue admission must never itself activate a demo pair or imply that a real provider market is Spot/tradable.

## Provider-specific evidence rules

- **Kifpool:** `headerCoins` is a coin catalogue only. New coins can be admitted for display from exact `nameId` / canonical-ID evidence, but keep `quote_symbol = null` and `is_active = false` unless a separate verified market feed proves a market. Never synthesize IRT pairs.
- **Bit24:** exact nested `base_coin` identity may support display/catalogue admission. Keep the observation inactive until a documented, attributable Spot-permission signal is verified. Do not infer Spot from margin/bot flags, wallet endpoints, or balances.
- **Tabdeal:** only accept market evidence from the official `exchangeInfo` contract. Require `status = TRADING` and `isSpotTradingAllowed = true` for an active Spot observation. Because that response may not carry a canonical project ID/name, ticker-only collisions must remain pending unless a unique or independently verified identity exists.

## Regression / acceptance tests

The automated test suite must prove that:
- a newly appearing source asset is ingested on a later scheduled discovery run without hand-editing a seed list;
- repeated snapshots are idempotent;
- the same canonical asset discovered by two or all three providers yields one DigiArz canonical asset/listing with multiple provider observations;
- a shared-ticker decoy and an ambiguous identity are not auto-admitted;
- Kifpool catalogue-only and Bit24 identity-only assets can be displayed without being marked Spot-active;
- Tabdeal becomes Spot-active only with both explicit flags;
- no path in this admission flow creates or enables a `demo_trading_pairs` row.

## Operational and release boundary

- The production discovery/processor schedule must remain enabled and must not be slowed, disabled, or rewritten as part of this feature.
- Provider additions and catalogue admission are automated only after the relevant reviewed code, SQL/function changes, and tests have been approved and deployed.
- This document and the Draft implementation do not authorize a Production migration, db push, Edge Function deployment, live sync/write, cron change, or PR merge. Those remain gated by explicit owner approval.
- The current live scheduled discovery and processing jobs are separate from the unmerged PR code; passing CI or observing public provider snapshots does not prove that the new Draft adapters are already active in Production.
