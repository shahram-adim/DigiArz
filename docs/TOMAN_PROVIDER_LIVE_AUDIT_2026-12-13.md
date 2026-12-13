# Toman provider live audit — 2026-12-13

Status: evidence recorded; neither provider is approved for runtime activation by this audit.

## Execution evidence

- Repository: `shahram-adim/DigiArz`
- Pull request: #94 — remains open and Draft.
- Commit tested: `93c406f16164cc7779575c1ac183a47807af8f16`
- GitHub Actions run: `49127984257` (`Exact decimal tests`, run #4641)
- Job: `exact-decimal`
- Result: job completed successfully (all 28 steps passed). The live-contract step is an evidence-gathering check; its success does not mean every provider passed the tradability gate. The optional Production catalog join was skipped because the required environment variables were not configured; no Production catalog was queried.

## Bit24 public markets

- Public endpoint: `https://pro.bit24.cash/api/v3/markets`
- No API key was used.
- Four pages returned 351 market records.
- 175 priced IRT market rows represented 175 unique base symbols; no duplicate rows were observed.
- The public response's `is_active` field was missing on all priced IRT rows (`activity flag values: ["missing"]`).
- Raw fractional scale reached 16 digits and all 175 rows had more than 10 raw fractional digits, but zero had more than 10 non-trailing fractional digits. This is an observation about returned formatting, not a documented price tick-size contract.
- Decision: keep Bit24 fail-closed. Price presence and unique symbols do not establish that a market is active/tradable. Do not infer activity from missing fields or substitute authenticated/private API data.

## Kifpool

- Public GraphQL response contained 1,219 coins; 1,218 had `priceSellIRT`.
- The exact JSON numeric-token parser preserved the raw numeric tokens as strings.
- Precision audit: maximum fractional scale 21; 281 values had more than 10 fractional digits after trailing-zero removal.
- Samples included binary-float-like values such as `395112.72660000005`, `448904.07399999996`, and `7273.8481679999995`.
- The public REST probes for `BTCIRT` and `BTCUSDT` could not resolve `api.kifpool.io` in the CI environment (`ENOTFOUND`). This is a runner DNS limitation, not evidence of provider outage.
- The optional Production catalog join was skipped because `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY` were not configured in this run.
- Decision: keep Kifpool fail-closed. No rounding, guessed tick-size, or price publication is permitted until an authoritative per-market precision contract is established.

## Required evidence to reopen either gate

### Bit24
1. A public, unauthenticated market field or official public documentation that unambiguously identifies active/tradable IRT markets.
2. Exact market identity and quote-currency mapping.
3. Authoritative price and amount tick sizes, plus a fresh two-sided order book if the feed is to support tradability.

### Kifpool
1. An authoritative per-market price tick-size/precision contract for `priceSellIRT`, or a documented exact decimal-string REST source.
2. A controlled network-enabled public probe that can resolve and validate the documented endpoint.
3. Unique canonical asset matching and fresh two-sided market data before any tradability claim.

## Safety boundary

This audit records evidence and adds an isolated read-only CI contract check only. It does not authorize Production writes, schema migrations, deployment, cron/worker changes, order-engine changes, private API access, or provider runtime activation. PR #94 must remain open, Draft, and unmerged.
