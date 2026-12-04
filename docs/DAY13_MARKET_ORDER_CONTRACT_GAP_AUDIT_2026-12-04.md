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

### 1. Request idempotency is asymmetric

The adapter requires a UUID `idempotency_key` for `placeMarketOrder` and sends it as `p_idempotency_key`.

The other placement entrypoints do not accept/send an idempotency key:
- `placeLimitOrder`
- `placeConditionalExit`
- `placeStopLimitOrder`
- `placeStopLimitSell`

The draft `canonical_demo_orders` relation has an owner-scoped unique `(user_id, idempotency_key)` constraint, but the key column is nullable and the browser adapter does not populate it for the other placement paths. Therefore the schema's uniqueness constraint does not currently establish duplicate-request protection for those paths.

**Required gate:** every client-submitted order-creation request needs an owner-scoped request key (or a separately specified equivalent idempotency mechanism), with same-key/same-payload replay returning the original logical result and same-key/different-payload rejected. Conditional and Stop-Limit child creation must also be idempotent independently of request retries.

### 2. RPC contract matrix is stale/incomplete

The source adapter sends `p_idempotency_key` to `place_canonical_market_order`, but the current RPC matrix omits that argument. The matrix must be corrected before any SQL implementation is treated as contract-conformant.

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

- Static audit completed; no code or database behavior changed.
- Concrete contract gaps identified: idempotency coverage across all order-entry paths, stale Market RPC argument matrix, absent write/cancel RPC implementations, and unresolved Market execution/reservation semantics.
- Do not implement order SQL until the contract and acceptance tests explicitly cover all placement paths, replay behavior, concurrency, rollback, ledger conservation and owner isolation.
- PR #77 remains Draft/open/unmerged; canonical adapter remains absent from the live `index.html`.
- No Production SQL, migration, schema, data, Auth/RLS/ACL, Cron, Worker, order-engine, wallet, balance or permission changes.

## Next safe action

Revise the design contract and isolated tests so all placement requests have explicit idempotency behavior, then specify the pending-vs-immediate Market execution policy and reservation/fee rules. Keep all rehearsals on disposable PostgreSQL 17. Do not deploy or activate the adapter.
