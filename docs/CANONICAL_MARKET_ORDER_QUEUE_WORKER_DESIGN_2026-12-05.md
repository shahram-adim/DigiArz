# Canonical Market Order Queue / Worker Design
Date: 2026-12-05
Status: owner-approved architecture; draft-only Market intake RPC prototype and disposable CI rehearsal in progress. No runtime activation or deployment authorization.

## Decision
Use a transactional order-intake plus durable outbox/queue and an independently operated worker. The browser never executes a market order and never writes balances, reservations, trades, or ledger rows directly. A successful intake response means only that the request was durably accepted, not that it was filled.

This decision is scoped to the isolated canonical demo path. It does not authorize Production changes, worker/Cron deployment, live UI activation, or changes to the existing order engine.

## Owner-approved Market intake policy — prototype boundary

The project owner approved the server-side intake + durable outbox approach. The first implementation slice is deliberately limited to accepting a demo Market request and reserving funds; it does not match orders or create fills.

- The intake RPC derives ownership from `auth.uid()`; it accepts only canonical `pair_id`, side, decimal-string base amount, and UUID idempotency key.
- The latest server-observed quote must be no older than 60 seconds and no more than 5 seconds in the future. Missing, stale, future-dated, disabled-pair, malformed, or insufficient-funds requests fail atomically.
- Buy requests reserve quote notional plus a **provisional 100 bps buffer**; sell requests reserve the exact base quantity. The 100 bps value is a prototype default, not a final market-risk parameter, and must be confirmed before any worker implementation or live activation.
- One transaction writes the pending order, reservation, append-only reserve ledger entry, and one outbox event. Same-owner/same-payload retries replay the original order; changed-payload retries conflict.
- A successful response means `pending` / accepted only. It never means filled. The worker must re-check current quote freshness and enforce an approved slippage bound against executable order-book depth before any fill.
- This slice does not implement order-book depth ingestion, fill/fee settlement, cancellation, worker credentials, worker execution, Cron, or any Production behavior.


## Request lifecycle
1. The authenticated caller submits `pair_id`, side, positive decimal-string amount, and a client-generated UUID idempotency key.
2. A single database transaction derives owner identity from `auth.uid()`; validates the enabled pair, order bounds, demo-account state, and a sufficiently fresh quote; and checks the owner-scoped idempotency key.
3. For a new request, the transaction inserts the pending order, reserves the required quote/base funds, appends the reserve ledger entry, and inserts one outbox job. These writes commit or roll back together.
4. The RPC returns the canonical order UUID and state `pending`. Same owner + same key + same normalized payload replays the original response. Same owner + same key + different payload returns a conflict. Another owner cannot discover or replay the first owner's request.
5. A worker claims due jobs with a short lease using `FOR UPDATE SKIP LOCKED`, assigns a fresh opaque `lease_token`, increments an attempt counter, and commits the claim before processing. Expired leases are reclaimable only by replacing the token; completion/retry must match the current token so a stale worker cannot finalize a reclaimed job.
6. The worker re-reads the order, current reservation, pair enablement, and latest quote. It rejects stale/missing quotes and applies configured demo slippage/price bounds. It must not infer a price from a ticker supplied by the browser.
7. Fill, fee, trade, balance mutation, reservation consumption/release, ledger entries, order state, and outbox completion are committed in one database transaction with owner/order-scoped locks and unique idempotency constraints.
8. Retryable failures return the job to a delayed retry state. Permanent validation failures reject the order and release the unconsumed reservation atomically. Exhausted retries enter a visible dead-letter state and require explicit operator review; they are never silently discarded.

## Invariants
- At most one durable intake result per (owner, idempotency key).
- At most one fill/ledger effect per worker event key; worker delivery is at-least-once, effects are idempotent.
- No fill without an active reservation and a fresh server-observed quote.
- `balance = available + outstanding reservations` within exact numeric precision; no floating-point arithmetic.
- Every balance mutation has a matching append-only ledger record in the same transaction.
- Cancellation and worker execution serialize on the same order lock; exactly one terminal outcome wins.
- Owner identity comes only from authenticated server context, never a caller-supplied user ID.
- Browser receives `pending` until the worker transaction commits a fill/reject result; UI must poll/subscribe to canonical order state.
- The worker has no authority to alter auth, RLS, ACL, pair activation policy, or unrelated orders.

## Failure and concurrency handling
- Duplicate intake: replay or payload conflict, never duplicate reserve/outbox rows.
- Duplicate worker delivery: unique event key plus locked order state makes it a no-op after first commit.
- Worker crash after claim: lease expiry permits safe retry; a reclaimed job receives a new token, fencing off the previous worker.
- Worker crash during fill: transaction rollback leaves order and accounting unchanged.
- Cancellation race: order row lock arbitrates; cancellation releases reservation only if no fill transaction has won.
- Quote expires while queued: reject or requeue for a fresh quote according to a bounded policy; never fill using stale data.
- Database unavailable: leave durable job pending; do not acknowledge a fill.
- Poison job: bounded retries then dead-letter with diagnostics; no infinite hot loop.

