# Provider Market Ingestion Trust Contract — 2026-12-09

Status: design proposal only. No provider is connected, no credential is requested, and no production role, endpoint, worker, cron, schema, or permission is changed by this document.

## Purpose and trust boundary

Define the minimum evidence required before exchange market data can be considered by the private market-depth evaluator. Receiving JSON from an exchange is not proof that the data is authentic, current, correctly mapped, or executable. The existing public Market intake remains fail-closed.

The ingestion service is a data collector, not an order service. It must never create orders, reservations, ledger entries, fills, settlements, or user-facing tradability claims.

## Proposed trust pipeline

1. **Provider registry (owner-controlled):** explicit provider key, approved API origin and TLS policy, documented public market-data endpoint, allowed quote assets, documented timestamp/sequence semantics, rate limits, and a reviewed operational contact/reference. Unknown hosts, redirects to unapproved origins, private/local IP targets, and arbitrary user-supplied URLs are rejected.
2. **Transport:** HTTPS with certificate validation; redirect policy must not permit origin changes. Use read-only public market-data endpoints wherever possible. If a provider requires a credential, it must be read-only, scoped to market data, stored only in server-side secret storage, never sent to browsers/logs, and enabled only after explicit approval. No credential is assumed available.
3. **Raw evidence capture:** preserve provider key, exact approved endpoint identifier (not arbitrary URL), request parameters, HTTP status, response receipt time from the server clock, provider timestamp/sequence when supplied, response body hash (SHA-256), parser version, and a bounded sanitized response excerpt or protected raw payload reference. Do not log secrets or personal data.
4. **Authenticity classification:** record whether the provider response is cryptographically signed and whether signature verification passed, if the provider documents such a mechanism. TLS transport alone must be labelled transport-authenticated, not provider-signed. Never fabricate signature evidence for unsigned public endpoints. A signature failure is a hard reject.
5. **Normalization:** parse only documented schemas; reject malformed numbers, zero/negative price or quantity, duplicate/out-of-order levels, unsupported precision, unexpected quote asset, missing market ID, crossed/locked books, and payloads exceeding configured size/depth limits. Preserve original decimal strings; do not round through binary floating point.
6. **Identity crosswalk:** require a separately reviewed, immutable mapping from exact provider market ID + provider asset ID + quote asset to canonical pair and verified provider-asset mapping. Symbol similarity or ticker text is insufficient. New or changed markets enter quarantine and cannot be auto-promoted.
7. **Freshness and replay:** use server receipt time plus provider timestamp/sequence. Reject future provider timestamps, stale observations (>30 seconds at evaluation), duplicate sequence/hash replay, sequence regression, and unexplained timestamp regressions. Provider-specific timestamp semantics must be documented before activation. A provider with no trustworthy timestamp/sequence requires an explicitly reviewed fallback policy; it is not silently treated as fresh.
8. **Private persistence:** ingestion identity may append raw observations and normalized snapshots only. It must not update/delete evidence, alter crosswalk review, approve low-depth classification, enable pairs, or execute trading RPCs. Separate reviewer/owner identities approve market crosswalks and low-depth source/threshold records.
9. **Evaluation:** the private evaluator independently rechecks snapshot freshness, pair/mapping/crosswalk status, book integrity, depth, and reviewed low-depth classification. It returns policy evidence only. Public Market intake stays disabled until all separate trading-policy decisions are approved and server-side order/ledger tests exist.

## Required per-observation envelope

- provider key and approved endpoint identifier;
- exact provider market ID, provider asset ID, quote asset;
- canonical pair ID and verified asset-mapping ID, once crosswalk-approved;
- provider timestamp and sequence/cursor, when documented;
- server received-at timestamp;
- HTTP status and content type;
- SHA-256 of exact response bytes;
- parser/schema version;
- signature algorithm/key ID/verification result only when provider documentation supports signatures;
- normalized bid/ask decimal strings and level indices;
- validation outcome and machine-readable rejection reason;
- immutable reference to raw evidence, with retention/access policy.

## Mandatory rejection and quarantine rules

Hard reject: TLS/certificate failure; unapproved origin or redirect; signature failure where signatures are required; malformed or oversized response; invalid decimal/precision; missing market identity; unknown/disabled crosswalk; future or stale timestamp; replay/sequence regression; crossed/locked or unsorted book; insufficient depth; missing/expired low-depth review; any identity mismatch.

