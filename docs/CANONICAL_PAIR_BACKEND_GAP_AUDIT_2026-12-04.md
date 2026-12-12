# Canonical pair adapter — backend contract gap audit

Date: 2026-12-04
Scope: repository-source review only; no Supabase connection or Production changes.

## Verified PR scope

PR #77 adds the isolated browser adapter and tests only. It intentionally adds no SQL migration, canonical table, RPC, grant, RLS policy, worker, or UI cutover. The adapter must remain dormant.

## Adapter contract extracted from src/canonical-pair-trading.js

### Tables read by the adapter

- `canonical_demo_pairs`
- `canonical_market_quotes`
- `crypto_assets`
- `canonical_asset_balances`
- `canonical_order_reservations`
- `canonical_demo_orders`
- `canonical_conditional_orders`
- `canonical_stop_limit_orders`
- `canonical_demo_trades`

### RPCs called by the adapter

- `get_my_demo_wallet_summary`
- `place_canonical_market_order`
- `place_canonical_limit_order`
- `place_canonical_conditional_exit`
- `place_canonical_stop_limit_order`
- `place_canonical_stop_limit_sell`
- `cancel_canonical_limit_order`
- `cancel_canonical_conditional_order`
- `cancel_canonical_stop_limit_order`

The adapter also requires authenticated `auth.getUser()` and expects RPC success payloads to include `success: true`.

## Findings and limits

1. PR #77 itself supplies none of the SQL/backend objects above. Its green CI proves isolated adapter/test behavior, not compatibility with deployed Supabase.
2. The checked-in migration inventory and reconciliation report document material source/ledger drift: 55 applied entries were reported in the 2026-11-22 snapshot, 40 local migration files, and 17 applied migrations without local SQL source at that time. The inventory explicitly warns against `supabase db push` or speculative migration-history repair.
3. Existing legacy financial RPCs and tables are not evidence that the canonical `pair_id` contract exists. Do not infer compatibility by similar purpose or names.
4. The 2026-12-04 read-only live fingerprint found 0 of 8 canonical relations and 0 of 9 canonical RPCs. The remote migration ledger contained 59 applied entries; no applied migration name contained `canonical` or `pair_id`.

## CI checkpoint — 2026-12-05

- PR head: `d56a6ae8b137b717be732cf2c9ae493b4bd808b2`.
- Exact-decimal / integration workflow run 47477504305: completed successfully, 34/34 steps, 0 failed.
- Lock-scope workflow run 47477504286: completed successfully.
- The Outbox two-session test now selects the fixture by its unique `event_key`, rather than treating an order identifier as the outbox row identifier.
- The workflow includes disposable PostgreSQL rehearsals for canonical schema/RLS, Outbox claiming, Market intake idempotency, owner-scoped idempotency, provider-native identity mapping, and Toman history concurrency.
- These green checks validate the isolated CI fixtures and adapter contract only. They do not deploy or validate canonical backend objects in Supabase Production.

## Required next gates (no Production execution)

- Reconcile authoritative migration sources and applied-version history before any deployment proposal.
- Specify exact canonical table/RPC contracts, return shapes, constraints, indexes, RLS and grants.
- Expand disposable PostgreSQL rehearsals to cover full ledger invariants, order/cancel/trigger races, rollback and mapping conflict handling.
- Perform an explicitly approved read-only Production fingerprint and compare it with the rehearsed contract.
- Keep adapter unloaded and PR #77 Draft/unmerged until every gate passes and the owner separately authorizes any deployment.

No database, migration ledger, cron, worker, order engine, wallet, balance, user data, or Production permission was changed by this checkpoint.


## Refreshed checkpoint — 2026-12-05 (PR head ad1baba3)

- Exact-decimal workflow run 47477854702: completed successfully, 34/34 steps, 0 failed.
- Stop-Limit lock-scope workflow run 47477854736: completed successfully, 8/8 steps, 0 failed.
- The latest regression fixture explicitly rejects a fresh-looking quote whose provider-native ID is not yet joined to a verified canonical mapping. This is the intended fail-closed behavior, not proof that exchange-native quotes are already supported.
- The disposable mapping rehearsal validates namespace-scoped provider IDs, uniqueness, pair binding, and rejection of pending/disabled mappings. It remains a separate rehearsal schema and is not yet wired into the browser adapter's quote query.
- Current adapter quote eligibility remains CoinGecko-only: provider must be `CoinGecko`, and `provider_asset_id` must equal the pair's `base_coingecko_id`.
- Therefore Iranian exchange-native quote ingestion and automatic provider-native price routing remain incomplete. Do not mark an asset tradable based only on ticker/name matches or the existence of a mapping fixture.

