# Provider API Evidence Request — DigiArz (2026-12-09)

Purpose: obtain provider-authoritative documentation before any read-only market-data adapter is designed. This is an inquiry template only. It does not authorize API access, credential creation, polling, redistribution, production changes, or trading activation.

## Shared request (send separately to each provider)

DigiArz is evaluating a read-only public market-data integration for a demo trading simulator. We need the official, current documentation or a provider-confirmed sanitized example for the following:

1. Public REST endpoint for order-book snapshot (HTTP method, exact URL, required parameters).
2. Public WebSocket endpoint and exact subscription message, if supported.
3. Full response/update schema: market identifier, bids, asks, price/quantity units, decimal precision, ordering, depth limits.
4. Whether WebSocket messages are full snapshots or deltas; how to obtain and synchronize an initial snapshot with subsequent updates.
5. Sequence/update ID fields: monotonicity, continuity guarantees, gap detection, replay handling, reset/reconnect behavior.
6. Exchange event timestamp fields, timezone, precision, and clock semantics.
7. Public access requirements, API key requirements, IP restrictions, rate/connection limits, and backoff guidance.
8. Market discovery endpoint and instrument status/filters: base/quote, tick size, quantity step, minimum quantity/notional, trading status.
9. Written permission/terms for automated read-only collection and displaying/redistributing market data in DigiArz, including attribution requirements.
10. A sanitized sample snapshot and at least two consecutive stream updates, plus a support contact for schema changes.

Please identify the canonical documentation URL and its last-updated date. We do not need trading credentials or order-placement access.

## Provider-specific clarification

### Kifpool (کیف پول من)
The reviewed quickstart demonstrates a public ticker request, while the documentation landing page advertises an Order Book WebSocket category. Please provide the exact order-book topic/URL, subscription payload, snapshot/delta semantics, and a sanitized example demonstrating sequence and timestamps. Also confirm current public rate and WebSocket connection limits.

### Bit24
A third-party SDK references a candidate order-book route, but we have not treated it as authoritative. Please confirm whether an official public order-book endpoint exists, its canonical host/path and schema, and whether API-key authentication is required for read-only depth. Please provide official documentation rather than relying on third-party SDK behavior.

### Tabdeal (تبدیل)
The official Python SDK contains a REST depth method and a WebSocket depth subscription helper. Please confirm the current supported endpoint and response schema, whether the stream is snapshot or delta, how REST snapshot and WebSocket updates are synchronized, and the exact sequence/timestamp/reconnect guarantees. Please also confirm current limits and data-use terms.

## Internal acceptance rule

- No response or incomplete evidence: keep provider status HOLD.
- Official endpoint/schema but missing sequence/snapshot continuity: documentation-only; no live depth adapter.
- Complete official evidence and data-use permission: propose a separate fixture-backed adapter plan for review.
- Live integration, credentials, worker/cron, Production, pair activation, and order execution each require separate scope and approvals.

## Safeguards

No provider endpoint was called while preparing this document. Do not send API keys, passwords, private account data, or trading credentials in response to this inquiry. DigiArz does not require order-placement permission for this discovery phase.
