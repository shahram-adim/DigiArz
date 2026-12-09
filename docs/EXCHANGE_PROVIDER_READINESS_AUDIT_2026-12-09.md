# Exchange Provider Readiness Audit — 2026-12-09

Status: documentation-only provider discovery. No live endpoint was called, no provider adapter was activated, no credential was requested, and no production/worker/cron/schema/permission change was made.

## Decision summary

Do not connect a source to the market-depth evaluator until its exact public order-book endpoint, response schema, timestamp/sequence semantics, market identifiers, rate limits, and terms are independently verified. A ticker endpoint is not sufficient for executable market-depth evidence.

| Provider | Public documentation located | Order-book endpoint/schema verified from authoritative docs | Decision |
|---|---|---|---|
| Kifpool | Developer documentation and quickstart located. Quickstart demonstrates a public ticker URL: `GET https://api.kifpool.io/v2/market/ticker?symbol=BTCUSDT`. | No exact public order-book route, depth schema, or provider sequence semantics established from the reviewed pages. | HOLD — ticker only is insufficient. Request/locate authoritative order-book specification before adapter work. |
| Bit24 | No authoritative public API documentation for market depth was verified in this review. | No. | HOLD — do not reverse-engineer undocumented endpoints for tradability. |
| Tabdeal (تبدیل) | No authoritative public API documentation for market depth was verified in this review. | No. | HOLD — do not reverse-engineer undocumented endpoints for tradability. |

## Evidence reviewed

- Kifpool developer docs landing page describes REST and WebSocket API categories, including market endpoints and an Order Book topic, but does not expose a concrete order-book path/schema on the reviewed page.
- Kifpool quickstart documents a public ticker example at `/v2/market/ticker`; this is price ticker evidence only, not bid/ask depth.
- Kifpool rate-limit page states a Free tier limit of 60 requests/minute and 5,000/day, with 2 WebSocket connections. Treat these limits as documentation claims requiring confirmation against current provider terms before use.
- No endpoint probing, account registration, API-key creation, authenticated request, or network integration was performed.

## Required evidence before implementing each adapter

1. Official endpoint URL and HTTP/WebSocket method for public order-book snapshots/updates.
2. Exact market identifier format and a stable provider market ID.
3. Bid/ask level field names, decimal-string guarantees, ordering, depth limits, and snapshot/update semantics.
4. Provider timestamp and sequence/cursor fields, including reset/reconnect behavior.
5. Rate limits and terms permitting automated read-only collection.
6. Sanitized official response examples and schema-drift fixtures.
7. Independent mapping review from provider market ID to canonical pair.
8. Successful deterministic tests for stale/future data, replay, sequence gaps, malformed levels, crossed books, and reconnect/resnapshot.

## Safe next action

Obtain the official order-book documentation or a provider-confirmed sanitized sample for Kifpool, Bit24, and Tabdeal. Until then, keep all three in `documentation_pending` status. Do not mark any asset tradable based on ticker/listing presence. Keep Market intake fail-closed.

## Scope and safeguards

This is a branch-only audit note. It does not create a connector, call provider endpoints, use credentials, schedule polling, alter Production, or enable Market orders.
