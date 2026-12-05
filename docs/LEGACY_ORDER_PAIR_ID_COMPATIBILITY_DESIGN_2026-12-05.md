# Legacy-order pair_id compatibility design — 2026-12-05

Status: design proposal only; no SQL or runtime changes.
Target: PR #77, branch `port/canonical-pair-mainline-2026-12-04`.

## Decision carried forward

The existing legacy financial ledger remains the sole spendable-balance and reservation authority. The canonical prototype's `canonical_demo_wallets`, `canonical_asset_balances`, and `canonical_order_reservations` must not become a second spendable ledger. The browser adapter remains dormant.

## Compatibility boundary

The canonical pair identity must be attached to the legacy order lifecycle without moving funds into a parallel wallet:

- Legacy `wallets`, `asset_balances`, `orders`, and `order_reservations` continue to own available/reserved/consumed/released amounts and all financial state transitions.
- `pair_id` is identity metadata used to resolve the exact market pair; it is not a balance key and does not create a second balance namespace.
- Market, Limit, TP/SL, and Stop-Limit parent/child records must resolve to one identical canonical `pair_id` for their complete lifecycle.
- Child orders inherit the parent's pair identity; a child must never re-resolve a ticker or provider symbol at trigger time.
- Existing legacy rows without a verified pair binding remain legacy-only and must not be guessed from ticker text.

## Candidate storage shape (not approved DDL)

Prefer a narrowly scoped sidecar binding relation between a legacy order's immutable primary identity and canonical `pair_id`, rather than altering financial amounts or introducing canonical wallet rows. Before choosing this shape, prove from authoritative schema-only DDL that:
1. the legacy order primary key and owner columns have the expected types and uniqueness;
2. a composite owner/order foreign key can be enforced without weakening existing constraints;
3. parent/child and conditional-order relationships can inherit and validate the same pair binding;
4. cancellation, partial fill, worker retry, and deactivation paths preserve the binding;
5. binding creation is in the same transaction as legacy order creation and is idempotent.

If any of these cannot be proven, do not create the sidecar relation or write RPC. Do not add a nullable `pair_id` column to an assumed schema, infer foreign keys, or backfill old orders from ticker symbols.

## Required mapping invariants

- One legacy order maps to at most one canonical pair.
- One canonical pair may have many legacy orders.
- Owner identity must match the legacy order; clients cannot supply an authoritative owner.
- Pair identity is immutable after order acceptance.
- Parent, conditional, Stop-Limit and child identities must agree.
- No pair binding may independently reserve, debit, credit, or release funds.
- Missing, duplicate, disabled, or conflicting pair binding fails closed for canonical UI/quote use.
- Existing legacy order paths continue to operate unchanged until a separately reviewed compatibility rollout is authorized.

## Transaction and race acceptance

On disposable PostgreSQL only, after authoritative base DDL and exact function/trigger bodies are available:

1. Market and Limit placement create the legacy order, legacy reservation, ledger effect, and pair binding atomically.
2. Same owner/idempotency key/same payload returns the original order and binding; changed payload conflicts.
3. TP/SL and Stop-Limit parent/child creation preserve the same binding under duplicate worker delivery.
4. Market-vs-Limit, Market-vs-cancel, TP/SL-vs-Market, Stop-Limit-vs-Market, child-fill-vs-cancel, and worker-vs-deactivation races use the same legacy wallet/base-asset locks.
5. Every test asserts available + reserved + consumed/released conservation and exactly one terminal outcome.
6. Tests use independent sessions and source-faithful schema/functions; fixture-local no-op financial functions are not acceptable.

## Hard blockers

The repository does not contain authoritative base-table DDL, complete dependency-ordered schema bootstrap, all trigger bodies, or complete grants/ownership provenance. Existing test schemas and historical fingerprints are not substitutes. Until an approved secret-safe schema-only source is available, a source-faithful compatibility migration or race suite cannot be built honestly.

The current canonical Market/Limit prototype locks and mutates separate `canonical_demo_wallets` / `canonical_asset_balances` and writes `canonical_order_reservations`; this is incompatible with the single-ledger decision if activated alongside legacy order paths. Treat it as isolated research code only. Do not bridge or dual-write between the ledgers.

## Explicit non-authorization

This proposal authorizes no Production DDL/DML, migration, backfill, grants, RLS, Auth, ACL, Cron, Worker, order-engine, UI activation, merge, deployment, or new infrastructure. Keep PR #77 Draft and unmerged.