# Canonical pair RPC contract matrix — 2026-12-04

Status: design evidence only; not a migration or deployment artifact.
Source of truth for this matrix: exact callsites in `src/canonical-pair-trading.js` at PR #77 head before this document was added.
Scope: parameter names and client-side expectations only. SQL types, database constraints, transaction semantics, grants, RLS, and return schema remain to be designed and independently reviewed.

## RPC inventory

| RPC | Exact argument keys sent by adapter | Client-side expectation |
|---|---|---|
| `get_my_demo_wallet_summary` | `{}` | Object with `balance_usdt`, `reserved_usdt`, `available_usdt` as exact decimal strings; `over_reserved` explicitly reports whether reserved exceeds balance. When not over-reserved, available = balance - reserved; when over-reserved, available is clamped to zero and `over_reserved === true`. |
| `place_canonical_market_order` | `p_pair_id`, `p_side`, `p_amount`, `p_idempotency_key` | `p_pair_id` is UUID; side is `buy` or `sell`; amount is positive decimal text (1–24 fractional digits). Response must explicitly include `success: true`. |
| `place_canonical_limit_order` | `p_pair_id`, `p_side`, `p_amount`, `p_limit_price`, `p_idempotency_key` | Same identity/side/amount rules; limit price is positive decimal text. Response must explicitly include `success: true`. |
| `place_canonical_conditional_exit` | `p_pair_id`, `p_order_kind`, `p_amount`, `p_trigger_price`, `p_idempotency_key` | Order kind is `take_profit` or `stop_loss`; pair UUID and positive decimal strings required. Response must explicitly include `success: true`. |
| `place_canonical_stop_limit_order` | `p_pair_id`, `p_side`, `p_amount`, `p_trigger_price`, `p_limit_price`, `p_idempotency_key` | Side is `buy` or `sell`; pair UUID and all positive decimal strings required. Response must explicitly include `success: true`. |
| `place_canonical_stop_limit_sell` | `p_pair_id`, `p_amount`, `p_trigger_price`, `p_limit_price`, `p_idempotency_key` | Dedicated sell entrypoint; pair UUID and all positive decimal strings required. Response must explicitly include `success: true`. |
| `cancel_canonical_limit_order` | `p_order_id` | Canonical order UUID required. Response must explicitly include `success: true`. |
| `cancel_canonical_conditional_order` | `p_order_id` | Canonical order UUID required. Response must explicitly include `success: true`. |
| `cancel_canonical_stop_limit_order` | `p_order_id` | Canonical order UUID required. Response must explicitly include `success: true`. |

All five order-placement RPCs require a caller-generated UUID request key. The server must persist it in an owner-scoped unique constraint; same owner/key/same payload returns the original logical order, while same owner/key/different payload fails closed. Child execution/trigger idempotency remains a separate lifecycle requirement.\n\n## Wallet-summary over-reservation behavior — clarified

The read-only wallet summary is a defensive view, not an authorization to create or retain an over-reserved state. Its response follows the existing SQL prototype and regression fixture:

- `reserved_usdt <= balance_usdt`: `available_usdt = balance_usdt - reserved_usdt` and `over_reserved = false`.
- `reserved_usdt > balance_usdt`: `available_usdt = 0` (never a negative spendable amount) and `over_reserved = true` so the inconsistency is explicit to callers.

This resolves the read-response contract only. It does not choose how write RPCs prevent, repair, or account for an over-reserved state; those remain blocked on the approved transaction and accounting design.

## Quote identity constraint found during static schema review

The current draft schema declares `canonical_market_quotes.provider_asset_id` as part of a foreign key to `canonical_demo_pairs(pair_id, base_coingecko_id)`. Consequently, despite its name, `provider_asset_id` must currently equal the canonical CoinGecko asset ID for that pair; it cannot safely hold an exchange/provider-native asset identifier that differs from the CoinGecko ID. The schema fixture currently exercises only the CoinGecko-equals-canonical-ID case. Before adding any non-CoinGecko quote provider, either document and enforce that the field always stores the canonical CoinGecko ID (and keep provider-native identity elsewhere), or introduce an explicit provider-asset mapping and test mismatched provider IDs. No schema or runtime behavior was changed in this audit.

## Provider-native identity — safe mapping contract (design only)

