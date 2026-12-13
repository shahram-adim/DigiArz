# Venue-to-engine integration readiness — 2026-12-07

## Decision

**NOT READY for live/demo order-engine integration.** PR #82 currently provides read-only venue discovery plus an isolated, exact-decimal execution evaluator. It does not route any DigiArz order through Gate.io or KuCoin.

This report is documentation-only. It does not authorize or perform a migration, RPC replacement, pair activation, Cron change, deployment, merge, or Production write.

## Verified current boundary

- `scripts/kifpool-venue-preflight.mjs` reads public Gate.io and KuCoin market metadata/order books and emits a candidate report.
- `scripts/venue-preflight-adapter.mjs` converts a report row into an isolated venue snapshot.
- `scripts/venue-execution-gate.mjs` checks venue identity, provider-event freshness, market status, bid/ask depth, spread, slippage, min/max rules, and exact increments.
- The evaluator is pure/offline and has no database, network, credential, or order-engine hooks.
- The audited live `execute_demo_trade` and `process_limit_orders` paths still use the scalar `market_prices.price` feed. They do not consume the venue snapshot or the evaluator output.
- Existing `market_prices`, `demo_trading_pairs`, `orders`, and `trades` shapes do not persist enough venue-bound quote/book provenance to prove which venue and snapshot justified a fill.

## Blocking items before any engine integration

1. **Canonical venue mapping:** exact canonical asset/pair to provider market mapping, including chain/contract identity where relevant; reject ambiguous mappings.
2. **Provider execution semantics:** authoritative confirmation of Gate.io quantity/price tick semantics and private order-entry behavior; public metadata alone is insufficient.
3. **Deterministic venue choice:** owner-approved policy for provider availability, fees, quote currency, spread, depth, and tie-breaking. No implicit first-provider or cheapest-price selection.
4. **Order-time snapshot:** obtain a fresh provider event timestamp and full side-specific book at execution; reject stale/future/missing timestamps and identity mismatches.
5. **Atomic financial lifecycle:** validate the selected venue and reserve virtual funds in one transaction boundary; preserve idempotency, partial fills, cancellation, conditional orders, and concurrent reservation invariants.
6. **Fill provenance:** retain provider, exact venue symbol, provider event timestamp, snapshot identifier/hash, applied rules, requested quantity, executed quantity, and exact fill price/fees for every fill.
7. **Offline end-to-end rehearsal:** disposable PostgreSQL fixture must exercise market/limit buy and sell, partial fills across levels, fee/minimum/increment boundaries, insufficient depth, provider failover, duplicate submission, stale snapshots, cancellation races, Stop-Limit parent/child synchronization, and rollback on any failed gate.
8. **Current-source parity:** recapture live Production RPC definitions and catalog metadata read-only before writing any proposal; the existing captured-RPC rehearsal is not a complete clone of current Production.

## Required implementation sequence (no Production changes)

- Stage A — finish deterministic venue selection as a pure module with explicit, test-injected policy; no default policy values.
- Stage B — add an isolated order-intent adapter that accepts only a passing venue snapshot and produces an immutable execution plan; it must not submit orders or access Supabase.
- Stage C — add disposable PostgreSQL integration fixtures proving reserve/fill/release conservation and idempotency using the plan; include buy and sell, market and limit, and conditional-order lifecycle.
- Stage D — perform a read-only schema/RPC parity review and present a separate change proposal. Stop before migrations or engine/Cron changes until the owner explicitly approves them.

## Hard stop conditions

Any missing venue identity, market status, timestamp, depth, rule/increment, policy limit, fee, snapshot provenance, or transactional invariant must reject the order. A preflight pass is never pair-activation approval. No asset/pair is enabled by this report.

## Current PR state

- PR: [#82](https://github.com/shahram-adim/DigiArz/pull/82)
- Branch: `feat/kifpool-venue-readonly-preflight-2026-12-06`
- Reviewed head before this report: `32512e0d3f97bb2df79233a0afb1bbdc281a9793`
- PR was open, Draft, unmerged, and reported mergeable at review time.
- CI for that reviewed head: five workflows succeeded (as last checked).

## Safety record

No Supabase Production writes, RPC invocations, migrations, pair activations, Cron changes, order-engine changes, deployments, or merges were performed for this report.

## Follow-up verification — 2026-12-10

A focused review of the existing disposable PostgreSQL CI harness confirms that several financial-lifecycle items in the earlier checklist are already exercised against captured, Production-shaped RPC definitions. They must not be reimplemented as duplicate tests:

- `production_market_trade_rpc.sh` verifies the captured `execute_demo_trade` function-definition MD5, authentication, fresh server-side scalar price (caller price ignored), market buy and sell settlement, active reservation protection on both sides, inactive-account/disabled-pair/stale-price rejection, and a two-session wallet race.
- `production_reservation_parity_races.sh` verifies captured Limit placement, a real captured Limit worker partial fill, cancellation/release accounting, Stop-Limit buy and sell parent-to-child handoff, partial-fill synchronization, child cancellation, and concurrent placement/cancellation.
- `conditional_orders_catalog_parity.sql` is installed and asserted by the same PostgreSQL 17 CI workflow.
- The CI workflow provisions a disposable PostgreSQL 17 service and installs the test schema locally in CI. These tests do not target the connected Supabase Production project.

### Remaining venue-specific gap (unchanged)

Those passing lifecycle tests exercise the captured scalar-price Production RPCs. They do **not** prove that a venue-selected order-book snapshot is consumed by `execute_demo_trade` or `process_limit_orders`, nor that venue identity, timestamp, depth, rules, fees, and snapshot provenance are validated and persisted atomically with fills. The existing venue selection/review plan remains explicitly `dispatchable:false` and `submissionEnabled:false`.

Therefore the next implementation is not another generic wallet/Limit/Stop-Limit test suite. It is a separate offline design and test boundary for binding an immutable venue review plan to a disposable order-intent/ledger model, with rejection tests for stale or mismatched snapshots and no path to Production RPC invocation. Any future Production RPC or schema proposal remains a separate owner-approved step.

### Updated evidence boundary

- Existing financial lifecycle coverage: present in disposable CI for the captured Production-shaped RPC snapshot, with the limitations documented above.
- Venue-aware execution integration: not implemented and not proven.
- No Production writes/RPC calls, migrations, Cron or engine changes, pair activations, deployment, merge, or publication were performed in this follow-up.
