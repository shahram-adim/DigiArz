# Canonical Market worker — Day 13 acceptance contract (policy-neutral)

Date: 2026-12-08
Status: design/test contract only; not executable worker code
Scope: PR #77 draft branch; disposable PostgreSQL rehearsals only

## Purpose and hard boundary

Define the minimum acceptance contract for a future isolated worker that consumes canonical Market outbox events. This document deliberately does not choose product/accounting policy. It must not be interpreted as approval to deploy, activate pairs, or execute orders.

The worker must not be implemented past its policy-validation boundary until the owner has explicitly approved the required policy values listed below. No implicit defaults, environment fallbacks, or silent reuse of the prototype's 100 bps buffer are allowed.

## Required explicit policy inputs

A worker invocation/configuration must receive and validate all of the following from a versioned, owner-approved policy record:

1. Maximum quote age and the authoritative timestamp field.
2. Maximum permitted buy and sell price impact/slippage, expressed in an unambiguous unit.
3. Fee rate and fee asset for each side/order type.
4. Settlement quantum/scale for quote and base assets, including rounding mode.
5. Reservation model: worst-case quote amount for BUY and base amount for SELL; exact fee/buffer inclusion.
6. Partial-fill policy: minimum executable quantity/notional, per-fill rounding, and when residual reservations are released.
7. Price protection behavior if depth is insufficient or the depth-walked VWAP exceeds the approved bound.
8. Policy version and effective-time semantics.

Reject missing, malformed, expired, unsupported, or internally inconsistent policy configuration. Do not invent defaults. The prototype's 100 bps value and legacy 8-place behavior are test fixtures/history only, not approved defaults.

## Quote/depth acceptance

For each outbox event, the worker must:
- Resolve the exact canonical pair and verified provider mapping; reject disabled, ambiguous, or unmapped pairs.
- Load a fresh, two-sided order book from the configured venue/provider and preserve provider timestamp provenance.
- Validate timestamp age against the explicit maximum age; do not substitute ticker timestamps for book timestamps.
- Walk available levels in execution order for the requested side and quantity, computing consumed quantity, gross quote, and VWAP using exact decimal arithmetic.
- Reject insufficient depth without creating a fill or consuming reservation.
- Compare depth-walked execution price/impact against the explicit policy bound; reject if outside the bound.
- Persist the exact quote/book snapshot identity and policy version used for the decision.

## Atomic fill/ledger contract

Each accepted fill must be one atomic transaction covering:
- order row and cumulative filled/remaining quantities;
- one uniquely identified trade/fill row;
- reservation consumed/released amounts;
- wallet/base-asset balance effects;
- balanced ledger entries;
- outbox event state/attempt metadata.

A rollback at any write boundary must leave no partial effects. Reprocessing the same event/fill identity must be idempotent and must not duplicate trades, ledger rows, wallet movements, or reservation consumption.

For each asset and owner, tests must prove conservation across opening balance, reservation, consumed amount, released amount, fills, fees, and closing balance. All displayed and persisted quantities must reconcile at the approved asset quantum.

## Concurrency and lifecycle test matrix

Run only against disposable PostgreSQL fixtures. At minimum, add independent-session tests for:

1. Two workers claim the same outbox event: at most one active claim; no duplicate fill.
2. Two workers race the same order: serialized cumulative fill and reservation consumption.
3. Cancellation races a fill: exactly one valid terminal ordering; no fill after a committed terminal cancellation.
4. Partial fill followed by retry: same fill identity replays; no duplicate accounting.
5. Provider timeout/invalid book/stale timestamp/one-sided book: no fill, no reservation consumption.
6. Insufficient depth and excessive price impact: no fill; reservation remains available or is released only per approved policy.
7. Fee and rounding boundaries: immediately below/on/above each approved asset quantum, including half-way cases.
8. BUY and SELL: gross, fee, net, wallet, base balance, reservation, and ledger all reconcile.
9. Outbox retry/dead-letter: bounded retry behavior, no lost event, no duplicate execution.
10. Owner isolation: no cross-owner order, wallet, reservation, or ledger visibility/effect.
11. Crash injection after each logical write: transaction rollback or safe idempotent replay.
12. Multiple partial fills ending in full fill, policy-rejected remainder, and cancellation: correct terminal state and residual release.

## Required invariants

- No fill quantity exceeds requested remaining quantity or available depth.
- No reservation consumption exceeds the reservation remaining amount.
- No negative available wallet/base balance.
- Each fill identity maps to exactly one trade and one balanced set of ledger effects.
- Aggregate filled quantity equals the sum of unique fills.
- Remaining quantity equals requested quantity minus aggregate filled quantity at the approved precision.
- Consumed plus released reservation never exceeds original reservation.
- Retries and concurrent workers do not change the result after the first committed fill.
- A rejected execution has no trade, fill-ledger, wallet, or reservation-consumption side effect.
- Every execution is traceable to a policy version and immutable book/quote provenance.

