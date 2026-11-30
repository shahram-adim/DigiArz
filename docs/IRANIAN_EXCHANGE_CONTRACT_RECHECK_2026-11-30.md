# Iranian exchange contract re-check — 2026-11-30

## Scope

Read-only source review of the current PR #70 branch. This note distinguishes provider-owned documentation from third-party observations. It does not certify live availability, market status, or Production ingestion.

No exchange API was called by DigiArz code. No Supabase/Production read or write, migration, deployment, sync, cron/worker, order-engine, wallet, or balance action was performed.

## Current branch endpoints and extraction path

The current `sync-iran-exchange-assets/index.ts` branch config contains:

- Bitpin: `https://api.bitpin.ir/api/v1/mkt/markets/`
- Ramzinex: `https://publicapi.ramzinex.com/exchange/api/v1.0/exchange/pairs`
- Balinex: `https://datafeed.balinex.com/api/datafeed`
- Tetherland: `https://service.tetherland.com/api/v5`

Except for provider-specific adapters already present for Bit24, Arzinja and Kifpool, these providers currently pass through the shared generic extraction path. That path recognizes a broad set of possible status keys, but an unrecognized or missing status does not count as active. This is a conservative fallback, not proof that each provider's response schema or tradability semantics have been verified.

## Bitpin

- The public Bitpin SDK specification maintained in the `bitpin-dev` GitHub organization lists `GET /api/v1/mkt/markets/` as a public, idempotent market-data endpoint.
- The same specification lists `api.bitpin.org`, `api.bitpin.ir`, and `api.bitpin.market` as supported REST domains. The current branch's `.ir` host and markets path are therefore consistent with that specification.
- The specification distinguishes the markets endpoint from the public tickers endpoint.
- The specification reviewed here does not establish the exact response field that proves Spot tradability (for example, whether `tradable` is the authoritative field). Until a provider-owned response schema/fixture confirms it, only an explicit recognized affirmative status may be treated as active; absent/unknown status remains inactive.
- Required next evidence: a sanitized response fixture from the markets endpoint and the provider's authoritative status semantics, then adapter-to-extraction regression tests.

## Ramzinex

- The repository `ramzinex/php-sdk` is under the `ramzinex` GitHub organization and links to the Postman API documentation.
- Its README demonstrates a `getPrice(pair_id)` call with token/API-key headers and a sample pair-price response. This is evidence for a private/authenticated price example; it does not, by itself, prove that the public pairs endpoint is unauthenticated or document its response schema.
- A third-party project lists `https://publicapi.ramzinex.com/exchange/api/v1.0/exchange/pairs` as a public market-data route. This is a useful lead, not provider-owned confirmation.
- The current branch uses that host/path, but the public route, authentication requirements, response schema, pagination, pair status, quote units, and order-book relationship remain unverified from provider-owned material in this review.
- Do not mark Ramzinex markets active or add a provider-specific parser solely from the third-party listing. Required next evidence: provider-owned Postman collection content or written confirmation plus a sanitized response fixture.

## Balinex

- The current branch uses `https://datafeed.balinex.com/api/datafeed` through generic extraction.
- No provider-owned public API contract or response fixture was established in this review.
- A third-party read-only integration describes Balinex's exposed price list as an indicative snapshot and notes limitations around public order-book/trade access. This cannot establish DigiArz's endpoint schema or market-active semantics.
- Required next evidence: official API documentation or provider confirmation, sanitized response fixture, quote-unit definition, refresh cadence, and explicit evidence distinguishing an order-book market from an indicative price feed.
- Until then, do not claim that the generic datafeed proves a live, executable Spot market.

## Tetherland

- The current branch uses `https://service.tetherland.com/api/v5` through generic extraction.
- No provider-owned API schema or fixture for this exact route was established in this review.
- Third-party descriptions characterize Tetherland as an instant-swap/broker price source rather than an order-book venue. This is not provider-owned confirmation, but it is a warning not to equate its displayed buy/sell price with order-book depth or last trade.
- Required next evidence: official API documentation/confirmation, sanitized response fixture, exact quote units, price semantics (broker quote vs order book), and explicit availability/status fields.
- Do not count Tetherland broker quotes as executable order-book Spot markets without evidence.

## Decision and next steps

1. Keep the four current endpoints unchanged until provider-owned evidence or a validated fixture justifies a change.
2. Do not treat generic extraction success as provider-contract validation.
3. Keep unknown or missing status inactive; never infer Spot from a ticker, a displayed price, a margin/bot flag, or an OTC/broker quote.
4. Add one fixture and a provider-specific parser only after the response contract and status semantics are attributable to the provider.
5. Report discovery observations separately from verified active Spot markets and separately again from DigiArz demo-tradable assets.

## Sources reviewed

- Bitpin SDK specification: https://github.com/bitpin-dev/bitpin-sdk/blob/main/spec/bitpin.yaml
- Ramzinex organization SDK: https://github.com/ramzinex/php-sdk
- Postman documentation linked by Ramzinex SDK: https://documenter.getpostman.com/view/15475713/UyxnD4dH
- Third-party Ramzinex endpoint listing (lead only): https://github.com/dwin-gharibi/ramzinex-mcp
- Third-party Iranian exchange market-data integration (observations only): https://github.com/sepehr071/iran-crypto-mcp
