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
The provider's own homepage links to developer API documentation at https://api.kifpool.app/reference and to its official support center at https://kifpool.me/support. The support center explicitly provides 24/7 online chat and ticketing, plus telephone 021-91098404 (daily 08:00–22:00). Submit the technical evidence request through the official support chat/ticket and ask for API/market-data engineering escalation. The API reference is currently visible as a documentation portal, but its schema content was not extractable in this review; do not infer endpoint behavior from its title alone.

### Bit24
The provider's own homepage links to API management at https://bit24.cash/dashboard/api-management/ and its help center at https://bit24.cash/faq/. Its official contact information is published on that help center: Support@bit24.cash and 021-91070394. Send the inquiry to the published support email or official support channel and request routing to API/market-data engineering. API management appears to be account-gated; do not create credentials or grant permissions for this discovery phase.

### Tabdeal (تبدیل)
The provider's official contact page is https://tabdeal.org/contact-us and publishes info@tabdeal.org, telephone 021-91004409 (business days 09:00–19:00), and 24/7 online chat. Send the inquiry to the published email or official chat and request routing to API/market-data engineering. The official SDK contains REST depth and WebSocket depth helper methods, but exact snapshot/delta synchronization and sequence guarantees still require provider confirmation.

## Contact and escalation tracking (2026-12-09)

These are verified provider-owned public contact routes, not verified engineering contacts:

- **Kifpool:** https://kifpool.me/support — 24/7 online chat and ticket; telephone 021-91098404, daily 08:00–22:00. Official developer documentation: https://api.kifpool.app/reference.
- **Bit24:** Support@bit24.cash; telephone 021-91070394; official help center: https://bit24.cash/faq/; API management: https://bit24.cash/dashboard/api-management/.
- **Tabdeal:** info@tabdeal.org; telephone 021-91004409 on business days 09:00–19:00; 24/7 online chat; official contact page: https://tabdeal.org/contact-us.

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

No provider API endpoint was called while preparing this document. Do not send API keys, passwords, private account data, or trading credentials in response to this inquiry. DigiArz does not require order-placement permission for this discovery phase.
