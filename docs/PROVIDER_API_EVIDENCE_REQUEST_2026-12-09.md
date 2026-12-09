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

## Contact and escalation tracking (2026-12-09)

- **Bit24:** its public Telegram channel identifies itself as Bit24 and publishes support telephone **021-91070394**. This is a verified public support route, not a verified technical/API contact. Ask support to route the inquiry to the market-data/API engineering team. The email address Support@bit24.cash appears in third-party exchange directories only in this review and is **not independently verified against an official Bit24 contact page**; do not treat it as confirmed until Bit24 validates it.
- **Kifpool:** no provider-owned technical/API email or direct engineering contact was verified in this review. Use only the contact route linked from the provider's own website/docs and request escalation to API/market-data engineering; record the exact official URL before sending.
- **Tabdeal:** the official SDK points to provider documentation, but no provider-owned technical/API email or direct engineering contact was verified in this review. Use only the contact route linked from the provider's own website/docs; record the exact official URL before sending.

### Follow-up schedule
1. After sending through a verified provider channel, record the sent date, channel, ticket/reference number, and exact request version.
2. If there is no acknowledgement after **3 business days**, send one concise follow-up in the same official thread/channel.
3. If there is still no substantive response after a further **5 business days**, escalate once through another provider-owned support channel and request a technical owner.
4. If the provider does not respond or cannot supply the evidence, mark it **NO RESPONSE / HOLD** and proceed with other providers that can meet the same acceptance criteria. Do not infer permission, invent endpoints, scrape undocumented interfaces, or activate unverified pairs.
5. A support acknowledgement is not technical approval. Only provider-authoritative evidence and explicit data-use permission can move a provider to technical review.

## Internal acceptance rule

- No response or incomplete evidence: keep provider status HOLD.
- Official endpoint/schema but missing sequence/snapshot continuity: documentation-only; no live depth adapter.
- Complete official evidence and data-use permission: propose a separate fixture-backed adapter plan for review.
- Live integration, credentials, worker/cron, Production, pair activation, and order execution each require separate scope and approvals.

## Safeguards

No provider endpoint was called while preparing this document. Do not send API keys, passwords, private account data, or trading credentials in response to this inquiry. DigiArz does not require order-placement permission for this discovery phase.
