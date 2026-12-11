# Day 13 — exact-head CI progress snapshot

Date: 2026-12-08
Repository: shahram-adim/DigiArz
PR: #77
Branch: `port/canonical-pair-mainline-2026-12-04`
Verified head at snapshot: `7edc1e10c3f25ec5ae8cd41e8efba4e27e93e07f`

## Pull request state

At the time of this snapshot PR #77 was open, Draft, and unmerged. No merge, publish, deployment, Production write, migration, permission change, pair activation, Cron/Worker change, or order-engine change was performed.

## Exact-head workflow state

- Exact Decimal tests: run [48015150582](https://github.com/shahram-adim/DigiArz/actions/runs/48015150582), run number 4293 — `in_progress` at inspection; no final conclusion yet.
- Day 12 Stop-Limit lock scope differential: run 48015150606, run number 247 — `success`.
- The Exact Decimal job had completed steps 1–34 successfully at inspection.
- Step 35, the disposable PostgreSQL two-session canonical Market/Limit shared-wallet race, was `in_progress`.
- Steps 36–42 remained `pending`: Day 13 owner-scoped idempotency rehearsal and race, provider-native asset mapping rehearsal, atomic Toman history writer concurrency regression, Day 12 rounding boundaries, financial lock inversion probe, and synthetic account-guard lock-cycle reproduction.
- The run's overall conclusion must not be reported as successful until GitHub reports a completed successful conclusion.

## Policy and implementation boundary

The worker acceptance contract remains policy-neutral. No executable settlement worker should be implemented until the owner explicitly approves quote age, buy/sell price-impact limits, fee rate/asset, settlement quantum and rounding, minimum fill size, partial-fill reservation release, and retry/dead-letter behavior. Do not infer defaults from the prototype's 100 bps buffer or legacy 8-place fixtures.

## Safety

All observed CI activity is on disposable PostgreSQL fixtures. Production remains untouched. Keep PR #77 Draft and unmerged.


## Completion update

After the initial snapshot above, GitHub reported Exact Decimal run 48015150582 (run number 4293) as `completed / success`. All 42 substantive job steps completed successfully, including the shared-wallet two-session race, owner-scoped idempotency rehearsal and race, provider-native asset mapping rehearsal, atomic Toman history concurrency regression, rounding-boundary rehearsal, and both financial lock-cycle diagnostics.

The Day 12 Stop-Limit lock scope differential run 48015150606 also completed successfully. These results apply to the tested commit `7edc1e10c3f25ec5ae8cd41e8efba4e27e93e07f` and disposable/offline fixtures only.

A documentation-only follow-up commit was then created: `c0f90a1782f9c7ffbec9e6a54f689c7e6a5e13dd`. At verification, PR #77 pointed to that new head and remained open, Draft, and unmerged. No workflow runs were returned for the documentation-only commit at that time. The successful test run above must not be misrepresented as a run on the newer documentation-only head.