## Stop conditions / owner decisions

Stop before executable settlement if any of the following is not explicitly approved:
- quote age limit;
- buy/sell slippage or price-impact limits;
- fee rate and fee asset;
- settlement precision and rounding mode;
- minimum fill size/notional;
- partial-fill residual and cancellation-release rules;
- treatment of provider outages and retry/dead-letter thresholds.

Do not infer these from UI copy, historical worker behavior, the existing Cron, or the temporary 100 bps prototype.

## Implementation order after policy approval

1. Encode the approved policy as a versioned immutable contract and validate it.
2. Implement pure deterministic depth-walk/arithmetic functions with boundary tests.
3. Implement disposable-only worker transaction and outbox claim protocol.
4. Add independent-session race, crash-injection, and ledger-conservation tests.
5. Run full offline CI and inspect artifacts/logs.
6. Perform independent security/accounting review.
7. Stop for separate owner authorization before any Production migration, permission change, worker/Cron deployment, pair activation, merge, or publish.

## Safety record

This document adds no executable code, SQL, schema, migration, permissions, production data changes, deployed worker, Cron change, or order-engine modification. PR #77 must remain Draft and unmerged.

## Outbox-only concurrency rehearsal — completed 2026-12-08

The test-only CI extension runs in the existing PR workflow against a disposable PostgreSQL 17 service after building the canonical schema/RPC fixtures. Exact-head PR CI:

- Workflow: **Exact decimal tests**, run **48042722698**, conclusion **success**.
- Job: **canonical-sell-race**, job **147395916290**, conclusion **success**.
- The previously executed lease/retry/dead-letter SQL rehearsal passed for duplicate event/order prevention, initial lease, expired-lease reclaim with a new token, stale-token fencing, current-token completion, exhausted pending jobs, and no wallet/ledger side effects from dead-letter transition. A follow-up audit found that an expired *final* lease at `attempts = max_attempts` was not covered. The new SQL case now asserts that this exact state transitions to `dead_letter`, clears the lease token/deadline, and rejects stale-token completion; its exact-head CI run is pending (run 48044228582).
- Two independent PostgreSQL sessions raced the same outbox claim; runtime log: PASS: two concurrent sessions produced exactly one durable lease.
- The same job also reran the sell-side Market/Limit/cancel two-session reservation race; runtime log: canonical sell-side Market/Limit/cancel two-session reservation races: PASS.

This exercises queue primitives and intake reservation concurrency only. It is not an implemented canonical worker and does not prove fill settlement, worker-vs-cancellation behavior, or Production readiness. Initial run 48042362653 failed because the disposable fixtures omitted the referenced canonical pair; both fixtures were corrected to seed the deterministic pair before order rows. The exact-head rerun above passed.

## Worker-vs-cancellation remains deliberately blocked

The canonical Market worker does not yet exist in executable code. The only current canonical Market RPC is an intake/reservation/outbox prototype; it does not create fills. Therefore a true worker-vs-cancel race cannot honestly be implemented or tested against this path yet.

Do not create a placeholder worker or reuse the legacy process_limit_orders() worker: that would silently choose accounting/risk policy and conflate separate order engines. Before implementing canonical settlement, the owner must explicitly approve the policy inputs in the first section (quote age/source, buy/sell impact bounds, fees and fee asset, settlement quantum/rounding, reservation buffer, partial-fill/minimum-notional and residual-release rules, insufficient-depth behavior, retry/dead-letter thresholds). The prototype's 100 bps remains unapproved.

Once policy is approved and a real isolated worker exists, add two-session cancellation-vs-fill, worker-claim-vs-reclaim, duplicate-delivery, crash-at-each-write-boundary, and balanced-ledger conservation tests. Until then, keep the adapter dormant, no pair activation, and no Production/Cron/worker changes.


## Expired final-lease regression — exact-head pass 2026-12-08

The follow-up added a final-lease-expiry case for an outbox row already at its retry ceiling (attempts = max_attempts). The first run exposed a delimiter typo in the test block (DO $ / END $;); the test-only correction is commit 07ef9dc73632d31e95e69b02a12fdea95ce836c6.

Exact-head PR workflow verification for that commit:

- Exact decimal tests run 48044502564: completed successfully; job canonical-sell-race (147402041829) passed.
- The expired final lease transitioned to dead_letter; attempt count stayed bounded; lease token and deadline were cleared; stale-token completion was rejected.
- The bounded retry/dead-letter rehearsal passed, including no wallet/ledger side effects.
- Two independent sessions produced exactly one durable outbox lease.
- Sell-side Market/Limit/cancel two-session reservation race passed.
- The companion exact-decimal job also completed successfully.

