# DigiArz — Day 13 server idempotency protocol design

Date: 2026-12-04  
Status: design proposal only; not an implementation or deployment authorization  
Branch: `port/canonical-pair-mainline-2026-12-04`

## Purpose

Define the minimum server-side replay protocol shared by Market, Limit, Conditional Exit, Stop-Limit buy and Stop-Limit sell placement RPCs. The browser adapter already requires a UUID request key for all five paths. The current draft SQL does not implement these write RPCs, so this document specifies acceptance behavior without inventing their execution or accounting policies.

## Required invariants

1. **Owner scope:** the effective identity is `(auth.uid(), idempotency_key)`. Never trust a client-supplied owner ID. The same UUID may be used independently by different owners.
2. **One logical request:** at most one order intent and one set of associated reservation/ledger effects may commit for an owner/key pair.
3. **Replay:** same owner, same key and identical canonical request returns the original stable result. It must not create another order, reservation, ledger entry, trade or conditional child.
4. **Conflict:** same owner/key with a different canonical request returns a stable idempotency-conflict error and leaves the original request unchanged.
5. **Concurrency:** concurrent identical requests serialize to one committed logical result. Concurrent conflicting requests allow at most one payload to win; all others fail closed.
6. **Atomicity:** request identity, order intent, reservation, ledger effects and replay result commit or roll back together. No committed key may point to a partially created order.
7. **Retry after rollback:** a transaction that fully rolls back leaves no durable key claim or financial side effect; a later valid retry can create the request once.
8. **Child idempotency:** a conditional trigger or Stop-Limit trigger must have a stable parent/trigger identity so duplicate worker delivery cannot create multiple children or repeat ledger effects.
9. **Isolation:** every replay lookup and returned order/result is owner-scoped; cross-owner key reuse cannot reveal another owner's existence or data.

## Proposed transaction protocol (pseudocode, not SQL)

Within each placement RPC transaction:

1. Derive owner from `auth.uid()`; reject unauthenticated calls.
2. Validate the order-type-specific input and construct a typed canonical request representation.
3. Atomically claim or locate the unique owner/key row. A conflicting concurrent insert must wait for the winning transaction's outcome; do not use a check-then-insert sequence without a database uniqueness/locking boundary.
4. If the key already exists, compare the stored canonical request with the incoming canonical request:
   - equal and committed: return the original stable result;
   - unequal: return idempotency conflict without changing the original row;
   - no durable committed request after a prior rollback: proceed as a new request.
5. For a first request, create the logical order intent and all permitted associated records in the same transaction. Persist stable result identifiers before commit.
6. Commit once. Any validation, reservation, ledger or insert failure rolls back the key claim and every dependent write.

The final SQL must prove this protocol under independent database sessions, not merely through mocked RPC tests.

## Canonical request representation — unresolved design gate

The representation must include every field that changes order meaning:
- RPC/order kind and canonical pair identity;
- side and order type;
- quantity and quote/base denomination;
- limit price, trigger price and conditional parameters where applicable;
- time-in-force and other execution-affecting options, if supported.

The implementation must define exact decimal handling before hashing or equality comparison. Monetary values must remain decimal strings/typed PostgreSQL `numeric`, never JavaScript/JSON floating-point numbers. Do not silently round, strip meaningful precision, or treat different textual inputs as equivalent until the owner-approved numeric equivalence rule is documented. Store the canonical request (or an equivalently collision-safe representation) as well as any digest used for indexing; a digest alone must not be the only conflict check.

The protocol must also define which non-semantic metadata is excluded (for example client display labels) so harmless telemetry does not cause a conflict. This exclusion list must be explicit and tested.

## Stable response contract — unresolved design gate

For a successful first call and a replay, return the same logical order identifier and stable result shape. Define whether mutable lifecycle fields are read fresh or whether the original acceptance response is replayed; do not mix these behaviors implicitly. Conflict, validation, insufficient-funds, stale-quote and retryable internal errors need documented stable codes and retry guidance before RPC implementation.

## Required disposable PostgreSQL 17 tests

- first call creates exactly one request/order and expected dependent rows;
- same-payload retry returns same logical order and changes no row counts or ledger totals;
- changed pair, side, type, quantity, price, trigger or execution option conflicts;
- same key across two owners remains isolated;
- two-session identical-key race produces one order/reservation/ledger effect;
- two-session different-payload race produces one winner and one conflict;
- forced failure after key claim rolls back all rows and allows one clean retry;
- duplicate conditional/Stop-Limit worker delivery creates at most one child and one set of ledger effects;
- replay after partial fill or cancellation does not recreate or reset lifecycle state;
- unauthorized owner cannot replay, inspect or cancel another owner's request.

## Explicit non-goals and blockers

This design does not select Market immediate execution versus pending handoff, quote age/slippage limits, buy/sell reservation formulas, fee buffers, settlement rounding, or legacy 8-place USDT compatibility. Those remain product/accounting decisions and must be approved separately. This design does not implement any write/cancel RPC, schema migration, grant, RLS change, worker, Cron, UI activation or Production operation.

## Exit criteria

Do not implement the write RPCs until:
- the owner approves canonical decimal equivalence and stable response semantics;
- execution, quote/slippage, reservation, fee and settlement policies are explicitly specified;
- all tests above pass in disposable PostgreSQL 17;
- the full ledger-conservation, rollback, lifecycle, RLS and grant reviews pass;
- PR #77 remains Draft until a separate explicit authorization is given for any promotion.
