# Venue review-plan binding — isolated Stage D

Date: 2026-12-11
Status: disposable fixture and CI added; validation pending.

## Purpose
Prove that one immutable reviewed-plan payload is the sole source for a disposable ledger intent. The binder rejects a caller payload that differs in any reviewed field, verifies the stored canonical JSONB SHA-256 digest, and copies the reviewed fields into an immutable intent row.

## Bound fields
The payload includes canonical pair ID, exact base/quote identity strings, side, decimal quantity, provider, venue symbol, venue instrument ID, policy ID, provider event/observation timestamps, snapshot SHA-256, and quantity/price increments. Tests tamper each field independently and require rejection before an intent is created.

## Isolation
The workflow uses only a disposable PostgreSQL 17 service. No Supabase credentials, Production DB, RPC, migration, grant, Cron, order engine, provider order submission, asset activation, deploy, or merge.

## Limits
- This fixture verifies payload consistency and SHA-256 integrity, not whether a chain/contract identity or venue instrument ID is authoritative.
- It does not verify issuer provenance, official venue mappings, live order-book freshness beyond the fixture's 60-second rule, policy authorization, or production schema parity.
- SHA-256 here is an integrity binding, not a digital signature or proof of who approved the plan.
- This is not Production readiness or permission to dispatch orders.

## Next
Run the isolated CI and inspect every failure. Keep this PR Draft and unmerged. Any Production proposal requires a separate explicit owner approval.
