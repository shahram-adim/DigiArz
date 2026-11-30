# Kifpool, Bit24 and Tabdeal — Production curation review (2026-11-30)

## Scope and safety
This is a read-only Production review supporting the owner-approved Draft work in PR #70. It does not apply a migration, write rows, call a production sync function, deploy an Edge Function, or change cron, wallets, balances, orders, demo pairs, or the order engine.

## Current Production observation counts
Read-only grouped query against `public.exchange_asset_observations`:

| Exchange | Observed | Active observations | Matched | Ambiguous | Pending | Unmatched | Unique base symbols |
|---|---:|---:|---:|---:|---:|---:|---:|
| Kifpool | 1,272 | 1,272 | 1,121 | 19 | 90 | 42 | 1,272 |
| Bit24 | 351 | 351 | 291 | 26 | 34 | 0 | 176 |
| Tabdeal | 1,138 | 1,138 | 331 | 127 | 658 | 22 | 626 |

These are observation rows, not unique canonical assets, not verified Spot market counts, and not demo-tradable pair counts.

## Canonical matches not yet in curated listings
A separate read-only join of matched observations to `crypto_assets` and `admin_market_listings` found:

| Exchange | Matched canonical assets | Already curated | Matched but not curated | Unresolved observations |
|---|---:|---:|---:|---:|
| Kifpool | 1,120 | 774 | 346 | 151 |
| Bit24 | 146 | 97 | 49 | 60 |
| Tabdeal | 180 | 121 | 59 | 807 |

A fresh-price filter (positive USD price, active canonical asset, `last_updated` within 24 hours) leaves 335 Kifpool, 49 Bit24 and 43 Tabdeal matched-but-not-curated canonical assets. These counts overlap across providers and must not be summed as unique assets.

## Why matched assets are still absent
The live `private.auto_list_verified_exchange_asset()` trigger currently requires:
- a matched observation with `is_active=true`;
- an active canonical asset with a positive price updated within 24 hours;
- exactly one active `crypto_assets` row for that ticker;
- no other curated listing with the same ticker;
- no conflicting enabled demo pair.

The ticker uniqueness conditions are conservative but block many correctly identified canonical assets when multiple projects legitimately share a ticker. The curated table is keyed by `coingecko_id`, so canonical IDs—not ticker strings—are the correct identity key. Any exception must remain display-only and must not create or enable a demo pair.

## Provider-specific handling required

### Kifpool
- The persisted `headerCoins` GraphQL operation is a coin catalog, not a Spot market feed. It provides `nameId`, names and catalog metadata, but no market pair or Spot-status proof.
- The existing offset/limit pagination helper and tests are already present; do not rewrite pagination.
- A catalog-only observation must remain non-tradable. Canonical matching may use exact `nameId = crypto_assets.coingecko_id` evidence (plus reviewed exact-name aliases), even when the row is marked non-market-active. Do not synthesize an IRT market or demo pair.
- The current Draft alias SQL quarantines the synthetic catalog market signature; its matching and curation behavior must be reviewed together so quarantine does not also prevent safe catalog display.

### Bit24
- The documented v2 market catalog has nested `base_coin` / `quote_coin` metadata and requires the `X-BIT24-APIKEY` header.
- The documented response does not establish Spot availability. `margin_order_status` and `bot_order_status` are not Spot permission flags.
- The adapter correctly fails closed for Spot status. A verified base-coin identity may be displayed as an exchange-discovered asset without enabling trading. Do not use the wallet-assets endpoint or read account balances to infer Spot status.

### Tabdeal
- The official public `exchangeInfo` contract and live snapshot are available in the Draft workflow. The latest recorded public snapshot returned 1,015 active Spot markets across 510 unique base assets (506 IRT-quoted and 509 USDT-quoted markets).
- The current adapter correctly requires `status=TRADING` and `isSpotTradingAllowed=true`.
- The adapter currently has no human asset name / canonical ID from the market response. Do not match ambiguous tickers by symbol alone; only unique-ticker or independently verified canonical-ID mappings may be admitted. The older Production `dynamic-info` observations are not equivalent to the official `exchangeInfo` snapshot.

## Safe acceptance criteria for the next Draft implementation
1. Keep canonical asset display, provider market evidence, and DigiArz demo tradability as separate states.
2. Allow a source-backed canonical asset to enter `admin_market_listings` by exact `coingecko_id` even when its ticker is shared, provided the identity evidence is unique and reviewed.
3. Permit Kifpool catalog-only records to be matched/displayed without treating them as active markets.
4. Permit Bit24 base-coin metadata to be displayed without claiming Spot status.
5. For Tabdeal, admit only explicit active Spot observations with a unique or independently verified canonical identity.
6. Never create or enable `demo_trading_pairs` from this curation path.
7. Preserve existing listings and demo pairs; do not disable or delete anything as part of the expansion.
8. Test the candidate path against disposable PostgreSQL fixtures and the exact current trigger/function contract before any release proposal.

## Verification and release boundary
- Live Production counts and trigger definition were read only on 2026-11-30.
- PR #70 HEAD `85361fcd786a0a0567f6f5479920c9d041dc4945`: Exact Decimal run `46472084715` success; Iranian exchange matching integration `46472084841` success; live read-only snapshot `46472084865` success.
- PR #70 remains Draft and unmerged.
- No Production writes, migrations, function replacements, deploys, live syncs, cron/worker changes, wallet/balance/order changes, or demo-pair changes were made.
