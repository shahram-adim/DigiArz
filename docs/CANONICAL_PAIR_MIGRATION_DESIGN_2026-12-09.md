# Canonical Pair Migration Design — Production-Safe Plan
Date: 2026-12-09
Status: DESIGN ONLY — NOT AN EXECUTABLE MIGRATION

## 1. Objective and hard boundaries

Introduce canonical `pair_id` identity and isolated demo-trading accounting without breaking the existing live symbol-based exchange.

This document is a migration design only. It contains no executable SQL and authorizes no Production change. No migration, backfill, grant, policy, trigger, RPC, worker, cron, order-engine, or deployment action is included or authorized.

Preserve all existing rows and legacy APIs. Keep the new adapter dormant until every gate below is approved and passed.

## 2. Observed Production baseline

Read-only catalog inspection found:

- Canonical prototype tables: 0 of 12 present.
- Canonical prototype RPCs: 0 of 9 present.
- Legacy tables exist: `demo_trading_pairs`, `crypto_assets`, `exchange_asset_observations`, `market_prices`, `orders`, `order_reservations`, `wallets`, `asset_balances`, `trades`, `conditional_orders`.
- `demo_trading_pairs` uses `pair_symbol`, `base_coingecko_id`, `quote_asset`, `is_enabled`; it has no `pair_id`.
- `exchange_asset_observations` carries exchange, market/base/quote symbols, optional CoinGecko ID, match status, source URL/payload and active/seen timestamps. This is evidence for candidate provider mappings, not proof of tradability.
- `crypto_assets` is the canonical asset catalog candidate, but it does not by itself prove a live executable market.
- Existing orders/reservations/wallets are symbol-/asset-based. Existing reservation states are only reserved/released/consumed; do not assume they meet the new partial-fill lifecycle.
- Current `wallets.balance_irr` default observed in Production is 500,000,000. This differs from the product requirement of 50,000,000 toman. Do not silently rewrite existing balances or reinterpret IRR as toman.
- Existing public order RPCs are legacy functions (e.g. `execute_demo_trade`, `place_limit_order`, `cancel_limit_order`, conditional/stop-limit functions). They are not aliases for the canonical RPCs.

Counts and column shapes are catalog snapshots, not proof that all business invariants or current user balances are correct.

## 3. Target identity model and source mapping

### 3.1 Canonical pairs

Candidate source: `demo_trading_pairs` joined to `crypto_assets` by `base_coingecko_id`.

Target: `canonical_demo_pairs(pair_id, base_coingecko_id, quote_asset, display_symbol, is_enabled)`.

Rules:
- Preserve the existing quote restriction to USDT in this initial demo model.
- A pair is eligible only if its CoinGecko identity is valid and there is evidence of an actual supported executable market; asset catalog membership alone is insufficient.
- Pair IDs must be stable across retries and releases. Allocate them once into a reviewed crosswalk; do not regenerate random IDs on each backfill.
- Enforce one canonical pair per (base CoinGecko ID, quote asset).
- Initial import sets every new pair disabled. Enablement is a later reviewed action, never an automatic side effect of migration.
- Preserve the legacy pair rows unchanged. Do not rename or drop `pair_symbol`.

### 3.2 Provider asset mappings

Candidate evidence: `exchange_asset_observations`.

Map `exchange` to normalized `provider_key`; provider-native market/asset identifier and network must be explicitly confirmed from source evidence. `market_symbol` or `base_symbol` alone is not a globally unique provider asset ID.

- Keep pending, ambiguous, and unmatched observations out of verified mappings.
- Require an exact reviewed mapping from provider + provider-native ID + network to one canonical pair.
- Retain source URL/reference and reviewer/evidence timestamps.
- Do not infer identity from ticker equality, display name, or CoinGecko ID alone.
- A verified asset mapping is not proof of a tradable quote feed.

### 3.3 Market quotes

Candidate source tables must be confirmed individually: live provider quote tables such as `market_prices` and any exchange-specific quote feed. Toman price-history tables are not automatically valid USDT execution quotes.

