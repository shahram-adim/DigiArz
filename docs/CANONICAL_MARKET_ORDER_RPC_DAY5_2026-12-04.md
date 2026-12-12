# Canonical Market Order RPC — Day 5 Contract Gate

Date: 2026-12-04  
Branch: `port/canonical-pair-mainline-2026-12-04`  
Status: design/contract gate only; no executable order RPC and no Production changes.

## Verified starting point

- The dormant adapter currently calls `place_canonical_market_order(p_pair_id, p_side, p_amount)`.
- The canonical order table has no client request/idempotency key.
- Trade and ledger tables have unique idempotency keys, but those are downstream records and cannot prevent duplicate order creation before a trade exists.
- Market order execution policy is not yet specified at the RPC boundary: whether placement creates a pending order for a worker or fills immediately against a quote, how price movement/slippage is bounded, and how fee rounding is handled.
- Existing wallet summary RPC is validated in disposable PostgreSQL only. The adapter remains dormant.

## Blocking safety decisions

1. **Request idempotency:** require a caller-generated request UUID/key on every order-placement RPC and persist it under a unique owner-scoped constraint. Repeating the same request must return the original order/result and must not reserve funds twice. Reusing the key with different pair/side/amount must fail closed.
2. **Execution semantics:** choose and test one policy:
   - create a pending market order for a separately specified canonical worker; or
   - execute immediately against a server-locked fresh quote with an explicit maximum quote age and slippage policy.
   Do not infer this policy from the UI or from the old order engine.
3. **Reservation amount:** define quote reservation for buys and base reservation for sells, including the fee basis and exact decimal rounding rule. Preserve the existing shared USDT wallet and per-asset base balances.
4. **Atomic accounting:** order row, reservation, and append-only ledger entries must commit or roll back together. The authenticated owner must come only from `auth.uid()`; callers cannot supply a user ID.
5. **Concurrency:** lock the wallet/base-balance row before calculating availability; concurrent duplicate submissions and competing reservations must not overspend. Use a deterministic lock order and bounded conflict behavior.
6. **Quote integrity:** validate enabled canonical `pair_id`, base CoinGecko identity, provider identity, positive numeric quote, and freshness inside the server-side transaction. A client-side quote check is insufficient.
7. **Security:** `SECURITY DEFINER`, fixed safe `search_path`, explicit schema qualification, revoked PUBLIC/anon execute, authenticated-only execute, no direct client writes.

## Day 5 acceptance tests (disposable PostgreSQL 17 only)

- Required request key; malformed key rejected before writes.
- First request creates exactly one order, one reservation and balanced ledger evidence.
- Same owner + same key + same payload returns the original order without extra writes.
- Same owner + same key + changed payload is rejected.
- Different owners may independently use the same key without cross-owner disclosure.
- Insufficient USDT/base balance fails with no partial writes.
- Stale, disabled, mismatched-provider, or invalid quote fails with no partial writes.
- Concurrent duplicate requests produce one logical order and one reservation.
- Concurrent competing orders cannot reserve more than available funds.
- Exact 24-place values remain strings at the adapter boundary.
- Authenticated user cannot read or mutate another owner's rows; anon cannot execute.

## Next implementation sequence

1. Extend the adapter contract and Node tests with a required idempotency key (fail closed if absent).
2. Extend the draft schema with owner-scoped request-key uniqueness.
3. Implement the Market-order SQL RPC only after execution semantics and fee/reservation policy are made explicit in the isolated test harness.
4. Run all existing CI plus new two-session PostgreSQL tests.
5. Keep PR Draft/unmerged and the adapter dormant until the broader canonical lifecycle, migration provenance, independent review, and Production compatibility gates are complete.

No live Supabase, Production migration, deployment, merge, Cron/Worker change, or order-engine modification is authorized by this document.
