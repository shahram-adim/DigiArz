# Provider Market Data Acceptance Checklist — 2026-12-09

## Purpose

Define the evidence required before implementing or enabling a live market-data adapter for Kifpool, Bit24, or Tabdeal. This checklist is documentation only. It does not authorize production access, order routing, cron/worker changes, deployment, or trading-pair activation.

## Current decision

**HOLD** for all three providers until the required official evidence is obtained and independently reviewed. A ticker, market-list entry, last-traded price, or asset listing is not proof of executable market depth.

## Required provider evidence

A provider is eligible for adapter implementation only after all applicable items are documented from official provider material or written provider confirmation:

1. Official API base URL, version, environment, and terms of use.
2. Public market/instrument discovery endpoint and exact response schema.
3. Order-book snapshot endpoint, including bid/ask level semantics and quantity units.
4. Streaming update mechanism, if available, including snapshot-to-delta synchronization rules.
5. Monotonic sequence/update identifiers, reset behavior, replay and gap detection rules.
6. Exchange event timestamp format, timezone, precision, and clock semantics.
7. Rate limits, connection limits, burst limits, and backoff guidance.
8. Authentication requirements, IP restrictions, and credential handling requirements.
9. Symbol normalization rules, including base/quote assets, market status, and precision/filters.
10. Explicit permission to consume and display the data in DigiArz, including redistribution/attribution constraints.
11. At least one provider-supplied sample snapshot and (if streaming exists) a sample update sequence.
12. Provider support contact or canonical documentation URL for resolving schema changes.

## Adapter acceptance gates

- HTTPS only; exact official origins must be allowlisted.
- Reject unknown or malformed market identities; never infer base/quote from ambiguous symbols.
- Validate numeric fields as bounded decimal strings; do not use floating-point arithmetic for financial quantities.
- Validate timestamps, future-time rejection, freshness, sequence monotonicity, duplicate replay, and sequence gaps.
- Bind every observation to a verified provider key, provider instrument ID, and canonical pair ID.
- Never treat last price/ticker data as a substitute for bid/ask depth.
- Reject stale, crossed, locked, unsorted, incomplete, or insufficient-depth books.
- Do not trust caller-supplied low-depth classifications; require independently reviewable source, threshold, version, and effective time.
- Enforce documented provider rate limits and bounded reconnect/backoff behavior.
- Keep ingestion side-effect-free until a separately reviewed server-side activation design exists.
- Add deterministic fixtures for valid, malformed, stale, replayed, out-of-order, gap, and provider-reset cases.
- Run tests only against fixtures or explicitly approved disposable environments; no live order or production mutation tests.

## Pair tradability rule

A pair may be considered for later policy review only when all of the following are true:

- The provider instrument is officially documented and currently active.
- Base and quote identities are unambiguous and mapped to an approved canonical pair.
- Fresh, timestamped bid and ask depth is available and passes the market-depth policy.
- Provider sequence integrity and snapshot/delta continuity are verified.
- Trading filters, quantity increments, minimums, and precision are known.
- Data-use permission and operational limits are documented.
- Server-side validation and all independent trading-policy approvals are complete.

Passing this checklist is not order acceptance, fill, settlement, or permission to enable a production worker.

## Provider evidence register

| Provider | Evidence currently established | Missing / unverified | Decision |
|---|---|---|---|
| Kifpool | Official docs landing page advertises REST market endpoints and a WebSocket Order Book category. Quickstart marks only the ticker request as public/no API key and shows ticker fields (`symbol`, `price`, 24h high/low, volume, change). | No concrete depth route or bid/ask schema in reviewed docs; no snapshot/delta sync, sequence, timestamp, filters, current rate-limit confirmation, or DigiArz data-use permission. | HOLD |
| Bit24 | Third-party Python SDK documents candidate host `https://rest.bit24.cash`, route template `pro/capi/{version}/markets/orderbooks`, and typed fields `market_symbol`, `buy_orders`, `sell_orders`; each level has `market_id`, `each_price`, `available_amount`. SDK constructor requires an API key. | Not official Bit24 evidence; public/unauthenticated access, current route/schema, timestamps, sequence/snapshot-delta behavior, rate limits, market filters, and DigiArz data-use permission remain unverified. | HOLD |
| Tabdeal | Official Tabdeal-Exchange Python SDK documents REST spot `depth(symbol, limit)` and `exchange_info(...)` methods as unauthenticated market-data calls. SDK client builds read URLs under `https://api1.tabdeal.org/r/api/v1/`, so the documented candidate depth route is `GET /r/api/v1/depth`; market metadata route is `GET /r/api/v1/exchangeInfo`. Official SDK WebSocket helper subscribes to `{symbol}@depth@2000ms` at `wss://api1.tabdeal.org/stream/`. | Confirm live documentation/schema and response fields, snapshot/delta synchronization and sequence semantics, timestamps, limits, symbol/filter rules, and DigiArz data-use permission. The SDK does not establish that the stream is a complete executable book or that its updates can be safely synchronized. | HOLD |

## Evidence references

- Kifpool docs: https://docs.kifpool.io/
- Kifpool public ticker quickstart: https://docs.kifpool.io/blog/api-quickstart.html
- Tabdeal official SDK README: https://github.com/Tabdeal-Exchange/tabdeal-python
- Tabdeal official SDK spot source: https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/spot.py
- Tabdeal official SDK WebSocket source: https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/websocket_client.py
- Bit24 third-party SDK route/client reference (lead only; not authoritative): https://amiwrpremium.github.io/python-bit24/reference/clients/_core/
- Bit24 third-party SDK order-book response schema (lead only; not authoritative): https://amiwrpremium.github.io/python-bit24/reference/types/responses/order_book/

## Explicit non-actions

This document does not:
- call any provider API;
- add credentials or secrets;
- enable any asset or market;
- change Production Supabase, schema, Auth, Cron, worker, or permissions;
- change order-engine behavior;
- merge, publish, or deploy any branch.

## Exit criteria

Update the evidence register only when official documentation or written provider confirmation is available. Implement one provider adapter at a time, beginning with fixture-backed parser tests and an isolated read-only integration review. Production activation requires a separate explicit approval.

## Implementation verification note — 2026-12-09

The provider-agnostic ingestion contract now supports an opt-in consecutive-sequence guard for providers whose official stream contract explicitly guarantees contiguous update IDs. When enabled, a gap is rejected with `provider_sequence_gap`; when disabled, the existing monotonic replay/regression guard remains in effect. Regression coverage was added for both behaviors. GitHub Actions run [#63](https://github.com/shahram-adim/DigiArz/actions/runs/48327550010) passed all three jobs (RPC contract, market-depth policy, provider-ingestion contract) on commit `cee3e79ca40b38236cb8263f476c889345442c49`.

This generic guard does **not** establish that any provider uses contiguous sequence IDs, does not validate any provider payload, and does not change the HOLD decision for Kifpool, Bit24, or Tabdeal.


## Follow-up verification — Kifpool and Bit24

- Kifpool quickstart explicitly labels the ticker example as public/no API key and supplies ticker-only fields. The landing page lists an Order Book WebSocket category but the reviewed page does not provide a concrete depth endpoint/schema. Do not treat the ticker endpoint as market-depth evidence.
- The Bit24 SDK reference is third-party and its client requires an API key. Its candidate order-book route and typed fields are useful only as a lead; they do not prove that the route is official, public, current, timestamped, sequenced, or licensed for DigiArz data use.
- No live requests, credentials, or provider accounts were used. All three providers remain HOLD.
