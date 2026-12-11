# Venue Execution Gate Contract (Design Only)

Status: design contract; not an implementation or production authorization.

## Why this gate is required

The read-only Kifpool preflight found public exchange markets with preliminary live order-book evidence. That result does not make an asset executable inside DigiArz. The current demo execution path is known to require an enabled `demo_trading_pairs` row and a recent `market_prices.price` value, but it does not establish that the price belongs to the venue whose order book and trading rules were checked. A generic reference price (including CoinGecko) or a Toman reference value is not an executable venue quote.

## Non-negotiable fail-closed rules

A demo order must be rejected unless all checks pass for one explicitly selected venue and one exact market symbol:

1. **Venue identity:** the quote, order book, market status, and rule metadata resolve to the same provider + venue market. Never infer a venue from the base symbol alone.
2. **Market status:** provider reports the exact market as enabled for spot trading at the time of the check.
3. **Freshness:** provider event timestamp (not collector fetch time) is present, valid, not in the future, and no older than 60 seconds at execution.
4. **Executable side:** buy uses the venue ask side; sell uses the venue bid side. A midpoint, last price, aggregate index, or Toman reference is not an execution price.
5. **Depth:** available levels on the relevant side cover the requested quantity/notional under the configured slippage policy. Top-of-book presence alone is insufficient.
6. **Spread/slippage:** spread and expected depth-weighted execution price satisfy explicit configured limits. Missing limits must fail closed, not silently default to permissive values.
7. **Venue rules:** minimum/maximum quantity or funds, amount increment, price increment, precision, and any other provider constraints are known and validated before reservation.
8. **Exact arithmetic:** quantity, price, fee, reservation, and cumulative partial-fill calculations use the existing exact-decimal path; no binary floating-point arithmetic for money.
9. **Atomicity/idempotency:** validate the selected venue snapshot and reserve funds in the same transaction boundary as the existing order lifecycle; preserve current idempotency and cancellation/race protections.
10. **Auditability:** persist enough non-secret provenance to identify provider, market symbol, provider event timestamp, quote/book snapshot version or hash, and the applied rule values for each fill.

## Safe rollout sequence

- Keep the existing order engine and Cron untouched while designing and testing.
- Implement an isolated adapter/contract test fixture first; do not activate pairs.
- Test stale/future timestamps, missing timestamps, crossed/empty books, insufficient depth, excessive spread, disabled markets, unknown rules, increments, partial fills, duplicate requests, and cancellation races.
- Run tests against captured provider fixtures and disposable PostgreSQL only.
- Review the actual schema and execution RPC call graph before proposing any migration or production change.
- Only after isolated tests pass, present a separate explicit approval request for any production migration, engine switch, or pair activation.

## Current decision

## Latest public preflight snapshot — CI run 47760792083 / run #4058 (2026-12-07 06:05 UTC)

This read-only artifact supersedes CI #4057 and earlier Kifpool snapshots.