## Exact next implementation slice

1. Add a draft-only canonical provider mapping relation with unique (provider, native asset ID, network) identity, verified status and reviewed-at invariant, and an exact mapping-to-pair composite key.
2. Bind every canonical quote row to that mapping ID and enforce matching pair/provider/native ID with a composite foreign key.
3. Change the adapter quote read to consume only the exact related mapping row in verified state; keep stale, ambiguous, missing, pending and disabled mappings non-tradable.
4. Add adapter tests for a valid Iranian-exchange-native mapping, wrong pair, duplicate identity, provider namespace collision, pending/disabled mapping, and stale quote.
5. Rehearse all changes only in disposable PostgreSQL and CI. Do not add a production migration or enable the adapter in the live page.

The successful CI results above are limited to their named test suites. PR #77 remains Draft/unmerged. No Production database, migration history, cron, worker, order engine, wallet, balance, user data or permissions were changed.


## Provider mapping contract implementation — 2026-12-05

- Added `canonical_provider_asset_mappings` to the draft-only schema prototype. Identity is unique by normalized provider key, provider-native asset ID and network key; mapping rows bind to one canonical `pair_id`.
- Mapping lifecycle is constrained to pending/verified/disabled. Verified rows require `reviewed_at`; non-verified rows must not carry it.
- Canonical quote rows now carry `mapping_id` and use a composite FK to the exact mapping/pair/provider/native-ID tuple. A database trigger rejects quote ingestion unless that exact mapping is verified.
- RLS is enabled on the mapping relation; authenticated users can read verified mappings only. Client writes remain revoked.
- Expanded the canonical schema rehearsal to cover CoinGecko identity through the same mapping contract, a provider-native exchange ID, a same-provider ID on a different network, wrong-pair rejection, and pending/disabled rejection.
- Expanded the standalone provider mapping rehearsal to cover network-scoped identity uniqueness and cross-provider namespace separation.
- These are draft SQL/rehearsal changes only. The browser adapter is deliberately still CoinGecko-only and has NOT yet been changed to join the mapping relation. Native exchange quotes therefore remain non-tradable until the adapter join and its tests are implemented.
- CI triggered on this PR head: Exact Decimal run 47478222660 and Lock Scope run 47478222764. At the time of this note both were in progress; no conclusion is claimed.

Next: resolve any disposable PostgreSQL CI failures, then implement the adapter's verified mapping join and matching positive/negative adapter fixtures. No Production migration or runtime change is authorized by this work.


## Adapter mapping join — 2026-12-05

- `src/canonical-pair-trading.js` now reads the verified provider mapping relation and quote rows in bounded 500-ID chunks. A quote is eligible only when its mapping ID resolves to a verified, reviewed mapping with the exact same pair, normalized provider key and provider-native asset ID.
- CoinGecko retains the additional canonical identity check: its mapped asset ID must equal the pair's `base_coingecko_id`. Other providers can supply native IDs only through an explicitly verified mapping.
- If the mapping is missing, pending, disabled, stale, future-dated, mismatched by pair/provider/native ID, or the price is not an exact decimal string, the pair remains non-tradable. When multiple verified quotes exist for a pair, the adapter chooses the most recently observed matching quote.
- Added adapter fixtures for valid provider-native mapping, missing/unverified mapping, wrong pair, wrong provider and wrong native ID. The test query fixture supplies explicit test-only mappings for legacy quote fixtures.
- Updated canonical Market intake and two-session race SQL fixtures to seed verified mappings before quote insertion. A preceding CI run exposed the first missing fixture at `canonical_market_order_intake_rpc.sql`; the failure was a rehearsal seed omission, not a Production/runtime issue.
- Current PR-head CI after the fixture corrections: Exact Decimal run 47478513193 and Lock Scope run 47478513237 are in progress. No result is claimed until completion.

The browser page remains gated/dormant pending the separate cutover authorization. No Production database, migration, order engine, cron, worker, wallet, balance or permission was changed.
