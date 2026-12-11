# Kifpool official API provenance check — 2026-12-11

## Finding

The public homepage at https://kifpool.me/ exposes a developer-documentation link labelled "مستندات API قیمت و اطلاعات بازار برای توسعه‌دهندگان". The link target is:

- https://api.kifpool.app/reference

The reference currently returns a JavaScript-rendered Scalar API Reference page with no extractable endpoint/schema text in this read-only review. Therefore this check confirms the documentation link published by the official homepage, but does not yet confirm any API endpoint, token contract mapping, venue instrument mapping, or market tradability.

## Untrusted / unverified documentation host

Search results also surfaced https://docs.kifpool.io/ and example endpoints on https://api.kifpool.io/. The official homepage link inspected above points to api.kifpool.app, not docs.kifpool.io or api.kifpool.io. No first-party link or other ownership proof for those alternate hosts was established in this review.

**Policy:** do not treat docs.kifpool.io / api.kifpool.io as authoritative Kifpool API documentation until their ownership and relationship to kifpool.me are independently established. Do not build production adapters from their sample endpoints.

## What this proves — and does not prove

Proves:
- The official Kifpool homepage links to api.kifpool.app/reference as developer API documentation.

Does not prove:
- That the API exposes a complete asset catalog or chain/contract metadata.
- That a Kifpool market/instrument maps to a specific token contract or Solana mint.
- That a listed asset is currently tradable with adequate executable liquidity.
- That any candidate in the 727-row snapshot is approved.

## Next read-only verification

1. Inspect the Scalar reference's actual OpenAPI document and confirm its origin from the official linked host.
2. Identify documented public asset/market endpoints, if any.
3. Compare venue instrument identifiers against exact chain + contract/mint metadata, not ticker alone.
4. Independently test current market status and executable pricing/depth before considering admission.

## Safety boundary

Read-only public-site inspection and documentation only. No account login, API key, trade permission, order submission, Production/Supabase writes, pair activation, Cron/order-engine changes, merge, or deployment.