Quarantine (not tradable): new provider market; changed market metadata; parser version change; provider schema drift; undocumented timestamp behavior; unreviewed low-depth classification; source outage/recovery with discontinuous sequence; unexplained price/quantity discontinuity. Quarantine must not automatically clear based only on subsequent successful HTTP responses.

## Least-privilege role proposal (not implemented)

- `market_ingest`: append-only INSERT on raw observation/snapshot/level staging tables; no SELECT of secrets, no UPDATE/DELETE/TRUNCATE, no DDL, no crosswalk/review writes, no trading RPC execute.
- `market_reviewer`: explicitly scoped review actions for market crosswalk and low-depth classification, with reviewer identity and audit trail; cannot ingest secrets or execute orders.
- `market_evaluator`: read-only access to approved evidence and execute only the private evaluation function; no order/ledger writes.
- owner/migration role: schema and provider registry administration, used manually under change control.

Actual PostgreSQL role names, grants, RLS, secret storage, and operational identities require a separate threat-model review and explicit approval before implementation.

## Activation checklist per provider

- [ ] Public API documentation and exact endpoint reviewed.
- [ ] Legal/terms and rate-limit compatibility checked.
- [ ] TLS, redirect, DNS/IP egress, timeout, response-size, and retry policy reviewed.
- [ ] Provider timestamp/sequence semantics demonstrated with captured examples.
- [ ] Signature support and verification requirements documented; unsigned sources labelled honestly.
- [ ] Exact provider market-ID crosswalk independently reviewed.
- [ ] Parser contract and schema-drift tests pass on sanitized fixtures.
- [ ] Replay, stale/future timestamp, duplicate, malformed, crossed-book, and outage tests pass.
- [ ] Append-only ingestion role and separation-of-duties tests pass in disposable PostgreSQL.
- [ ] No secrets in browser bundles, logs, artifacts, or client-readable tables.
- [ ] Operational monitoring, quarantine review, retention, incident response, and kill switch documented.
- [ ] Owner explicitly approves the provider and any required credential/permission/cost.

## Not solved by this contract

This proposal does not choose providers, approve any exchange, prove any live feed, supply credentials, set paid infrastructure, implement a worker/cron, set production grants, or settle fee/reservation/rounding/partial-fill/retry policies. No live market can be marked tradable on the basis of this document alone.

## Next safe implementation gate

After review, build a provider-neutral parser and deterministic fixture suite using sanitized synthetic payloads only. Then rehearse append-only role permissions in disposable PostgreSQL. Do not connect real endpoints or secrets until each provider has been individually approved.

## Synthetic parser implementation (branch-only)

A provider-neutral, pure parser now exists at `src/provider-market-ingestion-contract.js`, with synthetic tests at `tests/provider-market-ingestion-contract.test.js`. It performs no network requests and reads no credentials. It validates exact provider/endpoint/origin allowlisting, HTTPS/TLS status supplied by the caller, redirect rejection, HTTP/content-type/body-size limits, JSON shape, exact market and quote identity, provider timestamp/sequence, stale/future data, replay/regression inputs, optional required-signature evidence, bounded levels, positive decimal strings, exact decimal ordering, and crossed/locked books. It emits a body SHA-256 and explicitly labels unsigned data as `tls_transport_only`; output status is only `accepted_for_private_ingestion_review`.

The adapter workflow now runs this test file. The parser is not a network client, does not verify TLS or provider signatures itself, does not persist data, does not manage durable replay state, and does not approve market mappings. Those duties must be implemented in a separately reviewed server-side service after provider-by-provider approval. The parser's caller-supplied transport/signature flags are testable inputs, not cryptographic proof.

The first CI attempt caught an over-escaped regular-expression literal in the parser's content-type/decimal validators (syntax error before test execution). The regex literals were corrected; that failed run is not counted as a pass. The corrected parser revision passed the adapter workflow.

## Verified synthetic CI

On parser revision `97a4055c148a95143c5057ae42ac084de5ee17a2`:
- [Canonical pair adapter tests](https://github.com/shahram-adim/DigiArz/actions/runs/48325872346): success. 8 RPC contract tests, 10 market-depth policy tests, and 9 provider-ingestion contract tests all passed.
- [PostgreSQL 17 disposable rehearsal](https://github.com/shahram-adim/DigiArz/actions/runs/48325872377): success, including the canonical schema/RPC rehearsal and concurrent duplicate Limit idempotency check.

These runs verify only deterministic synthetic fixtures. They do not prove a real exchange endpoint, TLS session, signature, sequence semantics, production role, or live ingestion pipeline.
