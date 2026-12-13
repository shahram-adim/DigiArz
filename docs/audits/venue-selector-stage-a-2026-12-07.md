# Venue selector Stage A — 2026-12-07

## Scope and safety
This change adds an isolated, pure venue-selection boundary for offline evaluation only. It is not imported by the production order engine and does not connect to Supabase, providers, credentials, Cron, or any production service. No pair is activated. No migration, deployment, merge, or Production write was performed.

## Implemented
- `scripts/venue-selector.mjs` exports `selectVenue(candidates, policy)`.
- Missing policy returns `blocked/no-policy`; incomplete or malformed policies are blocked.
- No default provider priority, spread/slippage threshold, ranking, or tie-break policy exists.
- Policy must explicitly provide max spread, max slippage, metric ranking order, and deterministic tie-break fields/directions.
- Candidate eligibility requires successful metadata preflight and size-specific execution gate, active market, valid venue identity, fresh provider data, and sufficient depth.
- Spread and slippage limits and ranking comparisons use fixed-scale BigInt decimal comparisons (up to 18 fractional digits).
- If explicit tie-break fields cannot distinguish the top candidates, selection returns `blocked/unresolved-tie`.
- The offline simulator's `chooseVenue` now delegates to this selector and also requires a policy; its former implicit spread/slippage/provider ranking has been removed.
- The offline integration test now supplies an explicit test-only policy. This is a fixture, not a production policy or owner-approved venue preference.

## Regression coverage
The selector suite covers no-policy, incomplete/invalid policy, missing ranking/tie-breakers, stale data, inactive markets, invalid identity, insufficient depth, failed preflight/gate, spread/slippage limits, explicit ranking order, deterministic tie-break, unresolved ties, immutable input, and exact decimal comparison.

## CI evidence
- Offline venue simulator workflow run 47897436714: completed successfully; all test and captured-fixture replay steps succeeded.
- Offline venue simulator push workflow run 47897427611: completed successfully.
- Offline Kifpool execution audit run 47897436981: all substantive audit/test steps succeeded; job completed successfully.
- At report creation, exact-decimal workflow run 47897437406 and reservation-ledger workflow run 47897437310 were still in progress; their final conclusions are not asserted here.

## Remaining gate
No owner-approved selection policy exists yet. Therefore no venue is selected by production and no pair can be activated. Stage B (immutable order-intent/execution-plan adapter) remains separate and must also stay offline until separately reviewed. Any future production wiring requires explicit owner approval and a separate safety review.
