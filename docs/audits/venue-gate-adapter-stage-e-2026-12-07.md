# Stage E/F — Offline venue review and selector composition (2026-12-07)

## Stage E — D → E → B review pipeline
- `scripts/venue-execution-review.mjs` composes Stage D `assessExecutionGate`, Stage E `adaptExecutionGateResult`, and Stage B `buildVenueExecutionPlan`.
- The same explicit policy object and identifier are carried through the review; policy identity must match exactly.
- Intent quantity, venue/symbol identity, active state, book contents, candidate metrics, and exact snapshot observation age are bound before a review plan can be produced.
- The result is review-only: `dispatchable: false`, `submissionEnabled: false`.

## Stage F — Stage A selector wired to D → E → B
- Added `scripts/venue-execution-selection-review.mjs` to evaluate each venue independently with Stage D before passing only qualified candidates to Stage A `selectVenue`.
- The selected candidate is then sent through the existing Stage D → E → B review pipeline.
- Selector and execution policies must share the same explicit policy ID and exact spread/slippage limits; selector ranking and deterministic tie-breakers remain explicitly supplied by the caller.
- Each candidate is bound to its own provider, symbol, snapshot book, active/identity flags, intent side/size, and exact observed timestamp age.
- Duplicate or missing venue identities fail closed. Gate failures and malformed venue envelopes are excluded; no passing selector candidate means blocked.
- No default thresholds, provider preferences, or order-dispatch path were added.

## Regression coverage
- Added eight offline integration tests for: best valid venue selection, insufficient depth, selector rejection, missing/mismatched policy, venue/book identity mismatch, stale time evidence, deterministic tie-break, and policy-limit/intent-size drift.
- Updated `.github/workflows/kifpool-execution-audit-test.yml` to run the Stage F tests and watch the selector source plus both new Stage F files.
- Latest branch head when this audit was written: workflow/test wiring was committed after the earlier head; the final CI result for the latest head has not yet been observed. Earlier failed run `47904982142` was on the pre-Stage-F version and failed at the Node test step; it is not evidence about the current code. Do not treat the current tests as green until a run on the latest SHA completes successfully.
- No local runtime execution is claimed.

## Safety
No production access or writes, Supabase changes, migrations, pair activation, Cron/order-engine changes, order submission, merge, or deployment were performed.
