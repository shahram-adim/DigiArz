# Exchange Provider Readiness Audit — 2026-12-09

Status: documentation-only provider discovery. No live endpoint was called, no provider adapter was activated, no credential was requested, and no production/worker/cron/schema/permission change was made.

## Decision summary

Do not connect a source to the market-depth evaluator until its exact public order-book endpoint, response schema, timestamp/sequence semantics, market identifiers, rate limits, and terms are independently verified. A ticker endpoint is not sufficient for executable market-depth evidence.

| Provider | Public documentation located | Order-book endpoint/schema verified from authoritative docs | Decision |
|---|---|---|---|
| Kifpool | Developer documentation and quickstart located. Quickstart demonstrates a public ticker URL: `GET https://api.kifpool.io/v2/market/ticker?symbol=BTCUSDT`. | No exact public order-book route, depth schema, or provider sequence semantics established from the reviewed pages. | HOLD — ticker only is insufficient. Request/locate authoritative order-book specification before adapter work. |
| Bit24 | A third-party Python SDK documents candidate host/path and a typed order-book shape; it is not an official Bit24 source. Its client constructor requires an API key. | Candidate REST route and fields are described by third-party code, but public unauthenticated access, current official schema, timestamp/sequence, and data-use terms are unverified. | HOLD — do not treat the SDK as official or assume the book endpoint is public. |
| Tabdeal (تبدیل) | No authoritative public API documentation for market depth was verified in this review. | No. | HOLD — do not reverse-engineer undocumented endpoints for tradability. |

## Evidence reviewed

- Kifpool docs landing page advertises REST market endpoints and a WebSocket Order Book topic, but exposes no concrete depth route or schema in the reviewed page. Its quickstart explicitly demonstrates only a public ticker endpoint and sample ticker fields; that is not bid/ask depth.
- Bit24 third-party SDK docs expose a candidate base URL `https://rest.bit24.cash`, API version `v1`, and route template `pro/capi/{version}/markets/orderbooks`. Its typed response describes `id`, `market_symbol`, `buy_orders`, `sell_orders`; each level has `market_id`, `each_price`, and `available_amount`. The same SDK documents `api_key` as a required constructor argument. This is non-authoritative evidence: public access, actual live response, timestamps, sequence IDs, rate limits, and permission to reuse data remain unverified.
- No official Bit24 API specification or provider confirmation was found in this review. Do not call the third-party candidate endpoint or create credentials as a shortcut.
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

## Follow-up source review — Tabdeal official SDK

A read-only review of the official `Tabdeal-Exchange/tabdeal-python` repository confirms that its spot SDK marks `depth(symbol, limit)` and `exchange_info(...)` as unauthenticated market-data calls, and constructs read URLs under `https://api1.tabdeal.org/r/api/v1/`. Its WebSocket helper sends a subscription payload for `{symbol}@depth@2000ms` to `wss://api1.tabdeal.org/stream/`. This confirms the SDK's candidate request construction only; it does not confirm the live server's response schema, whether the stream is a snapshot or delta, sequence continuity, timestamps, reconnect/resnapshot rules, or redistribution permission.

The repository's changelog surfaced in this review is dated 2022-07-24, while the repository also lists later pull-request activity. Treat the SDK as useful implementation evidence, not as a substitute for current API documentation or written provider confirmation. No endpoint was called and no credentials were used.

References: [official SDK spot source](https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/spot.py), [official SDK WebSocket source](https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/websocket_client.py), [SDK changelog](https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/CHANGELOG.md), [SDK pull requests](https://github.com/Tabdeal-Exchange/tabdeal-python/pulls).


## Follow-up source review — Kifpool and Bit24

The Kifpool quickstart explicitly labels its ticker example as public/no API key and shows only `symbol`, `price`, 24-hour high/low, volume, and change fields. The docs landing page lists an Order Book WebSocket category, but the reviewed page does not link a concrete endpoint or schema. Therefore Kifpool remains ticker-only for evidence purposes.

For Bit24, a third-party Python SDK documents the candidate REST route template `pro/capi/{version}/markets/orderbooks` on `https://rest.bit24.cash`, and a typed response with `market_symbol`, `buy_orders`, `sell_orders`, and per-level `market_id`, `each_price`, `available_amount`. Its SDK constructor requires an API key. Because this is not official Bit24 documentation, it does not prove that the route is currently supported, public, or suitable for read-only collection. The typed schema also does not establish exchange timestamps, sequence IDs, or snapshot/delta continuity. Bit24 remains HOLD.

References: [Kifpool quickstart](https://docs.kifpool.io/blog/api-quickstart.html), [Kifpool developer docs](https://docs.kifpool.io/), [third-party Bit24 route/client reference](https://amiwrpremium.github.io/python-bit24/reference/clients/_core/), [third-party Bit24 order-book schema](https://amiwrpremium.github.io/python-bit24/reference/types/responses/order_book/).
