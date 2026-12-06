# Kifpool catalog → demo tradability gate (2026-12-06)

## Decision

Do **not** bulk-enable Kifpool observations in `public.demo_trading_pairs` yet.

The live, read-only Production audit found a large catalog gap, but no fresh quote evidence for the missing assets. A catalog match or a non-null USD/Toman reference price is not proof that the demo market has a usable, current execution price.

## Observed Production counts

Snapshot queried on 2026-12-06 (read-only):

| Check | Result |
|---|---:|
| Active Kifpool IRT market observations | 1,122 |
| Distinct matched canonical IDs | 1,121 |
| Already enabled in demo pairs | 395 |
| Matched canonical IDs missing from enabled demo pairs | 726 |
| Missing candidates with a positive USD reference price | 726 |
| Missing candidates with a positive Toman reference price | 716 |
| Missing candidates updated in the last 30 minutes | 0 |
| Missing candidates updated in the last 5 minutes | 0 |
| Candidate symbols passing `^[A-Z0-9]{2,15}$` | 714 |
| Candidate symbols failing that format | 12 |
| Existing pair-symbol collisions among candidates | 1 |
| Symbol-format-valid candidates without a pair-symbol collision | 713 |

The 713 figure is a **symbol/catalog preflight count only**. It is not an approved tradable count. All 726 candidates had stale `crypto_assets.last_updated` timestamps (>30 minutes at audit time), so none passed the freshness gate.

## Why automatic insertion is unsafe

- `demo_trading_pairs.quote_asset` is constrained to `USDT`.
- `demo_trading_pairs.pair_symbol` must match `^[A-Z0-9]{2,15}USDT$`.
- `pair_symbol` is the primary key and `base_coingecko_id` is unique.
- Kifpool observations are IRT-quoted. A Kifpool IRT listing does not itself provide a fresh USDT execution quote for the demo pair.
- `crypto_assets.current_price_usd` and `price_toman` are reference fields, not by themselves an execution-price feed. In this snapshot, all candidate rows were stale.
- Do not invent symbols for the 12 one-character bases or silently resolve the BB pair-symbol collision.

## Required gate before any pair is enabled

A candidate may be proposed for enablement only when all checks pass:

1. Exactly one active Kifpool observation maps to a canonical `coingecko_id`.
2. The canonical asset row exists and is active.
3. The selected pair symbol is valid, unique, and has no collision.
4. A supported provider supplies a positive, independently verified quote for the exact base/quote market.
5. The execution quote is fresh (target ≤ 60 seconds), with provider timestamp and source recorded.
6. Spread, minimum notional, quantity/price increments, and market status are validated.
7. The demo order path reads that same validated quote and fails closed when stale or absent.
8. Unit, provider-contract, and disposable-PostgreSQL tests pass before a separately approved migration.

Until then, keep these 726 assets in discovery/reconciliation state, not enabled trading pairs.

## Reproducible read-only SQL

```sql
with candidates as (
  select distinct on (o.coingecko_id)
    o.coingecko_id,
    upper(o.base_symbol) as symbol
  from public.exchange_asset_observations o
  where o.exchange = 'kifpool'
    and o.match_status = 'matched'
    and o.is_active
    and o.quote_symbol = 'IRT'
    and o.coingecko_id is not null
    and not exists (
      select 1
      from public.demo_trading_pairs p
      where p.base_coingecko_id = o.coingecko_id
        and p.is_enabled
    )
  order by o.coingecko_id, o.last_seen_at desc
)
select
  count(*) as candidates,
  count(*) filter (where a.current_price_usd > 0) as has_usd_reference,
  count(*) filter (where a.price_toman > 0) as has_toman_reference,
  count(*) filter (
    where a.last_updated >= now() - interval '30 minutes'
  ) as fresh_within_30m,
  count(*) filter (where c.symbol ~ '^[A-Z0-9]{2,15}$') as valid_symbol,
  count(*) filter (
    where c.symbol ~ '^[A-Z0-9]{2,15}$'
      and not exists (
        select 1 from public.demo_trading_pairs p
        where p.pair_symbol = c.symbol || 'USDT'
      )
  ) as no_pair_symbol_collision
from candidates c
join public.crypto_assets a on a.coingecko_id = c.coingecko_id;
```

This file is an audit/design artifact only. It performs no writes and is not a Production migration. No Cron, order engine, Supabase permissions, or Production data were changed.


## Provider implementation and CI dependency (2026-12-06)

A read-only GitHub source review confirmed that the open Draft PR #76, based on `main`, contains:
- `supabase/functions/refresh-toman-market-prices/index.ts`: a Kifpool GraphQL fetch requesting up to 2,000 coins, loading the active uniquely matched Kifpool catalog in paginated reads, and passing the result through the exact-decimal parser.
- `supabase/functions/refresh-toman-market-prices/approved-providers.mjs`: the Kifpool adapter, which accepts only uniquely matched canonical symbols and positive `priceSellIRT` values.
- `tests/toman-approved-providers.test.js`: deterministic tests for exact decimal handling, matched-only Kifpool mapping, malformed payload rejection, and refresh authorization order.

This implementation is present in the Draft branch only. It is not evidence that the same code is deployed to Supabase Production, and it does not prove a fresh quote for the 726 stale candidates. Do not deploy or activate pairs based on source presence alone.

PR #81 is intentionally based on the provider integration branch so its diff remains documentation-only. The repository's existing `exact-decimal-tests.yml` pull-request trigger is restricted to PRs targeting `main`; therefore GitHub reports zero workflow runs and zero check runs for PR #81's current head. This is an expected trigger-scope limitation, not a passing test result. PR #76's exact current head `d9948a4f2457cece7b780547d967daa7f18972ff` received fresh GitHub Actions run #3969 (ID `47561621109`) on 2026-12-05: **SUCCESS**, with the single `exact-decimal` job and all listed steps completed successfully, including deterministic tests, live read-only Bit24/Kifpool provider contracts, PostgreSQL regressions, and disposable-PostgreSQL rollout rehearsals. This validates the tested branch head only; it is not Production deployment, live freshness proof for all 726 candidates, or approval to enable pairs.

Next safe gate: obtain a fresh CI result for PR #76's exact head, then separately verify provider quote freshness and order-path compatibility. No Production deployment, pair activation, migration, Cron change, or order-engine change is authorized by this audit.


## Kifpool quote semantics — execution blocker confirmed

A source-level review of the exact PR #76 head confirms that `parseKifpoolCoins` reads Kifpool's `priceSellIRT` field and writes it as a positive Toman reference price. The normalized row explicitly sets both `bid_toman` and `ask_toman` to `null`. The provider adapter does not preserve a provider event timestamp or a Kifpool bid/ask book in this normalized row; `fetched_at` is the collector's fetch time.

Therefore the current Kifpool adapter provides a freshly fetched **single reference/side price**, not a verified two-sided executable quote with spread. A recent collector timestamp alone cannot satisfy the execution gate. Do not treat `priceSellIRT` as a validated USDT execution quote or enable Kifpool-only pairs from this feed.

Required next engineering work is a separately reviewed adapter contract that can prove the exact trading market and quote denomination, preserve provider timestamps where available, expose bid and ask (or explicitly classify one-sided markets as non-executable), and verify that the demo order path consumes the same freshness-gated price source. Keep catalog discovery and price display separate from tradability.
