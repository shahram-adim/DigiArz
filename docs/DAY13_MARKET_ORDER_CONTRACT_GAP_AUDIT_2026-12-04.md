# DigiArz — Day 13 Market/order RPC contract gap audit

Date: 2026-12-04  
Branch: `port/canonical-pair-mainline-2026-12-04`  
Scope: static source and draft-contract review only. No SQL execution, Production access, migration, worker change, UI activation, or asset import.

## Verified evidence

Reviewed the exact PR #77 branch head after Day 12 CI, including:
- `src/canonical-pair-trading.js`
- `supabase/drafts/2026-12-04_canonical_pair_schema_prototype.sql`
- `supabase/drafts/2026-12-04_canonical_pair_rpc_prototype.sql`
- `docs/CANONICAL_PAIR_RPC_CONTRACT_MATRIX_2026-12-04.md`
- `docs/CANONICAL_MARKET_ORDER_RPC_DAY5_2026-12-04.md`
- `tests/canonical-pair-adapter-isolation.test.js`

## Findings

### 1. Request idempotency — source/test mismatch corrected

At the reviewed source head, all five placement entrypoints already require a UUID `idempotency_key` and forward it as `p_idempotency_key`:
- `placeMarketOrder`
- `placeLimitOrder`
- `placeConditionalExit`
- `placeStopLimitOrder`
- `placeStopLimitSell`

The draft order schema has an owner-scoped unique `(user_id, idempotency_key)` constraint. The gap was in `tests/canonical-pair-rpc-contract.test.js`: its Limit, conditional and Stop-Limit fixtures omitted keys and therefore no longer represented the adapter contract. Updated the fixtures to supply distinct UUID keys, assert exact forwarding for all five RPCs, and assert missing-key rejection for the four non-Market entrypoints.

This verifies only client contract behavior. It does not yet prove server-side same-key/same-payload replay, same-key/different-payload rejection, concurrent duplicate serialization, or idempotent child creation. Those remain backend acceptance gates.

### 2. RPC contract matrix

The current matrix already lists `p_idempotency_key` for all five placement RPCs. The former audit statement that the matrix omitted the Market argument was stale and is withdrawn. The remaining requirement is to keep matrix, adapter, tests and eventual SQL signatures synchronized.

### 3. Backend RPC implementation is not present

The current draft RPC SQL defines only `get_my_demo_wallet_summary()`. The eight write/cancel RPCs expected by the adapter are not implemented in the draft SQL. This is an intentional design boundary, not a reason to synthesize Production changes.

### 4. Execution semantics remain unresolved

The Market-order contract still does not select:
- pending-order handoff to a separately specified worker versus immediate execution against a server-locked quote;
- maximum quote age and slippage/price-movement policy;
- exact buy-side quote reservation including fees/buffer;
- exact sell-side base reservation and partial-fill release policy;
- the settlement rounding rule and relationship to the observed legacy 8-place USDT behavior.

These are product/accounting policy decisions. Do not infer them from UI behavior or choose one silently.

## Day 13 result

- Static source audit completed; isolated Node contract fixtures were corrected to match the already-existing adapter idempotency contract for all five placement paths.
- The matrix already lists `p_idempotency_key` on all five placement RPCs; the earlier claim that the matrix omitted the Market argument was withdrawn.
- Remaining backend gaps: eight write/cancel RPC implementations are absent from the draft SQL, and server-side replay semantics, Market execution policy, quote/slippage, reservations and fee/rounding remain unresolved.
- Do not implement order SQL until the contract and acceptance tests explicitly cover all placement paths, replay behavior, concurrency, rollback, ledger conservation and owner isolation.
- PR #77 remains Draft/open/unmerged; canonical adapter remains absent from the live `index.html`.
- No Production SQL, migration, schema, data, Auth/RLS/ACL, Cron, Worker, order-engine, wallet, balance or permission changes.

## Next safe action

Continue with backend contract design and disposable PostgreSQL acceptance tests for owner-scoped same-key replay, conflicting-payload rejection, concurrent duplicates, atomic reservation/ledger invariants and cancellation/child lifecycle. Product choices for Market execution, quote age/slippage and fee/reservation rounding require explicit owner approval; do not infer them. Do not deploy or activate the adapter.
