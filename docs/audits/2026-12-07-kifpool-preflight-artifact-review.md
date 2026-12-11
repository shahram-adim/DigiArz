# Kifpool venue preflight — 2026-12-07 artifact review

## Scope

Read-only review of workflow run `47906713668`, commit
`9fe1f160999880b9fc13d2b424c7678644eaace8`, artifact
`kifpool-venue-preflight` (generated at `2026-12-07T20:04:50.618Z`).

This report is a discovery/preflight artifact only. It is not an execution quote,
does not authorize pair activation, and must not be used to change Production.

## Verified counts

- Candidate input: 727
- Unique, unambiguous candidates: 727
- Rejected ambiguous/invalid candidates: 0
- Market rows: 916 (645 Gate.io, 271 KuCoin)
- Active USDT markets: 915
- Two-sided order books: 915
- Order books with a known timestamp no older than 60 seconds: 765
- Markets passing every preflight check: 765
- Provider errors: none

Provider breakdown:

| Venue | Market rows | Fresh timestamp checks |
| --- | ---: | ---: |
| Gate.io | 645 | 494 |
| KuCoin | 271 | 271 |

## Failure classification

The 151 Gate.io rows that did not pass the freshness check consist of:

- 150 active markets with a two-sided order book whose provider timestamp
  exceeded the 60-second freshness limit.
- 1 inactive market (`ACE_USDT`) with no order-book result.

The 150 stale timestamps are not missing timestamps and are not provider
request failures. The report records provider timestamps and measured
`quote_age_ms`; examples range from slightly above 60 seconds to several
minutes. The freshness gate is behaving as configured.

## Recommended next diagnostic

Do not relax the 60-second threshold and do not substitute ticker timestamps
for order-book timestamps. A ticker timestamp does not prove that the order
book itself is fresh.

For a follow-up read-only run, capture per-market request start/end times and
provider timestamp age, then compare repeated samples for the stale Gate.io
markets. This will distinguish genuinely quiet books from endpoint timestamp
semantics or request scheduling effects. Keep bounded concurrency and provider
rate limits; only change concurrency after measured latency/rate-limit evidence.

No pair activation, order placement, database write, Supabase migration,
Production change, Cron change, or order-engine change is authorized by this
audit.
