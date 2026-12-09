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
| Kifpool | Official docs landing page describes REST market endpoints and WebSocket Order Book capability; quickstart shows a public ticker endpoint and sample response. | Exact public depth endpoint/schema, snapshot/stream synchronization, sequence semantics, market filters, limits confirmation, and DigiArz data-use permission. | HOLD |
| Bit24 | No authoritative public depth API contract established in the current audit. | Official market discovery and depth contract, timestamps/sequences, limits, filters, and data-use permission. | HOLD |
| Tabdeal | Official Tabdeal-Exchange/tabdeal-python SDK exposes unauthenticated spot depth(symbol, limit) and exchange_info(...) methods; SDK source also exposes future depth and exchange-info methods. | Canonical API base URL/version and exact response schema confirmation from current official docs, stream/snapshot sequencing, timestamps, limits, filters and trading permissions for each market, and DigiArz data-use permission. SDK evidence alone is not enough to enable an adapter. | HOLD |

## Evidence references

- Kifpool docs: https://docs.kifpool.io/
- Kifpool public ticker quickstart: https://docs.kifpool.io/blog/api-quickstart.html
- Tabdeal official SDK README: https://github.com/Tabdeal-Exchange/tabdeal-python
- Tabdeal official SDK spot source: https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/spot.py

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
