# Canonical pair backend design — Day 3
Date: 2026-12-04
Status: design specification only; not executable SQL and not a deployment artifact.
Target: isolated PostgreSQL 17 rehearsal on a separate Draft backend branch after review.

## 1. Scope and safety boundary

This document translates the existing dormant browser adapter and its RPC contract matrix into a backend design. It does not create tables, functions, grants, policies, migrations, triggers, workers, or data. It does not authorize loading the adapter. PR #77 stays Draft and unmerged.

The live read-only fingerprint found none of the 8 canonical relations or 9 canonical RPCs. Therefore the adapter is not Production-compatible today.

## 2. Canonical identity model

- `pair_id` is the immutable UUID primary key for a market pair. Tickers and display symbols are presentation attributes only.
- Each pair references one canonical base asset identity (`coingecko_id`) and a quote asset identity. Initial supported quote asset is USDT.
- A pair is orderable only when enabled, its base/quote identities are valid, and its latest accepted quote is fresh and provider/asset-matched.
- Financial write RPCs accept `p_pair_id`; they never resolve a ticker or infer identity from user-facing text.
- A unique display symbol is not a substitute for pair identity. Duplicate symbols must remain distinguishable by pair UUID.

## 3. Logical relations and key invariants

The disposable schema prototype contains ten relations: the eight core pair/order lifecycle relations below, plus `canonical_demo_wallets` and `canonical_demo_ledger_entries`.

### canonical_demo_pairs
Primary key `pair_id`; immutable `base_coingecko_id`, `quote_asset`; display symbol and enablement metadata. Enforce one canonical identity per pair and prohibit changing base/quote identity after financial activity exists.

### canonical_market_quotes
Append-only quote observations keyed by quote UUID, with `pair_id`, positive PostgreSQL `numeric` price, provider, provider asset ID and observation timestamp. Index latest quote by pair and observed time. A quote is eligible only when provider asset ID matches the pair's base identity and its age is within the configured maximum; reject future-dated, malformed, zero, negative and stale quotes.

### canonical_demo_wallets
One shared USDT wallet row per user, keyed by `user_id`. Do not split quote-currency balances by market pair. `available_usdt` is derived from balance minus active reservations, never trusted as a separately mutable value.

### canonical_asset_balances
One row per (user, canonical base asset), with exact numeric balance constrained to nonnegative. Updates occur only through ledger-controlled RPC transactions, never client table writes.

### canonical_order_reservations
Immutable ownership and purpose metadata plus exact `reserved_amount`, `consumed_amount`, `released_amount`. Enforce all amounts nonnegative and consumed + released <= reserved. State changes are monotonic; terminal reservation cannot be reopened. For BASE reservations, bind canonical base asset identity; for quote reservations, bind USDT. One active reservation per order and purpose.

### canonical_demo_orders
Order UUID, authenticated owner, `pair_id`, side, type, requested/filled/remaining amount, optional limit price, state and timestamps. Enforce positive amount, 0 <= filled <= amount, remaining = amount - filled, and immutable owner/pair/side/type after creation. Store exact numeric values; serialize decimal strings at the RPC boundary.

### canonical_conditional_orders
One conditional instruction per parent order, bound to the same user and `pair_id`. Persist kind, trigger, execution-order reference, attempts and terminal outcome. Enforce unique parent and idempotent trigger execution.

### canonical_stop_limit_orders
Stop-Limit parent metadata and child order reference, all sharing owner and `pair_id`. Parent and child linkage must be unique and immutable once created. Child creation and parent transition are one transaction.

### canonical_demo_trades
Append-only execution rows linked to order, owner and `pair_id`; include exact base amount, execution price, fee and quote amount. A unique idempotency key prevents duplicate fill insertion. Corrections use compensating ledger entries, never mutation/deletion of historical trades.

### canonical_demo_ledger_entries
Append-only signed accounting evidence keyed by a unique idempotency key, owner and canonical asset key (`USDT` or CoinGecko asset ID). Corrections use compensating entries; client roles receive no write privileges.

## 4. Shared USDT wallet and reservation accounting

The wallet is one shared USDT balance per user, not one wallet per pair. The schema prototype stores it in `canonical_demo_wallets`; ledger evidence is recorded in `canonical_demo_ledger_entries`. Its invariant is:

`available_usdt = balance_usdt - active_reserved_usdt`

and `0 <= active_reserved_usdt <= balance_usdt`.

Buy orders reserve quote currency using the candidate's explicitly reviewed fee/buffer policy. Sell orders reserve base quantity for the pair's canonical base asset. A reservation is consumed only for executed quantity/notional and released only for the unfilled residual. Partial fills must conserve:
- order amount = filled amount + remaining amount;
- reservation amount = consumed + released + still-reserved;
- wallet/base balance delta = corresponding ledger entries;
- trade quote amount = base amount × execution price, subject to one documented rounding rule at the settlement boundary.

Do not mix the legacy 8-place USDT settlement behavior with the new canonical ledger until a decision is documented and independently reviewed. The observed legacy-vs-draft Limit rounding difference remains a release blocker.

## 5. RPC contract outline

The browser contract currently expects these exact RPC names and argument keys. The first schema prototype adds 10 relations (including the shared USDT wallet and append-only ledger, which were omitted from the initial eight-relation outline). SQL RPC types, return shapes and security properties are not yet approved.