The schema fixture now proves that a provider-native identifier which differs from the canonical CoinGecko ID is rejected by the current composite foreign key. This is intentional fail-closed behavior, not support for exchange-native identifiers.

Before accepting quotes from any exchange/provider whose asset ID differs from CoinGecko, use a separate mapping relation rather than overloading `canonical_market_quotes.provider_asset_id`. The candidate relation should carry at least:

- A stable mapping row UUID and the canonical `pair_id`.
- A normalized provider key (stable adapter identity, not a display label).
- The provider-native asset identifier exactly as supplied by that provider.
- An explicit mapping state (for example: pending, verified, disabled) and provenance/review metadata.
- A uniqueness rule preventing one provider-native identifier from ambiguously mapping to multiple canonical assets within the provider's identifier namespace.
- A quote-to-mapping reference that also proves the quote's `pair_id` is the mapped pair; do not rely on ticker/symbol equality.

Mapping approval must be evidence-based: provider market metadata or official asset identifiers, chain/network where identifiers are chain-scoped, and a reviewed canonical CoinGecko association. Unknown, duplicate, stale, disabled or conflicting mappings must reject quote ingestion. Never auto-merge assets solely by ticker, Persian/English name, or logo. Preserve the raw provider payload/identifier for audit, but do not use it as canonical market identity.

This is an architectural acceptance contract only. No mapping table, quote schema rewrite, ingestion adapter, production migration, or runtime behavior is introduced by this document. The next implementation step is a disposable PostgreSQL prototype with positive mapping, wrong-pair, duplicate-native-ID, disabled-mapping and cross-provider-collision tests; it must remain separate from Production.

## Non-negotiable backend contract still to specify

1. **Identity:** every order, reservation, conditional child, stop-limit parent/child, trade and cancellation is bound to the same canonical `pair_id`; never resolve a ticker inside a financial write RPC.
2. **Authorization:** derive user identity from the authenticated database session; do not accept a client-supplied user ID as authority. Define explicit EXECUTE grants and RLS/table privileges for each object.
3. **Atomicity:** validate quote eligibility, available funds, reservation, order insertion and ledger movement in one transaction. A failed operation must leave no partial reservation or order.
4. **Shared USDT ledger:** all pairs share one USDT wallet; enforce `reserved <= balance` and `available = balance - reserved` under concurrent order placement/cancellation/fills.
5. **Base-asset reservations:** reserve only the required base quantity for sell-side paths; consume/release reservation exactly once through partial fills, cancellation and terminal states.
6. **Lifecycle parity:** conditional exits and Stop-Limit parent/child orders must be idempotent and safe under trigger-versus-cancel races, duplicate worker delivery and retry after transaction failure.
7. **Exact numerics:** use PostgreSQL `numeric` and return decimal strings; never route monetary values through floating-point JSON numbers. Define precision/scale and rounding at every fee/fill boundary.
8. **Quote integrity:** bind quote to the requested pair/base asset and provider identity; enforce freshness and reject missing, stale, future-dated, malformed or mismatched observations.
9. **Return contract:** document stable success/error shapes, generated order/trade IDs, idempotency behavior and retryability before implementing the SQL.
10. **Operational safety:** no Production DDL/DML, migration-ledger edits, grants, RLS, Cron, worker, order-engine, wallet or user-data changes as part of this design stage.

## Required verification before any deployment proposal

- Reconcile the complete 59-entry applied migration ledger and authoritative SQL provenance.
- Implement candidate SQL on disposable PostgreSQL 17 only.
- Test concurrent buy/sell, partial fills, fees, cancellation, conditional exits, Stop-Limit child creation, worker retries and trigger/cancel races using independent sessions.
- Prove ledger conservation and reservation invariants after every success, rejection, rollback and retry.
- Review RLS, grants, SECURITY DEFINER search paths, ownership and function exposure.
- Compare a separately approved read-only Production fingerprint with the rehearsed contract.
- Keep the browser adapter unloaded and PR #77 Draft/unmerged until all gates pass and the owner separately authorizes deployment.

## Evidence boundary

This matrix records what the current browser adapter sends and expects. It does **not** claim that these RPCs exist in Production, that inferred SQL types are final, or that a backend implementation has passed security/accounting review.


## Idempotency acceptance matrix — required before write RPC implementation

The existing schema rehearsal verifies the database uniqueness boundary: the same request key may be used by two different owners, while a second order for the same owner/key is rejected even when its side and amount differ. This is only the storage constraint; it is not replay behavior.

