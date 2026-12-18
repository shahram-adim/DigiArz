# Bitpin public WebSocket validation plan

Status: design only; provider remains disabled.

## Scope and safety

- Use only Bitpin's documented public market-data channels: `market:<symbol>` and `orderbook:<symbol>`.
- Do not request an API key, call private channels, call `/api/v1/usr/ws-info/`, or send orders/cancellations.
- Bitpin does not provide a testnet. Any live validation must be explicitly bounded, read-only, and stop immediately on unexpected authentication, rate-limit, or protocol responses.
- This plan does not authorize production deployment, Edge Function changes, cron/worker changes, or order-engine changes.

## First gate: public REST contract before WebSocket

Before any WebSocket work, validate the simpler documented public REST path for one IRT market. This avoids assuming that a WebSocket connection is necessary to prove a tradable public market-data contract.

- Market catalog: `GET https://api.bitpin.org/api/v1/mkt/markets/` (public; no token). Confirm the exact market symbol, active/tradable state, and `precision.price` / `precision.amount` tick sizes from the returned market object.
- Tickers: `GET https://api.bitpin.org/api/v1/mkt/tickers/` (public; no token). Match exactly one ticker to the selected market; preserve numeric values as decimal strings and validate timestamp/freshness.
- Order book: `GET https://api.bitpin.org/api/v1/mth/orderbook/{symbol}/` (public; no token). Fetch one snapshot only; require positive best bid and ask, bid strictly below ask, and exact precision compliance.
- Official default limits are 200 market-catalog requests/minute/IP, 300 ticker requests/minute/IP, and 60 order-book requests/minute/IP. Do not poll per-symbol tickers if the all-market ticker endpoint suffices. Keep the initial probe to one market and a single order-book request.
- Alternate official domains are `api.bitpin.ir` and `api.bitpin.market`; use one domain consistently for REST and WebSocket. A DNS failure on one hostname is an environment limitation; do not retry in a tight loop or infer exchange downtime.
- Hard stop if market symbol/active/precision fields are missing, ticker cannot be uniquely matched, timestamp is absent/stale, the book is one-sided/crossed, or response numeric precision cannot be retained exactly.
- This REST gate remains public and read-only. Never call private suspensions, account, wallet, or order endpoints. Passing this gate permits only a separately reviewed small-cohort test; it does not authorize runtime activation or production deployment.

Official first-party contract: https://github.com/bitpin-dev/bitpin-sdk/blob/main/spec/bitpin.yaml and https://bitpin-dev.github.io/bitpin-sdk/market-data/.

## Staged validation

1. **Single-symbol handshake** — connect to the documented public Centrifugo WebSocket endpoint; subscribe to one known IRT market's ticker and order-book channels. Record only connection outcome, channel names, message types, and local receive timestamps. Do not record credentials or account data.
2. **Initial synchronization** — obtain one public REST order-book snapshot within the documented 60 requests/minute/IP limit, then subscribe to order-book updates. Verify the SDK's documented initial-state behavior and confirm that the consumer does not treat an empty/uninitialized book as valid.
3. **Freshness and integrity** — verify bid/ask levels are positive, best bid is strictly below best ask, decimal strings are preserved exactly, and receive age stays within the DigiArz 120-second parser limit. A timeout, malformed update, crossed book, or missing side marks the symbol stale and blocks publication.
4. **Disconnect recovery** — deliberately close the client connection in a controlled local test, reconnect, fetch a fresh REST snapshot, and only then resume publication. Until resynchronized, keep the symbol stale. Do not assume message sequence/gap detection exists unless the protocol exposes and the test confirms it.
5. **Small fan-out** — after single-symbol success, add a small fixed cohort (for example 5 symbols), each with one ticker watch and one order-book watch. Measure connection stability, subscription acknowledgements, message cadence, memory, and freshness. Increase cohort size only after a passing run.
6. **Capacity gate** — do not claim support for 175 markets until a staged test demonstrates the required number of simultaneous public subscriptions, stable reconnect/recovery, and freshness under documented provider limits. One WebSocket connection is not evidence of unlimited channel capacity.

## Pass criteria

- Public-only handshake succeeds without credentials.
- Every requested subscription is acknowledged and mapped to exactly one consumer.
- Initial snapshot plus updates produce a valid two-sided book.
- Disconnect/reconnect cannot publish stale or partially synchronized data.
- Exact decimal strings remain unchanged.
- No private endpoints, account data, trading actions, or production writes are used.
- The measured cohort size and test duration are recorded; untested scale is explicitly marked unknown.

## Current decision

The existing Bitpin parser and its tests remain isolated from runtime. This document defines the next validation work; it does not activate Bitpin or assert that the live connection/capacity has passed.


