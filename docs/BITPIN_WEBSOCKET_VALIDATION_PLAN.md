# Bitpin public WebSocket validation plan

Status: design only; provider remains disabled.

## Scope and safety

- Use only Bitpin's documented public market-data channels: `market:<symbol>` and `orderbook:<symbol>`.
- Do not request an API key, call private channels, call `/api/v1/usr/ws-info/`, or send orders/cancellations.
- Bitpin does not provide a testnet. Any live validation must be explicitly bounded, read-only, and stop immediately on unexpected authentication, rate-limit, or protocol responses.
- This plan does not authorize production deployment, Edge Function changes, cron/worker changes, or order-engine changes.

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