| Scenario | Required server behavior | Evidence required |
|---|---|---|
| First request for owner + key | Create one logical order and persist a stable request/payload identity | Disposable PostgreSQL integration test |
| Retry with same owner + key + equivalent payload | Return the original logical order/result; do not create another order, reservation, ledger entry or child | Retry-after-commit test |
| Same owner + key, changed pair/side/type/amount/price/trigger | Reject as an idempotency conflict; do not mutate the original request | Negative integration test |
| Two concurrent requests with same owner + key + same payload | Serialize to one logical result; exactly one order and one reservation set | Independent-session race test |
| Two concurrent requests with same owner + key + different payload | At most one payload wins; the other fails closed | Independent-session race test |
| Different owners reuse the same key | Remain isolated; neither owner can read or receive the other's order | Owner-isolation test |
| Retry after transaction rollback | A later valid retry may create the order once; no partial rows survive rollback | Forced-failure/rollback test |
| Conditional/Stop-Limit child creation and worker retry | A logical trigger creates at most one child and one set of ledger effects | Duplicate-delivery and trigger/cancel race tests |

Implementation must define a canonical payload comparison that is stable for exact decimal strings and all order-type-specific fields. Do not silently normalize distinct decimal inputs, omit meaningful fields, or infer a fee/execution policy. The database unique constraint is necessary but insufficient: the write RPC must atomically arbitrate the key, compare payload identity, and return a stable prior result on a legitimate retry.

All tests remain confined to disposable PostgreSQL 17. No production SQL, migration, grants, RLS, worker or order-engine changes are authorized by this design note.


## Owner-approved Market intake prototype — 2026-12-05

The owner approved a server-side transactional intake plus durable outbox, with independent worker execution. A draft-only SQL implementation now defines `place_canonical_market_order(uuid,text,text,uuid)` using the existing adapter argument names.

- `p_pair_id uuid`, `p_side text`, `p_amount text` (positive decimal text, up to 24 fractional digits), `p_idempotency_key uuid`.
- Owner comes only from `auth.uid()`; caller-supplied owner IDs are not accepted.
- The RPC requires an enabled pair and a latest quote aged 0–60 seconds (allowing at most 5 seconds of clock skew into the future).
- Buy: reserves `amount × quote × 1.01` USDT; sell: reserves the exact base quantity. The 1% / 100 bps buy buffer is provisional for this demo rehearsal and is not an approved final slippage setting.
- The same transaction inserts one pending order, one reservation, one append-only reserve ledger row, and one outbox job. Any validation/funds failure rolls the entire transaction back.
- Same owner/key/equivalent payload returns the original order; changed payload conflicts. A successful response is `pending`, never a fill.
- The worker, executable order-book depth checks, fill/fee settlement, cancellation RPC, and all live/Production behavior remain unimplemented and blocked.

This is disposable-PostgreSQL evidence only. The function is not deployed, and the browser adapter remains dormant.


## Explicit exchange-native quote integration blocker — 2026-12-05

A source-level cross-check of the adapter and the isolated mapping rehearsal found a remaining integration gap:

- `listEnabledPairs()` currently accepts a fresh quote only when `provider === 'CoinGecko'` and `provider_asset_id === base_coingecko_id`.
- The provider-native mapping rehearsal proves a separate mapping model can distinguish equal native IDs across provider namespaces and reject duplicate, wrong-pair, pending and disabled mappings.
- The browser adapter does not query that mapping relation, and the canonical quote prototype still constrains `provider_asset_id` to equal the canonical CoinGecko ID. Therefore the isolated mapping rehearsal does **not** yet enable Iranian-exchange-native quote ingestion.

A regression case now explicitly supplies `provider='exchange_a'` with `provider_asset_id='native-42'` and requires the adapter to fail closed. This is intentional until the backend quote contract is revised to join a verified mapping row and prove that its mapped `pair_id` is the requested canonical pair.

Next implementation gate: on disposable PostgreSQL only, connect quote rows to verified mapping IDs (including a composite constraint proving quote/mapping pair equality), then add adapter contract tests for valid native mapping, wrong pair, duplicate mapping, pending/disabled mapping, and provider namespace collisions. Do not loosen the current CoinGecko-only guard or accept ticker-based fallback as a shortcut. No Production or order-engine changes are authorized by this work.