- Input: 727 candidate rows; 713 unique, unambiguous canonical candidates; 14 rejected (12 invalid one-character symbols and two conflicting `catecoin` symbol mappings).
- Venue discovery: 894 exact USDT market records (631 Gate.io and 263 KuCoin); 893 had active-market and positive two-sided-book checks; provider errors: 0.
- Minimum/order-rule metadata was marked known for all 894 records.
- Fresh provider-event timestamps (<=60 seconds): 757 records; all 757 passed the script's preflight checks (494 Gate.io and 263 KuCoin), representing **530 unique canonical assets**. 227 canonical assets passed on both venues; 267 passed only Gate.io and 36 only KuCoin.
- 137 Gate.io records failed provider-event-timestamp freshness; the remaining `ACE_USDT` record also failed active-market and positive two-sided-book checks. Stale records remain blocked.
- KuCoin: all 263 records passed this point-in-time preflight.
- CI run 47760792083 (#4058) completed successfully: all 30 job steps succeeded, including read-only venue preflight and artifact upload. Artifact ID: `16034256338`.
- These are **candidates only**. The report does not prove that an arbitrary requested order size satisfies final spread, slippage, reservation, and fill-provenance requirements. No pair is approved for activation.
- No database writes, migrations, secrets, production permissions, Cron changes, order-engine changes, merges, or deployments were performed.


## Captured-book spread and depth sensitivity — CI run 47760792083 / #4058

Offline analysis of the 757 preflight-passing market snapshots (20 captured levels per side; generated 2026-12-07 06:05:23 UTC). This is a sensitivity study, not a configured execution policy.

- Quoted spread, measured relative to mid-price: 74 markets <=10 bps; 218 <=25 bps; 387 <=50 bps; 536 <=100 bps; 632 <=200 bps. Median spread was about 48.66 bps; 90th percentile about 343.82 bps.
- Simulated quote-notional depth coverage on both sides: for 10 USDT, 757 markets; 100 USDT, 743; 1,000 USDT, 448; 10,000 USDT, 93.
- Sensitivity only: requiring spread <=100 bps and buy-side AND sell-side depth impact <=25 bps for a 100-USDT quote-notional order leaves 303 venue markets (164 Gate.io, 139 KuCoin), representing 209 unique canonical assets.
- Under that same illustrative screen, 100-USDT two-sided depth coverage was 485 Gate.io and 258 KuCoin markets. For 1,000 USDT, only 68 Gate.io and 65 KuCoin markets met the illustrative combined screen.
- The calculations use only the captured 20 levels and exclude fees, latency, reservation/fill lifecycle, future book movement, and any final per-asset/provider rules enforcement. A pass does not guarantee execution and the illustrative 100-bps/25-bps thresholds are not owner-approved production settings.
- Do not activate pairs based on this study. Final spread/slippage policy and eligible order-size tiers require explicit owner review and isolated integration tests.

## Live Production RPC/schema compatibility audit — 2026-12-07

Read-only verification against Supabase Production project `gfoaubfilhttnwjykaox` inspected the live definitions of `execute_demo_trade(text,text,numeric,numeric)`, `place_limit_order(text,text,numeric,numeric)`, and `process_limit_orders()`, plus the columns of `market_prices`, `demo_trading_pairs`, `orders`, and `trades`.

Verified facts:
- `market_prices` exposes only `symbol`, `price`, `source`, and `updated_at`; it has no provider market identity, bid/ask, order-book depth, provider event timestamp, venue rule version, or snapshot hash.
- `demo_trading_pairs` identifies the canonical pair and enabled flag, but has no selected venue or exact venue-market symbol.
- `orders` and `trades` persist the generic pair symbol and execution price, but no venue, provider event timestamp, or order-book snapshot provenance.
- The live `execute_demo_trade` obtains its execution price from one fresh `market_prices.price` row and uses that same scalar for both buy and sell. Its signature still accepts `p_price`, but the body does not use the client-supplied value.
- The live `process_limit_orders` also compares the limit against one fresh `market_prices.price`; it does not consume the new venue adapter or order-book execution gate.

Decision: **do not wire the venue gate into the live RPC by a superficial price substitution**. A correct isolated integration needs a venue-bound quote/book snapshot and trading-rule record, deterministic provider selection, side-specific depth consumption, exact-decimal fill/fee/reservation arithmetic, and persisted fill provenance. The current generic schema cannot represent those facts. Build and test that integration against disposable PostgreSQL fixtures and captured public venue snapshots first; any schema/RPC migration, pair activation, Cron change, or production rollout remains a separate owner-approved action.

This audit executed SELECT-only metadata/function-definition reads. No rows were changed; no migration, grant, Cron, order engine, pair, or user balance was changed.

## Known integration blocker

The audited execution RPC currently checks an enabled demo pair and a fresh `market_prices.price`, but does not validate venue identity, provider bid/ask, order-book depth, spread, market status, or venue trading rules. The adapter must close this gap before a preflight pass can be treated as tradability.


## Updated Kifpool public venue preflight — CI run 47693844666 (2026-12-06 19:51 UTC)

This 2026-12-06 artifact is historical and is superseded by the newer CI #4052 snapshot dated 2026-12-07 above. The figures below must not be treated as the latest preflight result. The run completed successfully and its JSON artifact was downloaded and inspected.

- Input: 727 candidate rows; 713 unique unambiguous candidates; 14 rejected (12 one-character symbols and both rows for the ambiguous `catecoin` mapping).
- Returned venue-market records: 894 (631 Gate.io, 263 KuCoin). Of these, 893 had an active market with a positive two-sided book; one Gate.io record (`endurance` / `ACE_USDT`) was inactive and had no qualifying two-sided book.
- Minimum/order-rule metadata was marked known for all 894 records.
- Fresh provider-event timestamps (<=60 seconds): 739 records; all 739 passed the script's full preflight checks (476 Gate.io and 263 KuCoin), representing 509 unique canonical asset IDs.
- Gate.io: 476 passed; 155 failed. Of those failures, 154 failed only timestamp freshness; the remaining `endurance` record also failed active-market and two-sided-book checks (and was not fresh).
- KuCoin: all 263 records passed this point-in-time preflight.
- Provider errors: zero.

Interpretation and limits:
- The 509 unique IDs are **preflight candidates only**, not approved or activated DigiArz trading pairs. A successful venue snapshot does not yet prove that every future order size meets final execution slippage, reservation, and fill-provenance requirements.
- All stale records and the inactive `ACE_USDT` record remain blocked. The 12 invalid one-character symbols and the two `catecoin` symbol mappings remain rejected.
- This is a point-in-time artifact generated 2026-12-06 19:51 UTC; timestamps must be rechecked immediately before any future execution. The workflow's successful conclusion means the read-only script completed, not that any pair was authorized.
- No Production writes, schema changes, migrations, pair activation, Cron/order-engine changes, merge, or deployment occurred.


## Latest captured-book size-tier sensitivity — CI run 47761469545 / #4059 (2026-12-07 06:11 UTC)

The CI #4059 artifact `kifpool-venue-preflight` (artifact ID `16033734033`) was downloaded and independently analyzed from its JSON payload. This section supersedes the earlier #4058 sensitivity figures above.

- Snapshot: 727 candidate inputs; 713 unique unambiguous candidates; 14 rejected; 894 exact USDT market records; 893 active markets with positive two-sided books; 748 markets with known, fresh provider-event timestamps and passing the script preflight; 520 unique canonical assets represented among those passing markets. Provider errors: zero.
- Provider split among the 748 passing markets: 485 Gate.io and 263 KuCoin.
- For each passing market, the analysis consumed up to the 20 captured levels on each side and simulated quote-notional orders. Buy impact is depth-weighted buy VWAP versus best ask; sell impact is best bid versus depth-weighted sell VWAP. Spread is measured relative to mid-price. No extrapolation beyond captured depth was made.
- Two-sided depth coverage (both buy and sell can fill the requested quote notional): 748 markets at 10 USDT; 748 at 25 USDT; 746 at 50 USDT; 737 at 100 USDT; 666 at 250 USDT; 553 at 500 USDT; 419 at 1,000 USDT.
- Illustrative combined screen (spread <=100 bps AND buy impact <=25 bps AND sell impact <=25 bps): 471 markets / 327 unique assets at 10 USDT; 422 / 293 at 25 USDT; 356 / 245 at 50 USDT; 296 / 200 at 100 USDT; 228 / 156 at 250 USDT; 175 / 124 at 500 USDT; 134 / 98 at 1,000 USDT.
- At the 100-USDT tier, the 296 screened markets split into 162 Gate.io and 134 KuCoin. Two-sided depth coverage at that tier was 478 Gate.io and 259 KuCoin markets.
- The 100-USDT result is therefore **296 venue markets across 200 unique canonical assets**, not an asset-activation list. One canonical asset may have more than one qualifying venue market; venue selection and per-asset trading rules still need deterministic handling.
- This analysis excludes fees, network/API latency, book movement after snapshot, provider outages after capture, reservation/fill lifecycle behavior, and any levels beyond the 20 captured. The artifact is a point-in-time snapshot generated at 2026-12-07T06:11:20.975Z. Freshness must be revalidated at execution.
- The 100-bps spread and 25-bps side-impact limits are illustrative analysis thresholds only, not owner-approved execution settings. A market passing this screen is not guaranteed to execute at that price or size.
- CI #4059 completed successfully: all 26 substantive workflow steps and all cleanup steps succeeded; the job conclusion was success. Artifact ID: `16033734033`.
- No pair is approved for activation. No Production writes, migrations, schema/RPC changes, pair activation, Cron/order-engine changes, merge, or deployment occurred.


## Venue minimum-size and increment audit — CI #4059 artifact (2026-12-07)

A second offline pass over artifact `16033734033` evaluated the captured venue minimums against two-sided depth tiers. This is a metadata completeness audit, not an execution test.

- All 748 preflight-passing market records have a parseable positive minimum base amount and minimum quote amount (and KuCoin min-funds metadata); the preflight reports minimum-rule metadata as known for all 894 matched records.
- After rounding the simulated base quantity down to the reported amount step (KuCoin `base_increment`) or reported decimal precision (Gate.io `amount_precision`), every depth-covered market met its published minimum base and quote amount at each tested quote-notional tier: 748 at 10 USDT; 748 at 25; 746 at 50; 737 at 100; 666 at 250; 553 at 500; 419 at 1,000. These counts are bounded by the captured order-book depth and are not approval to trade.
- Provider rule-field completeness among the 748 passing markets: Gate.io 485/485 had `amount_precision` and `price_precision`, but the captured response did not expose explicit `base_increment` or `price_increment` fields; KuCoin 263/263 had explicit `base_increment` and `price_increment`. The preflight adapter currently preserves Gate.io decimal precision and KuCoin increments separately.
- Therefore the minimum-notional screen is satisfied for these simulated sizes, but a uniform exact step/tick validation is **not yet complete across both venues**. In particular, Gate.io's precision fields must be checked against authoritative order-entry increment/tick semantics before the engine can round and submit safely; never infer a provider increment from a decimal-place count without confirming the venue contract.
- Remaining venue-bound blockers: exact order-entry quantity/price increment semantics for every selected venue, per-symbol max quantity/funds and fee constraints where applicable, a deterministic venue-selection rule, fresh quote/book validation at order time, and persisted fill provenance. These must be implemented and tested in disposable fixtures before any production proposal.
- No pair is approved for activation. No Production writes, migrations, schema/RPC changes, pair activation, Cron/order-engine changes, merge, or deployment occurred.


## Exact order increments mapped into the isolated preflight — 2026-12-07

The preflight adapter now emits explicit `quantity_step` and `price_step` fields, and exposes an `execution_increments_known` check separately from minimum-rule completeness.

- Gate.io documents `amount_precision` as quantity precision and `precision` as price precision. The adapter converts these integer decimal scales to exact decimal quantum strings (for example, scale 4 -> `0.0001`); malformed, missing, negative, or out-of-range scales remain unknown. It also preserves `max_base_amount` and `max_quote_amount`.
- KuCoin documents `baseIncrement` as the quantity step and `priceIncrement` as the price tick; the adapter maps these exact decimal strings directly to `quantity_step` and `price_step`. It separately preserves `quoteIncrement`, `baseMaxSize`, and `quoteMaxSize`.
- Added deterministic fixture assertions for both providers, including the mapped exact increments and the independent completeness flag. CI has not yet been observed for these latest code/test commits; do not treat the mapping as CI-verified until the new workflow completes.
- Provider references: [Gate.io Spot Currency Pairs](https://www.gate.com/docs/developers/apiv4/en/spot/) and [KuCoin Get All Symbols](https://www.kucoin.com/docs-new/rest/spot-trading/market-data/get-all-symbols).
- This closes the documented precision-to-step mapping gap at the metadata-adapter layer only. It does not yet prove private order-entry acceptance, fee handling, market-order semantics, or live execution. Keep all production pairs blocked pending CI and isolated end-to-end order-entry validation.
- No Production writes, migrations, schema/RPC changes, pair activation, Cron/order-engine changes, merge, or deployment occurred.