Before ingesting:
- Identify the provider, exact market, quote currency, bid/ask/depth semantics, source timestamp, and freshness behavior.
- Do not substitute TOMAN prices for USDT quotes or use last-trade-only values as order-book depth.
- Persist immutable quote evidence with exact mapping and pair identity.
- Require mapping status verified at quote insertion and consumption.

## 4. Financial data: no blind balance migration

Target model has one shared USDT demo wallet per user and per-asset base balances. Existing `wallets` and `asset_balances` must not be copied until a reconciliation design exists.

Required reconciliation:
1. Inventory legacy wallet and asset-balance semantics, including whether `balance_irr` means IRR or toman in actual application code and historical writes.
2. Determine how default seed balances were actually assigned to existing users; do not apply today's defaults to existing accounts.
3. Reconcile each user's legacy wallet, asset balances, open orders, reservations, fills and ledger evidence in a disposable copy.
4. Define a per-user cutover snapshot and a signed/immutable reconciliation record.
5. Prove total assets before and after mapping, including every reserved amount and every open order.
6. Quarantine discrepancies; never silently round, drop, mint, burn, or reinterpret balances.
7. Do not migrate open legacy orders into the new engine in the first rollout. Keep them managed by their existing path until explicitly cancelled/settled and reconciled.
8. No real deposits, withdrawals, custody, or payment gateway behavior is introduced.

The 500,000,000 IRR default versus the required 50,000,000 toman default is a product/data-contract discrepancy that must be resolved separately. Existing user balances must not be changed to fix a default.

## 5. Additive rollout sequence

### Phase A — evidence and compatibility (read-only)
- Freeze a reviewed pair crosswalk from legacy pair rows to stable pair IDs.
- Produce provider mapping candidates with evidence and ambiguity reasons.
- Confirm quote source semantics and timestamp quality.
- Inventory RLS, table grants, function grants, SECURITY DEFINER search paths, constraints, triggers, and all callers of legacy RPCs.
- No Production writes.

### Phase B — disposable rehearsal only
- Build a disposable PostgreSQL 17 database from a verified schema snapshot.
- Design an additive-only migration separately from this document.
- Rehearse schema creation, constraints, RLS, grants and function privilege tests.
- Seed only synthetic users, pairs, provider mappings and balances.
- Test rollback/restore on the disposable environment; measure locks, duration and index build impact.
- Prove existing legacy workflows still pass unchanged.
- No Production connection strings or secrets in CI.

### Phase C — dual-read observation (future approval required)
- If separately approved, introduce a read-only shadow comparison for canonical pair identity and quote freshness.
- Do not route order placement, reservations, fills, settlement or cancellation to the new adapter.
- Compare legacy pair availability against reviewed canonical eligibility; log differences without changing either side.

### Phase D — limited demo intake (future approval required)
- Only after owner approval of a complete migration and security plan.
- Start with one explicitly approved test cohort and a narrow allowlist of pairs.
- Keep the legacy order path isolated; never allow the same user/order to be submitted to both engines.
- Initially accept orders into a non-executing review queue only. No worker or settlement until separate decisions and tests are complete.
- Provide a tested kill switch that disables new canonical intake without altering legacy orders or cron.

### Phase E — execution and broader cutover (separate approval)
- Not in scope for this plan.
- Requires resolved fees, asset quantums, minimum partial fills, reservation buffer, residual release, retry/dead-letter ceilings, version activation, low-depth classification, provider outage policy and independently reviewed settlement worker.

## 6. Mandatory prototype corrections before any rehearsal

The current prototype is not migration-ready:

