# Stage E — Gate-to-intent contract adapter (2026-12-07)

## Scope and safety
- Added `scripts/venue-gate-adapter.mjs` as a pure offline adapter between Stage D `assessExecutionGate` output and Stage B `buildVenueExecutionPlan` input.
- No network, credentials, Supabase, database writes, provider clients, order submission, pair activation, Cron changes, deployment, or production access.
- Adapter output explicitly retains `dispatchable: false` and `submissionEnabled: false`.

## Fail-closed bindings
- Requires a fully qualified selected candidate, including preflight, execution gate, active market, identity, freshness, and sufficient-depth flags.
- Requires candidate provider/symbol to match the snapshot and snapshot book identity.
- Compares the exact bids/asks and active/identity flags used by Stage D with the snapshot consumed by Stage B.
- Requires gate side/size to equal the order intent and gate timestamp age to equal the evaluated input age (0–60,000 ms).
- Requires strict decimal-string metrics for VWAP, quote amount, spread bps, and slippage bps.
- Maps Stage D `vwap` -> Stage B `bestExecutablePrice`, `quoteAmount` -> `quoteFunds`, and preserves spread/slippage bps.

## Verification
- Node.js v22 local execution of `node --test venue-gate-adapter.test.mjs`: 8 tests passed, 0 failed.
- Coverage includes positive mapping, blocked gate, quantity mismatch, candidate qualification, malformed metric, book mismatch, venue mismatch, and freshness mismatch.
- GitHub Actions run lookup for the current PR head did not return a run. CI is therefore pending/unverified; local test success is not represented as CI success.

## Remaining
- Verify CI once GitHub creates a run.
- Review Stage B end-to-end fixture wiring and policy identity provenance before any execution-related integration.
- Keep PR draft and unmerged; no pairs may be activated without separate explicit approval.