## Execution record template (required before any live probe)

Record the following in a local, non-production test report:

- Test date/time (UTC), client/runtime version, and network environment.
- Exact public endpoint hostname and documented channel names used.
- Symbol cohort size (start with 1; do not jump directly to 175).
- Whether the public connection and each subscription were acknowledged.
- Snapshot timestamp, first update receive time, and measured update-age distribution.
- Whether decimal payloads were preserved as strings without numeric conversion.
- Disconnect/reconnect outcome and proof that publication stayed blocked until a fresh snapshot was installed.
- Final outcome: PASS, FAIL, or NOT RUN; include the reason for any NOT RUN result.

## Hard stop conditions

Stop the probe and mark it FAIL (not a retry loop) if any of these occur:

- The endpoint requests credentials or redirects to an authenticated/private flow.
- A subscription is rejected, channel identity is unexpected, or payload shape differs from the documented contract.
- Rate limiting, repeated disconnects, malformed/crossed/one-sided books, or stale data occurs.
- The client cannot prove that stale data is withheld during reconnect and resynchronization.

Do not retain full market payloads, IP addresses, tokens, cookies, or connection secrets in the report. A bounded public-data probe is not evidence of production readiness; runtime activation still requires separate review and approval.


## SDK-specific implementation constraints (verified against official docs)

- The official SDK documents one WebSocket connection carrying all subscribed channels; close that shared connection through the client lifecycle, not by creating one connection per symbol.
- Each distinct watch (method + symbol + timeframe) has its own update queue. Assign exactly one consumer task to each watch; multiple tasks awaiting the same watch split updates and therefore are not a broadcast mechanism.
- `watch_ticker(symbol)` subscribes to `market:<symbol>` and emits ticker updates on trades. `watch_order_book(symbol)` subscribes to `orderbook:<symbol>` and emits when the book changes. These are separate watches and require separate single-consumer loops.
- The SDK documents an initial REST snapshot followed by WebSocket updates; the provider pushes order-book updates only when the book changes. A quiet channel must not be interpreted as a frozen-but-fresh book: enforce a local freshness deadline and stale gate.
- Watch calls support a timeout and raise `RequestTimeout` when no update arrives in time. Treat timeout as stale and trigger the controlled resynchronization path; do not silently reuse the previous book as fresh.
- TypeScript SDK explicitly does not offer `watchTickers` bulk streaming. Do not design around a bulk ticker subscription API.
- Public REST order-book default limit is 60 requests/minute/IP. A 175-symbol cold bootstrap requiring one snapshot per symbol cannot be assumed to complete in one minute; schedule bounded batches and keep not-yet-bootstrapped symbols unavailable.
- Documentation confirms a shared connection, but does not publish a maximum channel/subscription count or guarantee throughput for 175 markets. Capacity remains an empirical, unverified gate.

Official references checked: Bitpin SDK WebSocket, TypeScript, Market data, Configuration, and Rate limits documentation.


## Canonical references and test-environment limitation

- WebSocket lifecycle, channel mapping, one-consumer-per-watch queues, REST bootstrap, and timeout behavior: https://bitpin-dev.github.io/bitpin-sdk/websocket/
- TypeScript capability list, including the explicit absence of `watchTickers`: https://bitpin-dev.github.io/bitpin-sdk/typescript/
- Official API specification (domains, public/private endpoint classification, and REST rate-limit defaults): https://github.com/bitpin-dev/bitpin-sdk/blob/main/spec/bitpin.yaml
- SDK FAQ confirms there is no Bitpin testnet; calls reach the real exchange: https://bitpin-dev.github.io/bitpin-sdk/faq/

**Execution status:** NOT RUN. This repository workflow can run isolated integration tests, but it is not a controlled WebSocket client environment. No public live socket handshake or subscription has been performed by this change. Do not treat CI success as a WebSocket connectivity or 175-market capacity result. A live probe must be run separately in a controlled, read-only environment and recorded using the execution template above.


## Latest bounded connectivity attempt (2026-12-13)

- Attempted a single unauthenticated TLS/WebSocket HTTP Upgrade handshake to the documented public endpoint `centrifugo.bitpin.org:443/connection/websocket`.
- Outcome: **NOT RUN / environment blocked before connection**. The execution environment could not resolve the hostname (`Temporary failure in name resolution`); no TCP/TLS connection, WebSocket handshake, subscription, or market-data request reached Bitpin.
- No retries, credentials, private endpoints, account data, or trading actions were used.
- This is an environment/network limitation, not evidence that Bitpin is unavailable or that the provider protocol failed. Re-run the one-symbol handshake from a controlled network-enabled runner before any fan-out test.
