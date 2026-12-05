# Financial ledger authority decision — 2026-12-05

Status: draft architecture recommendation for owner review. No SQL implementation or runtime change is authorized by this document.

## Decision recommendation

**Keep the existing demo financial ledger authoritative for the current application. Do not activate or fund a second canonical wallet/reservation ledger.**

The live application and existing Market/Limit/TP-SL/Stop-Limit paths currently use the legacy financial family: `wallets`, `asset_balances`, `orders`, `order_reservations`, and the associated trade/transaction records. The canonical prototype separately defines `canonical_demo_wallets`, `canonical_asset_balances`, `canonical_demo_orders`, `canonical_order_reservations`, and `canonical_demo_ledger_entries`.

Until every order path is migrated atomically, maintaining both balance families creates two independent sources of available funds. A test that locks one row in each family does not prove shared-funds conservation. No bridge or dual-write should be introduced as a shortcut.

## Why this is the lower-risk choice

1. Existing order placement, execution, cancellation, and scheduled processing already operate on the legacy tables.
2. The canonical tables are a draft-only prototype and have no complete placement/cancel/worker coverage for Limit, conditional, and Stop-Limit.
3. Replacing the live ledger would require a complete migration of all order types, reservations, fills, fees, cancellation, wallet summary, deactivation, and lifecycle workers, with source-faithful schema/RLS/trigger replay and independent accounting review.
4. Keeping the current ledger authoritative avoids creating a second spendable balance while the canonical pair identity work is completed.

## Required target architecture

- Canonical `pair_id` and provider-native asset mapping are identity/market metadata, not a second balance system.
- One owner-scoped financial ledger remains authoritative for available funds and reservations.
- Every buy path serializes against the same owner USDT wallet lock; every sell path serializes against the same owner/base-asset balance lock.
- Market, Limit, TP/SL, Stop-Limit, child creation, fill, cancel, and deactivation must share a documented lock order and reservation-conservation rules.
- Canonical pair identity must be persisted or deterministically resolved for each order without trusting a client-supplied ticker as identity.
- Do not dual-write legacy and canonical balances. If a staged migration is ever approved, use one-way, transactionally controlled ownership transfer with a single active ledger at every stage; never allow both ledgers to authorize spending.

## Implementation sequence — draft-only

1. **Schema/source gate:** obtain authorized schema-only DDL plus exact trigger and dependent-function bodies; build a dependency-complete disposable PostgreSQL 17 replay. The existing recovered migration archive is evidence-only and is not a bootstrap.
2. **Identity compatibility:** design a reviewed `pair_id`/provider mapping relation to the existing order model. Prove symbol-to-pair uniqueness and reject ambiguous or disabled mappings. No live table change.
3. **Shared lock contract:** inventory every placement, worker, cancellation, child synchronization, reservation release, and deactivation path. Specify the exact common lock order and transaction boundaries.
4. **Disposable integration:** run mixed-path two-session races on the same legacy wallet/base-balance rows: Market-vs-Limit, Market-vs-cancel, TP/SL-vs-Market, Stop-Limit-vs-Market, child-fill-vs-cancel, and worker-vs-deactivation. Assert bounded completion, no double spend/fill, and exact balance = available + reserved + consumed/released conservation.
5. **Canonical RPC port:** only after the above passes, redesign canonical Market intake to use the one authoritative legacy ledger and the canonical pair identity. Reuse existing accounting semantics only after source review; do not copy assumptions such as fee buffers or rounding silently.
6. **Independent review:** accounting, security, RLS/grants, idempotency, rollback, and UI lifecycle review before any separate owner-approved release decision.

## Explicitly not approved

- No production migration, write, schema change, or data backfill.
- No changes to existing order engine, Cron, worker, Auth, RLS, ACL, grants, or permissions.
- No canonical wallet activation, dual-write, balance bridge, or UI adapter activation.
- No merge, publish, deployment, paid service, or new infrastructure.
- The prototype's provisional 100 bps Market reserve buffer is not accepted as final policy.

## Exit criteria

This recommendation becomes implementation-ready only after authoritative schema/trigger provenance is available, all paths are inventoried, the common lock contract is proven in disposable PostgreSQL 17, and independent accounting/security review is complete. PR #77 must remain Draft and unmerged until separate explicit owner authorization.