## Required RPC / schema surface before implementation
- `place_canonical_market_order(..., p_idempotency_key uuid)`: authenticated, owner-scoped, transactional intake only.
- `get_my_canonical_order(p_order_id uuid)`: owner-scoped status read.
- `cancel_canonical_market_order(p_order_id uuid)`: serialized cancellation and reservation release.
- Durable outbox/queue table with unique order/event key, attempts, available_at, opaque `lease_token`, `lease_until`, completed_at, and bounded error metadata. Claim, renewal, retry, and completion operations must fence on the current token.
- Worker-only database role with least privilege; no browser exposure and no service-role secret in client code.
- Quote source contract specifying provider, observed_at, freshness threshold, and bounded demo slippage policy.
- Ledger and balance mutation contract shared by all order types; no market-only parallel accounting path.

## Acceptance tests (disposable PostgreSQL only)
1. Same-owner/same-key/same-payload concurrent intake creates exactly one order, reservation, ledger reserve, and outbox job; both callers receive the same order UUID.
2. Same-owner/same-key/different-payload returns conflict and preserves the original request.
3. Cross-owner key reuse cannot read or replay another owner's order.
4. Concurrent duplicate worker delivery creates exactly one trade, fee, ledger effect, and balance mutation.
5. Worker crash before commit leaves no partial accounting; retry succeeds once.
6. Worker crash after claim is recovered after lease expiry; the stale lease token cannot complete the reclaimed job.
7. Stale quote, disabled pair, insufficient funds, and invalid amount reject without a fill and release any reservation atomically.
8. Cancel-vs-fill race has exactly one terminal winner and conserved balances.
9. Partial fill consumes only the filled portion; remainder stays reserved until later fill/cancel.
10. Dead-letter transition is bounded, observable, and does not mutate balances.

## Explicit non-goals / safety gate
- No SQL migration or Production execution.
- No deployed worker, Cron, Edge Function, or service-role credential.
- No modification to the existing limit-order engine or any existing Cron/Worker.
- No pair activation, browser/UI cutover, or enabling the dormant adapter.
- No live-money execution; this remains demo-only.
- No merge or publish. PR remains Draft until implementation, disposable-DB rehearsals, independent review, and explicit owner approval are complete.


## Focused SQL prototype audit — 2026-12-05

Scope reviewed: `supabase/drafts/2026-12-04_canonical_pair_rpc_prototype.sql`,
`supabase/drafts/2026-12-04_canonical_pair_schema_prototype.sql`, and
`supabase/tests/canonical_market_order_intake_rpc.sql`. This is a source review,
not an independent database/security sign-off. No SQL or Production object was changed.

### Findings / blockers

