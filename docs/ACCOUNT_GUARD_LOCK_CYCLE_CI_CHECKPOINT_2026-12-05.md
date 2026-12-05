# Account-guard lock-cycle CI checkpoint — 2026-12-05

## Verified exact-head CI

Commit under test: `1dc373fdbb73d89092461d74c61248892886c7f6`

- Exact Decimal workflow [47496706763](https://github.com/shahram-adim/DigiArz/actions/runs/47496706763): completed SUCCESS; all job steps completed, including the new "Reproduce the Production account-guard lock cycle with synthetic PostgreSQL rows" step.
- Day 12 Stop-Limit lock-scope differential [47496706729](https://github.com/shahram-adim/DigiArz/actions/runs/47496706729): completed SUCCESS.
- The synthetic account-guard fixture reproduces the captured Production guard's `profiles FOR SHARE` lock edge and the relevant worker/deactivation lock slices. PostgreSQL detected the deliberately constructed deadlock as expected.

## What this proves — and does not prove

- It validates that the identified lock-order cycle is reproducible with the captured trigger lock edge and synthetic PostgreSQL rows.
- It does **not** prove that a deadlock has occurred in Production, nor does it constitute a full source-faithful replay of the complete live worker, deactivation, trigger, schema, ACL, and dependency graph.
- The full source-faithful PostgreSQL 17 replay remains open. It must use verified schema-only DDL and all authoritative function/trigger dependencies, synthetic identities only, and test both lock winners plus Limit and conditional/Stop-Limit lifecycle races. Assert bounded completion, no double fill, reservation conservation, and wallet/asset/ledger invariants.
- Do not treat the synthetic fixture as a Production fix or certification.

## PR and safety state

- PR #77 remains open, Draft, and unmerged; the canonical adapter remains dormant.
- No Production SQL writes, migrations, Auth/RLS/ACL/grant changes, Cron/Worker/order-engine changes, deployment, merge, or publish were performed.
- The separate RLS-disabled advisory for the two private backup tables remains a review item; actual Data API exposure was not established and no remediation was applied.
- No paid infrastructure was created.