1. Market intake hardcodes 100 bps reservation buffer. The approved market slippage ceiling is 50 bps general and 30 bps low-depth. The reservation buffer and fee-inclusive sizing remain unresolved; do not substitute either slippage cap as a reservation buffer.
2. Market quote freshness in the prototype is 60 seconds. Approved order-book freshness is at most 30 seconds with a valid timestamp.
3. The prototype uses a last-price-like `price` field. The policy requires bid/ask and depth evidence to evaluate market slippage. Add a reviewed quote/depth evidence contract before any market order intake.
4. `low_depth` classification source and threshold are unresolved; never accept caller-supplied classification as trusted evidence.
5. User-owned target rows should have explicit `auth.users(id)` foreign keys where appropriate, and ownership consistency must be tested across every related record.
6. RLS policies and table grants must be tested as actual anon/authenticated/service-role roles. RLS alone is not sufficient if broad grants or SECURITY DEFINER RPCs bypass the intended boundary.
7. The ledger immutability design needs explicit role/owner threat review; table owner/superuser can bypass ordinary trigger protections. Define operational ownership and backup/restore controls.
8. Market/limit intake and cancellation functions are SECURITY DEFINER. Review fixed search_path, schema qualification, execute grants, caller identity, lock order, replay semantics, and denial cases before approving any function.
9. Prototype does not define an execution worker; do not infer accepted order = fill, trade, or settlement.
10. Fee rate/asset/rounding, asset settlement quantum, minimum partial fill, reservation sizing/release and retry policy remain owner decisions.

## 7. Required test gates

- Stable pair ID and crosswalk idempotency.
- Duplicate ticker / duplicate provider ID / network collisions rejected.
- Pending or ambiguous provider mappings cannot create tradable quotes.
- Stale, future-dated, mismatched-provider and mismatched-pair quotes fail closed.
- Exact decimal arithmetic, asset scale and rounding boundary tests.
- Limit BUY never fills above limit; Limit SELL never fills below limit.
- Market depth evaluator enforces 50 bps general / 30 bps low-depth and returns policy-review status only; it performs no side effects.
- Two-session reservation race, cancellation race, duplicate idempotency key and retry replay tests.
- Ledger append-only and conservation tests.
- Cross-user IDOR tests for every RPC and row relationship.
- Existing legacy trading, cron, wallet seed and exchange-price ingestion regression suite.
- Production-like backup/restore rehearsal and lock/performance review in disposable environment.

## 8. Approval gates and current state

| Gate | State |
|---|---|
| Read-only live catalog audit | Complete |
| Canonical object compatibility | Blocked: 12 tables and 9 RPC names absent |
| Pair/provider crosswalk | Not started |
| Quote/depth source contract | Not approved |
| Balance semantics reconciliation | Blocked |
| Fee/quantum/reservation decisions | Blocked |
| Disposable additive migration rehearsal | Not started |
| Security/RLS/privilege review | Not started |
| Production migration approval | Not requested; no authorization |
| Adapter activation / worker / deployment | Prohibited pending separate explicit approval |

## 9. Change-control statement

This design does not authorize applying a migration, writing to Production, modifying permissions or policies, enabling the adapter, changing Auth/Cron/Workers, merging a PR, or deploying. The existing legacy system remains the active path. All next implementation work should begin in a disposable PostgreSQL 17 environment and remain branch-only.

## 10. Market intake fail-closed change (2026-12-09)

The disposable SQL prototype's `place_canonical_market_order` is now an explicit fail-closed stub. It raises SQLSTATE `0A000` and cannot create an order, reservation, ledger entry, or outbox event. The previous last-price-based implementation (including its 60-second quote window and hardcoded 100 bps reservation buffer) has been removed from the active fixture.

This is intentional, not a feature regression: the current prototype quote table has only a price and observation timestamp, while the approved market policy requires timestamped bid/ask depth, depth-walk VWAP, a 30-second freshness ceiling, independently verified low-depth classification, and a separately approved fee/reservation policy. The 50/30 bps slippage ceilings are not reservation buffers.

The PostgreSQL rehearsal now asserts that even a fresh synthetic last-price quote cannot pass Market intake and that no Market order or reservation is created. Limit intake remains separately tested. This remains a disposable prototype only; no Production code or database was changed.