These are disposable PostgreSQL 17 rehearsals of SQL/test primitives, not execution of a deployed worker. Worker implementation, fill settlement, worker-vs-cancellation behavior, owner-approved risk/accounting policy, and Production readiness remain unproven and blocked. No Production, Cron, order-engine, schema, permission, deployment, or merge action was taken.


## Settlement accounting integrity audit — blocker recorded 2026-12-08

A static review of the current draft schema/RPC prototypes found that the ledger is append-only (row UPDATE/DELETE and TRUNCATE are rejected), and its `order_id,user_id` and `trade_id,user_id` references each enforce owner-scoped foreign keys. However, the schema does not enforce that a ledger row's `trade_id` belongs to the same `order_id` supplied on that ledger row: the two composite foreign keys are independent. It also does not enforce a conservation/reconciliation invariant between trade notional, fee, reservation consumption/release, wallet/base balance movements, and the ledger. The trade table itself constrains positive amount/price/quote_amount and nonnegative fee, but does not assert quote_amount = amount * price or bound fee against notional. These may require carefully designed constraints or an atomic settlement procedure once rounding/fee policy is approved.

This is a demonstrated schema-level completeness gap, not evidence of a current Production exploit: canonical tables/RPCs are draft-only and absent from Production, the adapter remains dormant, and no canonical fill worker exists. Existing CI covers intake reservation and outbox queue primitives, not fills or balanced settlement. Do not paper over this by adding guessed rounding/fee rules. Before any worker implementation, require owner-approved fee asset/rate, settlement quantum/rounding, partial-fill and residual-release rules; then add tests for cross-order trade/ledger linkage rejection, balanced per-asset postings, fee bounds, partial-fill conservation, rollback at every write boundary, and concurrent cancel/fill serialization.

No Production changes, migrations, permissions, Cron, order-engine, worker, deployment, merge, or pair activation were performed.


## Ledger trade/order identity guard added — 2026-12-08

The draft schema now adds a unique key on canonical trades `(id, order_id, user_id)` and a composite ledger foreign key `(trade_id, order_id, user_id)` to that key. A CHECK also requires `order_id` whenever `trade_id` is present, preventing PostgreSQL MATCH SIMPLE null semantics from bypassing the composite relationship. A dedicated catalog-level regression test `supabase/tests/canonical_ledger_trade_order_linkage.sql` is wired into the existing isolated PostgreSQL 17 CI job. The exact-head CI result must pass before this guard is treated as verified.

This closes the cross-order trade/ledger identity gap at schema level. It does not establish accounting conservation, balance/ledger reconciliation, fee bounds, quote multiplication/rounding, partial-fill settlement, or worker/cancel serialization. Those remain blocked on owner-approved fee asset/rate and settlement quantum/rounding policy. Draft-only change; no Production migration or live data change.


### Runtime negative tests added for ledger linkage

Added `supabase/tests/canonical_ledger_trade_order_linkage_runtime.sql`. In an isolated transaction it creates two same-owner orders and one trade attached to order A; it asserts a ledger posting that pairs that trade with order B is rejected by the composite FK, a correctly paired posting is accepted, and a trade-linked posting with NULL order_id is rejected by the CHECK. The transaction rolls back its fixture rows. This runtime test is wired into the existing PostgreSQL 17 CI job alongside the catalog guard test. The first catalog assertion run exposed a test-query normalization mismatch (the schema creation itself succeeded); the assertion was changed to a regex over PostgreSQL's rendered constraint definition, and the runtime behavior test was added. Awaiting a new exact-head CI run; no success claim until its logs pass.


### Exact-head ledger-linkage CI result — PASS

Exact decimal workflow run `48046808014` completed the `canonical-sell-race` job `147409969247` successfully on the PR merge candidate containing the ledger-linkage regression stage. Logs explicitly show:
- `canonical ledger trade/order linkage constraints: PASS`;
- `canonical ledger trade/order mismatch rejection: PASS` (cross-order trade association rejected, matching association accepted, and NULL order_id with trade_id rejected);
- sell-side Market/Limit/cancel two-session reservation races PASS;
- outbox lease/retry/dead-letter rehearsal completed and two concurrent sessions produced exactly one durable lease.

This validates the new schema constraint and negative/positive regression in disposable PostgreSQL 17 only. It does not prove accounting conservation, balance/ledger reconciliation, fee bounds, quote multiplication/rounding, fill settlement, or a canonical worker. PR remains Draft/unmerged; no Production migration or live data change.


## Exact-head broad CI result — 2026-12-08

