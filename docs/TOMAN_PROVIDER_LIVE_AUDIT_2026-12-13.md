# Toman provider live audit — 2026-12-14 update

Status: evidence recorded; neither provider is approved for runtime activation.

## Execution evidence

- Repository: `shahram-adim/DigiArz`
- Pull request: #94 — remains open and Draft.
- Commit tested: `f0fea0ea360965c367a1f5f548cb99b7b0dfdcc8`
- GitHub Actions run: `49215865702` (`Exact decimal tests`).
- Live provider contract job completed successfully. This means the read-only probes and fail-closed assertions ran; it does not mean either provider passed the activation/tradability gate.
- The optional Production catalog join was skipped because `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY` were not configured. No Production catalog was queried.

## Bit24 public markets

- Public endpoint: `https://pro.bit24.cash/api/v3/markets`; no API key was used.
- Four pages returned 351 market records.
- 175 priced IRT market rows represented 175 unique base symbols; no duplicate rows were observed.
- `is_active` was missing on all 175 priced IRT rows.
- Raw fractional scale reached 16 digits and all 175 rows had more than 10 raw fractional digits; zero had more than 10 non-trailing significant fractional digits.
- The unofficial Python SDK documents a different client surface: `https://rest.bit24.cash`, versioned `pro/capi/{version}/markets`, and an API-key header. Its `MarketInfo` type includes `is_active`, `base_coin_decimal`, and `quote_coin_decimal`. These fields must not be projected onto the unauthenticated public v3 response.
- Decision: keep Bit24 fail-closed. Price presence and unique symbols do not establish an active/tradable market. Do not infer activity or import authenticated/private fields into the public adapter.

## Kifpool

- Public GraphQL response contained 1,219 coins; 1,218 had `priceSellIRT`.
- The exact JSON numeric-token parser preserved the raw numeric tokens as strings.
- Latest precision audit: maximum fractional scale 21; 347 values had more than 10 fractional digits after trailing-zero removal. Samples include float-artifact-looking tails such as `231464.75220000002`, `81842.58720000001`, and `36911.714400000004`.
- REST probes for `BTCIRT` and `BTCUSDT` at `api.kifpool.io` failed DNS resolution in the GitHub runner (`ENOTFOUND`). This is a runner DNS limitation, not evidence of provider outage.
- The currently indexed developer quickstart documents a public decimal-string ticker example for `BTCUSDT`, but does not specify the GraphQL `priceSellIRT` contract, IRT market coverage, or per-market tick size. Documentation provenance/first-party linkage was not independently confirmed.
- Decision: keep Kifpool fail-closed. No rounding, truncation, guessed tick-size, or REST fallback is enabled.

## Required evidence to reopen either gate

### Bit24
1. Authoritative public evidence that unambiguously identifies active/tradable IRT markets.
2. Exact market identity and quote-currency mapping.
3. Authoritative price/amount tick sizes and fresh two-sided order-book evidence before claiming tradability.

### Kifpool
1. Authoritative per-market precision/tick-size contract for `priceSellIRT`, or a documented exact decimal-string REST source.
2. A controlled network-enabled probe that resolves and validates the documented endpoint.
3. Unique canonical asset matching and fresh two-sided market data before any tradability claim.

## Safety boundary

This audit is read-only evidence and isolated CI validation only. It does not authorize Production writes, schema migrations, deployment, cron/worker changes, order-engine changes, private API access, or provider runtime activation. PR #94 must remain open, Draft, and unmerged.


## Latest CI verification — 2026-12-14 (run #4645)

This section supersedes the earlier CI counts above where they differ.

- Tested PR HEAD: `27190132d20558bc007c05f4f08b17c7cbb6b930`.
- GitHub Actions run: `49222057046` (`Exact decimal tests`); job `exact-decimal` completed with SUCCESS.
- Node test suite: 114 passed, 0 failed.
- All 25 primary job steps completed successfully, including exact-decimal/browser integration, PostgreSQL arithmetic and Toman upsert regressions, disposable schema-widening preflight/rollback/lock-timeout rehearsals, isolated Market/Limit/Stop-Limit/TP-SL lifecycle tests, two-session cancellation/trigger race tests, and atomic Toman history-writer concurrency.
- Bit24 public endpoint: 351 markets across 4 pages; 175 priced IRT markets and 175 unique symbols, with no duplicates. The activity flag was `missing` on all priced IRT rows. Precision audit: maximum raw scale 16; 175 values had more than 10 raw fractional digits due to padding, but zero had more than 10 significant non-trailing fractional digits. Public contract probe passed, but the missing public activity signal means the adapter remains fail-closed.
- Kifpool GraphQL: 1,219 coins, 1,218 with `priceSellIRT`. The current audit found 279 of 1,218 sampled prices with more than 10 significant fractional digits (maximum 21), including values consistent with floating-point artifacts such as `231410.83680000002`, `14188.951920000001`, and `170786.38720000003`. The REST probes for `BTCIRT` and `BTCUSDT` could not resolve `api.kifpool.io` (`ENOTFOUND`); this is a runner DNS limitation, not proof of provider outage.
- Kifpool matched-catalog precision audit was skipped because `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY` were not configured in CI. No Production catalog was queried by this CI run, and no secrets were added.
- The live provider contract checks passing means the read-only probes and fail-closed assertions completed; it does not approve either provider for runtime activation or tradability.
- A GitHub runner warning notes that `actions/checkout@v4` and `actions/setup-node@v4` are being forced onto Node.js 24 because Node.js 20 is deprecated. This did not fail the run; it is a maintenance warning, not a provider gate.

## Current provider decision after run #4645

- **Bit24: blocked** — the public feed still has no explicit activity flag. Do not infer active status from a positive price, symbol uniqueness, or the separate authenticated SDK schema.
- **Kifpool: blocked** — the GraphQL price precision/tick-size contract remains unverified; do not round, truncate, or guess a tick size. The documented public REST example does not establish IRT coverage or resolve the runner DNS limitation.
- PR #94 remains open, Draft, and unmerged. CI success is not permission to merge, deploy, migrate, change Cron/Worker behavior, or touch the order engine.
