# Stage E/F — Offline venue review and selector composition (2026-12-07)

## Stage E — D → E → B review pipeline
- `scripts/venue-execution-review.mjs` composes Stage D `assessExecutionGate`, Stage E `adaptExecutionGateResult`, and Stage B `buildVenueExecutionPlan`.
- The same explicit policy object and identifier are carried through the review; policy identity must match exactly.
- Intent quantity, venue/symbol identity, active state, exact book contents, candidate metrics, and exact snapshot observation age are bound before a review plan can be produced.
- The result is review-only: `dispatchable: false`, `submissionEnabled: false`.

## Stage F — Stage A selector wired to D → E → B
- Added `scripts/venue-execution-selection-review.mjs` to evaluate each venue independently with Stage D before passing only qualified candidates to Stage A `selectVenue`.
- The selected candidate is then sent through the existing Stage D → E → B review pipeline.
- Selector and execution policies must share the same explicit policy ID and exact spread/slippage limits; selector ranking and deterministic tie-breakers remain explicitly supplied by the caller.
- Each candidate is bound to its own provider, symbol, snapshot book, active/identity flags, intent side/size, and exact observed timestamp age.
- Duplicate or missing venue identities fail closed. Gate failures and malformed venue envelopes are excluded; no passing selector candidate means blocked.
- No default thresholds, provider preferences, or order-dispatch path were added.

## Regression coverage and CI
- Added eight Stage F offline integration tests for: best valid venue selection, insufficient depth, selector rejection, missing/mismatched policy, venue/book identity mismatch, stale time evidence, deterministic tie-break, and policy-limit/intent-size drift.
- Updated `.github/workflows/kifpool-execution-audit-test.yml` to run Stage D/E/B/F tests, existing preflight-to-selector integration tests, selector unit tests, Python exact-decimal tests, and captured Kifpool fixture assertions.
- Latest verified branch head before this report update: `880062df8c6bc85770d9620a400a033d95c41dd2`.
- GitHub Actions run `47906195252` completed successfully on that exact head. Job `offline-audit-tests` concluded `success`; Node reported 54 tests, 54 passed, 0 failed. Python exact-decimal tests and captured-fixture assertions also passed.
- The previous run `47905735343` exposed three test/contract mismatches; these were corrected by returning precise policy/book mismatch reasons and binding the insufficient-depth fixture to its exact snapshot book. The successful run above validates those corrections.

## Safety
No production access or writes, Supabase changes, migrations, pair activation, Cron/order-engine changes, order submission, merge, or deployment were performed.
