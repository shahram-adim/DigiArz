# Venue order-intent adapter — Stage B — 2026-12-07

## Scope and safety
Stage B adds an offline-only adapter that converts a fully qualified intent plus matching venue evidence into an immutable review artifact. It does not create, submit, transmit, reserve, or persist an exchange order. There are no provider clients, network calls, credentials, Supabase imports, Production writes, migrations, Cron changes, or order-engine hooks. No trading pair was activated. PR remains Draft and unmerged.

## Implemented
- `scripts/venue-order-intent.mjs` exports `buildVenueExecutionPlan`.
- Requires explicit intent ID, idempotency key, canonical pair/base/quote asset identities, side, supported order type, and positive exact decimal quantity.
- Current Stage B supports only `market` intent shape; unsupported order types fail closed rather than pretending limit/conditional support exists.
- Requires a policy fixture identifier, fully qualified selected candidate, exact matching venue/symbol across candidate, adapted snapshot, book and execution-gate result.
- Requires active market, valid provider event timestamp, known quantity/price increments, two-sided order-book depth, and a passing size-specific gate for the exact side and quantity.
- Rejects malformed decimal gate metrics, missing evidence, mismatched venue/intent, stale/failed gate evidence, and incomplete rules/depth.
- Copies JSON evidence before recursively freezing the output; caller-owned inputs remain mutable and are not retained by reference.
- Output is explicitly `ready_for_review`, `review_only`, `dispatchable: false`, and `submissionEnabled: false`.
- Integration regression exercises preflight adapter → size-specific execution gate → explicit-policy venue selector → immutable review plan.

## Test evidence
Workflow run 47898133731, commit `c10f3233ef84ecbe41f20417937e0da13d42b576`:
- Offline simulator, selector, gate, preflight adapter, order-intent and end-to-end integration tests: 62 passed, 0 failed.
- Captured three-round public fixture replay for 111 shortlisted venue markets completed successfully.
Workflow run 47898134282 (candidate identity audit): successful.
Exact-decimal and reservation lifecycle workflows were still running at the last inspection; no final status is claimed here.

## Explicit non-goals / remaining gates
- This is not a production order-intent API and is not connected to the demo trading engine.
- It does not support limit, stop, TP/SL, OCO, partial-fill lifecycle, cancel races, or reservation ledger transitions; those need separate isolated adapters and concurrency tests.
- The policy ID in the test fixture is not evidence of owner approval. No venue-selection policy has been approved; production selection remains blocked.
- A separate owner-approved review and explicit permission would be required before any future Production wiring, migrations, or engine changes.