| RPC | Arguments | Required transaction behavior |
|---|---|---|
| `get_my_demo_wallet_summary` | none | Derive owner from auth session; return exact decimal strings and enforce balance/reserved/available invariant. |
| `place_canonical_market_order` | `p_pair_id, p_side, p_amount` | Validate enabled pair and fresh quote; lock wallet/base balance; reserve funds and create order atomically. |
| `place_canonical_limit_order` | `p_pair_id, p_side, p_amount, p_limit_price` | Validate and reserve quote/base asset atomically; preserve exact limit price. |
| `place_canonical_conditional_exit` | `p_pair_id, p_order_kind, p_amount, p_trigger_price` | Reserve base asset and create parent + conditional metadata atomically. |
| `place_canonical_stop_limit_order` | `p_pair_id, p_side, p_amount, p_trigger_price, p_limit_price` | Reserve correct asset and create parent + Stop-Limit metadata atomically. |
| `place_canonical_stop_limit_sell` | `p_pair_id, p_amount, p_trigger_price, p_limit_price` | Dedicated sell entrypoint; same identity, reservation and atomicity rules. |
| `cancel_canonical_limit_order` | `p_order_id` | Owner-check, lock order/reservation, release residual exactly once, transition terminally. |
| `cancel_canonical_conditional_order` | `p_order_id` | Atomically arbitrate cancellation against trigger/execution; never double-release. |
| `cancel_canonical_stop_limit_order` | `p_order_id` | Atomically arbitrate parent cancellation against child creation/fill; never orphan or duplicate child. |

Every write RPC must derive the user from the authenticated database session; client-supplied user IDs are never authority. Return a stable JSON shape with `success`, a machine-readable error code/message, and relevant generated IDs. Do not return floating-point JSON numbers for money; return decimal strings.

## 6. Locking, idempotency and race handling

- Use a single documented lock order across all financial paths: pair/quote eligibility read, then user wallet row, then base balance row when applicable, then order row, then reservation row, then conditional/Stop-Limit metadata row. Review and adjust this order against actual foreign keys and worker access before implementation.
- Lock wallet and balance rows with `FOR UPDATE` before checking available funds. Recheck invariants after acquiring locks; never rely on a prior client-side balance read.
- Use `FOR UPDATE SKIP LOCKED` only for worker job claiming, not as a substitute for locking the financial rows that protect the ledger.
- Give every fill/trigger/child-creation action a stable idempotency key and unique constraint. A retry must return the already-created result rather than creating another trade, child, reservation consumption or ledger entry.
- Cancellation and trigger execution must lock the same parent and metadata rows in the same order. Exactly one transition wins; the loser observes the terminal/current state and performs no financial mutation.
- Every transaction either commits order + reservation + ledger changes together or rolls all of them back.

The legacy Stop-Limit lock difference (`c,parent` versus `c,parent,child`) remains unresolved. Do not copy either form into canonical code without a race proof and lock-order review.

## 7. Security model

- Revoke direct client INSERT/UPDATE/DELETE on all canonical financial relations.
- Expose only reviewed RPCs to authenticated users; explicitly grant EXECUTE only to intended roles.
- Use RLS as defense in depth for owner-scoped reads. Verify every SECURITY DEFINER function has a fixed safe `search_path`, explicit schema-qualified object references, least-privilege owner and no unsafe dynamic SQL.
- Do not trust user IDs, pair IDs from unvalidated sources, quote providers, or price values supplied by the browser.
- Admin-only controls must use existing private authorization sources; do not create or broaden admin privileges in this scope.

## 8. Required isolated PostgreSQL 17 test gates

1. Schema constraints: invalid pair identity, negative/zero amount, invalid precision/scale, cross-pair child, duplicate reservation, over-consumption and invalid state transitions all reject.
2. Identity: duplicate display tickers remain separate; every order, quote, reservation, trade and child preserves the same pair UUID.
3. Shared wallet: concurrent buys across different pairs cannot overspend shared USDT; concurrent sells cannot overspend the same base asset.
4. Lifecycle: market/limit placement, partial fills, full fills, cancellation and terminal retry preserve all conservation equations.
5. Conditional: TP/SL trigger vs cancellation, duplicate worker delivery, retry after rollback and insufficient reserved quantity.
6. Stop-Limit: parent trigger vs cancellation, one child only, child fill/cancel, stale quote and retry paths.
7. Precision: tiny positive 24-place adapter inputs are either explicitly supported end-to-end or rejected consistently; no float conversion; exact residual and fee rounding tests.
8. Security: anonymous calls, cross-user reads/cancels, direct table writes, role grants, RLS and SECURITY DEFINER search-path attacks.
9. Failure atomicity: inject failures after each logical step and prove no partial order, reservation, trade or ledger mutation.
10. Load/race: independent sessions for concurrent placement, worker fill, cancellation and trigger races; assert no deadlocks, duplicate effects or invariant drift.

## 9. Explicit blockers before any deployment proposal

- Reconcile the 59-entry remote migration ledger against the 40 local migration files and recover authoritative source for the 21 gaps.
- Resolve the 20 timestamp mismatches by content hash, not filename renaming.
- Review the two local-only market-price migrations and preserve the 515-ID cap safeguard.
- Resolve Limit settlement rounding and Stop-Limit lock-target differences with written accounting/concurrency decisions.
- Build and test a candidate only on disposable PostgreSQL 17.
- Obtain a separately authorized read-only Production schema/RPC fingerprint and compare it with the rehearsed contract.
- Complete independent accounting and security review.
- Keep adapter unloaded, PR #77 Draft/unmerged, and Production untouched until the owner explicitly approves a separate release action.

## 10. Day 3 completion criteria

The schema prototype is draft-only and has no financial RPCs, triggers, workers, or UI integration. It must not be applied outside a disposable PostgreSQL 17 database.

Day 3 design is complete only when this specification is reviewed against every adapter callsite and existing ledger invariant, and the next step can be a disposable-database implementation without guessing at user identity, asset identity, reservation ownership, settlement precision, idempotency or lock ordering.

No Production changes were performed while preparing this specification.