PR #77 exact-head workflow run `48047411806` completed successfully for both jobs:

- `exact-decimal`: success (job `147412038582`). Disposable PostgreSQL rehearsals passed for schema widening/preflight/lock timeout/atomic rollback; exact-decimal Market and Limit entrypoints; 8-place settlement characterization; per-fill USDT reserve rounding; Limit worker/cancel; TP-SL conditional execution/cancellation; Stop-Limit parent/child and trigger/cancel; canonical schema/RLS and RPC intake; Market idempotency and stale-quote-after-wallet-lock; shared-wallet concurrency; owner-scoped idempotency; provider-native mapping; Toman history writer concurrency; and lock-cycle reproductions.
- `canonical-sell-race`: success (job `147412038946`). Ledger trade/order catalog and runtime constraints, sell-side Market/Limit/cancel races, outbox lease fencing/retry/dead-letter, and exactly-one concurrent lease claim passed.

These are isolated disposable PostgreSQL 17 tests, not Production changes or deployment evidence. The canonical worker remains unimplemented; owner approval is still required for canonical fee, slippage, settlement quantum/rounding, reservation, partial-fill, and depth policies. No pairs are enabled by this result.


## Fill-to-parent side integrity guard — 2026-12-08

A further schema review found that a canonical trade/fill was owner-, pair-, and base-asset-linked to its parent order, but the relational constraint did not require `trade.side = order.side`. Added a unique parent-order key including `side` and a composite FK from `canonical_demo_trades(order_id,user_id,pair_id,base_coingecko_id,side)` to that key. The catalog rehearsal now requires this FK, and the transactionally rolled-back runtime regression attempts a SELL trade against a BUY order and requires PostgreSQL to reject it. This is a policy-neutral identity invariant; it does not define fees, rounding, quantity limits, or settlement accounting.

### Exact-head verification — PASS

Exact decimal workflow run `48048045422` completed successfully for both jobs:
- `exact-decimal` (job `147414215780`): all 42 test stages passed, including the canonical schema/RLS, intake idempotency, exact-decimal settlement characterization, legacy lifecycle race rehearsals, and lock-cycle reproductions.
- `canonical-sell-race` (job `147414215964`): ledger identity catalog/runtime checks, wrong-side fill rejection, sell-side Market/Limit/cancel races, outbox lease/retry/dead-letter checks, and exactly-one concurrent lease claim all passed.

The run validates the fill-to-parent side constraint in disposable PostgreSQL 17 only. It does not establish accounting conservation, approved fee/rounding policy, canonical fill settlement, worker-vs-cancel serialization, or Production readiness. PR #77 remains Draft/unmerged; no Production migration, permission, Cron, worker, order-engine, deployment, or pair activation occurred.


## Trade/fee ledger rows must reference a fill — 2026-12-08

A further policy-neutral integrity gap was identified in the draft ledger: entry_type='trade' or entry_type='fee' could be inserted without a trade_id, leaving those accounting rows detached from any canonical fill. The schema now requires a non-null trade_id for both entry types. This does not prescribe fee amount, fee asset, sign, or rounding; it only requires the trade/fee posting to identify the fill it describes.

Added catalog verification and transactionally rolled-back runtime negative cases for both orphan trade and orphan fee postings. The existing PostgreSQL 17 canonical-sell-race CI job runs these checks alongside the parent-side, owner/order linkage, sell-side concurrency, and outbox tests. Exact-head CI is pending; no pass is claimed yet.

This remains draft-only schema/test work. No Production migration, live data change, worker, Cron, permission change, merge, or deployment.


## Remaining accounting-conservation gate — 2026-12-08

The current draft schema now enforces owner/order/trade identity, parent-side identity, and mandatory fill references for `trade`/`fee` ledger entry types. It still does not prove accounting conservation across a fill and its balance/ledger effects. In particular, the schema does not yet enforce that `quote_amount` equals `amount × price` under a specified settlement quantum, that fee postings match a defined fee asset/rate/rounding rule, or that per-fill reserve consumption and wallet/base-asset movements sum to the corresponding signed ledger postings. The wallet and base-balance tables store nonnegative balances, but there is no aggregate reconciliation constraint connecting them to the append-only ledger.

Do not invent these rules or add guessed arithmetic constraints. Before settlement implementation, the owner must approve: (1) quote settlement quantum and rounding direction, (2) fee asset and fee calculation/rounding, (3) buy/sell debit-credit sign convention, (4) reservation consumption and release allocation across partial fills, and (5) reconciliation/idempotency event identity. Until then, the canonical worker remains unimplemented and dormant. This is a design/acceptance blocker, not evidence of a Production accounting defect; canonical objects are not installed in Production.