1. **Quote freshness after waiting for the funds lock — verified in disposable CI.**
   The prototype locks the owner's USDT wallet (buy) or canonical base-asset
   balance (sell) before selecting and validating the final quote. The focused
   two-session regression deliberately holds the wallet lock while the quote ages
   past the allowed window, then verifies that intake rejects it and leaves zero
   order, reservation, ledger, or outbox rows. This ran successfully in Exact Decimal
   workflow run [47490134471](https://github.com/shahram-adim/DigiArz/actions/runs/47490134471),
   step "Verify Market quote freshness after wallet-lock wait in disposable PostgreSQL 17".
   This closes the focused stale-quote-after-lock-wait test gap for the current prototype;
   it is not a worker execution test or Production certification.

2. **Buy reservation rounding — quantum boundary rehearsal passed; policy remains provisional.**
   The prototype rounds buffered notional upward to the schema's `1e-24 USDT`
   storage quantum. The dedicated disposable PostgreSQL test
   `supabase/tests/canonical_market_reservation_quantum.sql` passed in Exact Decimal
   workflow run [47490134471](https://github.com/shahram-adim/DigiArz/actions/runs/47490134471),
   step "Verify canonical Market reservation ceiling at 1e-24 in disposable PostgreSQL 17".
   This verifies the current prototype's conservative representable-quantum behavior.
   It does not approve the provisional 100 bps buffer as final product/risk policy;
   that parameter still requires owner confirmation before worker implementation or
   live activation.

3. **Reservation serialization across order paths remains unproven (medium / blocker).**
   The prototype serializes Market buys on the owner's shared USDT wallet and sells
   on the owner/base-asset balance row before aggregating outstanding reservations.
   This is sound only if every future writer (Limit, conditional/TP/SL, Stop-Limit,
   cancellation, adjustment) follows a compatible lock order and updates reservation
   lifecycle under those same account/asset locks. Current Market and Stop-Limit
   tests do not establish the cross-RPC invariant. Publish one shared lock-order
   contract and add mixed-path two-session races (Market-vs-Limit, Market-vs-cancel,
   and conditional/Stop-Limit reserve-vs-reserve) with conservation assertions.

### Verified strengths in the reviewed slice

- Owner identity is derived from `auth.uid()`; caller-supplied owner IDs are absent.
- Owner-scoped idempotency is backed by the schema's unique `(user_id,idempotency_key)`
  constraint, with a two-session same-key race rehearsal.
- Pair and exact provider mapping rows are held stable with share locks during intake.
- The schema prototype enforces positive balances/amounts, reservation arithmetic,
  owner-linked foreign keys, and append-only ledger guards.
- The intake transaction groups pending order, reservation, reserve ledger entry,
  and outbox insertion; the test verifies the one-of-each outcome.

### Gate

Findings 1 and 2 are now covered by focused disposable PostgreSQL CI regressions
on the verified PR head; they do not authorize worker execution or settle the
provisional 100 bps product/risk parameter. Finding 3 remains open: define and test
one shared account/asset lock order across Market-vs-Limit, Market-vs-cancel, and
conditional/Stop-Limit reservation paths, with balance/reservation conservation
assertions. Do not implement the worker or activate the adapter until that shared
lock contract is validated, the 100 bps policy is explicitly confirmed, and
independent accounting/security review is complete. Existing order engine, Cron,
Auth, RLS/ACL, Production, and deployment remain out of scope.


## Follow-up CI evidence — 2026-12-05

The current PR head `2c604d0a26a98c95560b9df0143c0b7fa85d464b` completed both focused workflows successfully:

- Exact Decimal workflow [47490518582](https://github.com/shahram-adim/DigiArz/actions/runs/47490518582): success. Its disposable PostgreSQL stages include two-session Limit worker/cancel, TP-SL conditional execution/cancel, Stop-Limit child execution/cancel, and trigger-vs-cancel using captured Production function definitions; it also passes the captured Production Stop-Limit invalid-reservation retry regression, canonical Market schema/RLS rehearsal, Market idempotency race, stale-quote-after-wallet-lock test, and reservation quantum test. These are isolated rehearsals; candidate-based tests and captured-function fixtures are not a complete authoritative Production schema replay.
- Lock Scope workflow [47490518490](https://github.com/shahram-adim/DigiArz/actions/runs/47490518490): success. The parent-only versus parent-plus-child row-lock rehearsal passed in disposable PostgreSQL.

The passing two-session lifecycle tests strengthen evidence for their specific paths, but they do **not** close the cross-RPC shared account/asset reservation serialization gate. In particular, Market-vs-Limit, Market-vs-cancel, and mixed conditional/Stop-Limit reserve-vs-reserve interleavings still need source-faithful tests against a complete authoritative schema, with conservation assertions. The separate worker/deactivation lock-cycle detector is a synthetic lock-inversion rehearsal, not proof that the actual Production RPC set is free of the race.

No Production SQL, schema, Auth/RLS/ACL, Cron, worker, or order-engine changes were made. PR remains Draft and unmerged. The provisional 100 bps Market buffer and independent accounting/security review remain release gates.


## Cross-ledger serialization audit — 2026-12-05

A source-level comparison of the current draft schema and intake RPC identifies a prerequisite that must be resolved before writing a meaningful Market-vs-Limit concurrency test:

- The canonical prototype creates its own `canonical_demo_wallets`, `canonical_asset_balances`, `canonical_demo_orders`, and `canonical_order_reservations`. Its Market intake locks the canonical wallet row for buys or canonical base-balance row for sells before calculating canonical reservations.
- The schema file explicitly defines no RPCs, workers, migrations, triggers, or order-engine hooks. The inspected canonical RPC prototype currently defines wallet summary and Market intake; it does not yet provide canonical Limit placement, cancellation, TP/SL, or Stop-Limit write paths.
- Existing Limit/conditional/Stop-Limit lifecycle tests exercise the legacy `orders` / `order_reservations` family and its existing wallet/balance paths. They do not prove mutual exclusion with the separate `canonical_demo_*` ledger.

Therefore a synthetic Market-vs-Limit test that writes one row in each ledger would not test shared-funds safety; it could pass while the two paths still spend independently maintained balances. Do not claim a cross-RPC shared lock contract exists, and do not implement a worker that treats the two ledgers as one balance source.

**Required architectural gate:** decide and owner-review one authoritative demo balance/reservation ledger for both canonical Market and all other order types, then implement the remaining canonical write/cancel RPCs against that same ledger (or explicitly define a safe, atomic bridge). Only after that, add two-session mixed-path tests that contend on the exact same owner/asset lock rows and assert total available + reserved + consumed/released conservation. This gate is independent of the passing legacy lifecycle races and the canonical Market intake-only tests.

No existing order engine or legacy ledger was modified. No bridge, data migration, Production write, worker, Cron, or adapter activation was attempted. The 100 bps buffer remains provisional and independent accounting/security review remains required.
