# Kifpool official API provenance check — 2026-12-11

## First-party link verified

The public homepage at https://kifpool.me/ publishes a developer-documentation link labelled "مستندات API قیمت و اطلاعات بازار برای توسعه‌دهندگان" (homepage link 63). Following that exact link resolves to:

- https://api.kifpool.app/reference
- The destination identifies itself as "Scalar API Reference".

This is first-party link provenance for the documentation host. It is stronger evidence than a search result alone.

## Documentation content remains unavailable to this audit

The reference page currently renders as a JavaScript application and exposes no extractable OpenAPI schema, endpoint list, or request/response definitions through the read-only page retrieval used here. Consequently, this review cannot yet establish:
- a public asset-catalog endpoint;
- market/instrument identifiers and their semantics;
- chain/network and contract/mint fields;
- market status, order-book, or execution constraints.

Do not infer endpoint paths or response schemas from unrelated documentation examples.

## Alternate hosts: not authenticated as first-party

Search results surfaced https://docs.kifpool.io/ and example API URLs on https://api.kifpool.io/. The official homepage link inspected above points to api.kifpool.app, not those alternate hosts. This audit did not establish ownership or a first-party link relationship for docs.kifpool.io / api.kifpool.io.

**Policy:** do not treat docs.kifpool.io / api.kifpool.io as authoritative Kifpool API documentation until their ownership and relationship to kifpool.me are independently established. Do not build adapters from their sample endpoints.

## What is proven — and not proven

Proven:
- Kifpool's public homepage links to https://api.kifpool.app/reference as its developer API documentation.
- The destination is presented as a Scalar API Reference.

Not proven:
- The API exposes a complete asset catalog or chain/contract metadata.
- Any Kifpool instrument maps to a specific token contract or Solana mint.
- Any candidate is currently tradable with adequate executable liquidity.
- Any candidate in the 727-row snapshot is approved.

## Next read-only verification

1. Obtain the OpenAPI document URL from the Scalar page itself or its page source, without guessing endpoint paths.
2. Validate the schema origin remains on the first-party linked host.
3. Identify public asset/market endpoints and documented chain/contract fields, if present.
4. Compare exact venue instrument IDs to chain + contract/mint; ticker-only matches remain rejected.
5. Independently verify active status, quote asset, increments, min/max order size, fees, fresh two-sided book, and executable depth/slippage.

## Safety boundary

Read-only public-site inspection and documentation only. No account login, API key, trade permission, order submission, Production/Supabase writes, pair activation, Cron/order-engine changes, merge, or deployment.


## Follow-up inspection — alternate documentation host (2026-12-11)

The separately discoverable https://docs.kifpool.io/ landing page and its quickstart were inspected. The landing page advertises REST, WebSocket, SDK, HMAC authentication, payment gateway, and sandbox documentation; its quickstart uses `https://api.kifpool.io/v2/market/ticker?symbol=BTCUSDT` and gives example ticker fields. However:

- The official homepage's developer link still resolves to `api.kifpool.app/reference`, not `docs.kifpool.io`.
- The alternate quickstart's API host is `api.kifpool.io`, also different from the first-party linked host.
- The quickstart's sample response is illustrative text and is not a live response or a schema contract.
- The inspected pages do not establish a first-party ownership link from `kifpool.me` to either alternate host.

Therefore this inspection does not change the fail-closed decision: no adapter endpoint, venue instrument mapping, chain/contract identity, or tradability claim is promoted from these pages. The official Scalar page remains the only developer-documentation destination linked from the Kifpool homepage, and its schema is not extractable in this review.
