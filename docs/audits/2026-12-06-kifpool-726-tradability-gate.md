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


## Live execution-path and market-price coverage check (2026-12-06)

A second read-only Production query joined the same 726 Kifpool candidates to `market_prices` using the proposed `BASEUSDT` symbol:

| Coverage | Count |
|---|---:|
| Candidate assets | 726 |
| Any matching `market_prices` row | 545 |
| Positive price rows | 545 |
| Positive rows updated within 1 minute | 283 |
| Positive rows updated within 5 minutes | 283 |
| Positive rows updated within 30 minutes | 283 |
| Invalid/non-positive matching rows | 0 |

Source breakdown for the 545 matches:
- CoinGecko: 544 rows, 282 updated within 1 minute.
- Gate.io: 1 row, 1 updated within 1 minute.

**Interpretation:** 283 rows meet the timestamp/positive-number preflight only. The 282 CoinGecko rows are aggregate/reference prices, not proof of a live order book or a specific `BASE/USDT` venue market. The single Gate.io row is not sufficient evidence for the remaining candidates. No candidate is approved for activation from this count alone.

A source review of the demo execution RPC confirms `public.execute_demo_trade` reads `market_prices.price` for the enabled pair symbol and rejects a row older than one minute. It does not read `market_toman_prices`, nor does this RPC itself validate source identity, bid/ask, spread, market status, or order-book depth. Therefore:
- Kifpool IRT reference prices cannot directly serve the engine's USDT pair price.
- The existing Toman feed is a display/reference feed, not the demo execution feed.
- CoinGecko freshness is necessary for the current generic market-price row but is not enough to prove an executable exchange market.
- A safe activation process must verify an exact venue's active `BASE/USDT` market and live quote/book, then confirm the chosen price source is the one the demo engine consumes. Do not broaden the RPC or change the order engine as part of this audit.

Public-source research indicates that some Iranian exchanges expose public order books: Wallex and Nobitex publish bid/ask ticker data; Bitpin, Tabdeal, Exir and Bit24 require a separate order-book lookup for bid/ask; broker-style Kifpool has no public order book in the reviewed exchange matrix. These are discovery leads, not validated DigiArz provider contracts. See:
- https://github.com/sepehr071/iran-crypto-mcp
- https://github.com/nobitex/docs-api/

The immediate safe candidate source is therefore exact-market coverage from existing no-cost venue feeds (starting with Gate.io/KuCoin and the Iranian exchange order-book APIs), not a blanket promotion of all 283 fresh CoinGecko marks.



## Existing venue-price refresh cannot preflight new candidate pairs — 2026-12-06

A fresh read-only Production inspection of `pg_get_functiondef('public.refresh_market_prices()')` confirms a circular dependency in the current discovery-to-trading path:

- The scheduled refresh requests the public KuCoin `/api/v1/market/allTickers` and Gate.io `/api/v4/spot/tickers` feeds.
- When processing either exchange response, it writes a row to `market_prices` only if the exact symbol already exists as an enabled row in `demo_trading_pairs`.
- Consequently, those two existing scheduled feeds cannot populate execution-price rows for the 726 not-yet-enabled Kifpool candidates. Absence of a KuCoin/Gate.io row in `market_prices` is therefore not evidence that the venue lacks the market; it may simply be excluded by the current enabled-pair gate.
- The same live function's CoinGecko branch maps enabled demo pairs and active admin-curated listings. It does not independently prove a venue order book for a discovery candidate.

A repeated read-only join of the 726 candidates to `market_prices` returned:
- CoinGecko: 544 rows, 282 positive rows updated within 60 seconds.
- Gate.io: 1 row, 1 positive row updated within 60 seconds.
- No row: 181 candidates.
- KuCoin: 0 rows in this candidate join.
These are stored-row coverage counts, not complete venue-market coverage. The 282 fresh CoinGecko rows remain reference marks, not verified venue execution quotes.

### Safe next design

Do not remove the enabled-pair filter from the Production refresh function and do not temporarily enable pairs to discover markets. Instead, build a separate, read-only candidate preflight outside the order-price write path:

1. Read the 726 candidate base symbols and canonical IDs without changing Production.
2. Query public venue market metadata to establish exact active `BASE/USDT` listings. Gate.io documents public `GET /spot/tickers`, `GET /spot/currency_pairs`, and `GET /spot/order_book`; KuCoin documents public market-list, Level-1 best-bid/ask ticker, and Level-2 order-book endpoints.
3. Record provider, exact venue symbol, quote currency, active/tradable status, provider event timestamp or response time, best bid/ask, and available depth. Reject stale, one-sided, zero-depth, halted, or ambiguous markets.
4. Compare bid/ask spread and venue minimum quantity/notional and increments against the demo engine's constraints.
5. Keep this report-only. Any future executable feed integration or pair activation requires separate code review, isolated tests, and explicit release approval.

Official public API references reviewed:
- Gate.io Spot API: https://www.gate.com/docs/developers/apiv4/en/spot/
- KuCoin public market API: https://www.kucoin.com/docs-new/api-3470160
- KuCoin market list: https://www.kucoin.com/docs-new/rest/spot-trading/market-data/get-market-list

No Production function, data, pair, Cron, migration, worker, secret, permission, or order-engine setting was changed. This addendum is an audit finding and does not authorize market activation.
