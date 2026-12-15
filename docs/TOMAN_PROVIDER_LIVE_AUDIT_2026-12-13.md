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

## Follow-up verification — CI run #4647 (2026-12-14)

- The workflow maintenance update is now exercised by a completed green run: `actions/checkout@v5` and `actions/setup-node@v7` ran on Node.js 24, with `package-manager-cache: false`. The prior Node.js 20 deprecation warning is no longer present in this run's setup steps.
- Node test suite: 114 passed, 0 failed. All database integration and concurrency steps completed successfully, including Limit worker/cancel races, TP/SL races, Stop-Limit trigger/cancel races, parent/child lifecycle, captured Production worker retry regression, and atomic Toman history writer concurrency.
- Bit24 public read-only probe: 351 markets across 4 pages; 175 priced IRT markets and 175 unique symbols, no duplicates. The activity flag remains missing on all observed rows. Precision audit: max raw fractional scale 16, 175 raw values over 10 places, but zero significant values over 10 places. Public contract probe passed; activity/tradability remains unproven, so provider stays blocked.
- Kifpool GraphQL read-only probe: 1,219 coins, 1,218 with `priceSellIRT`. Updated precision audit: 300 of 1,218 sampled values have more than 10 significant fractional digits; maximum significant scale 20. Samples include floating-point-looking tails such as `231968.72209999998` and `36474.553100000005`. REST probes for `BTCIRT` and `BTCUSDT` still fail before HTTP because the runner cannot resolve `api.kifpool.io` (`ENOTFOUND`); this is a runner DNS limitation, not proof of provider outage.
- Kifpool matched-catalog precision reconciliation remains skipped because CI has no `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY`; no Production catalog was queried and no secrets were added.
- These are read-only evidence updates. CI green status does not establish provider tradability or authorize activation, merge, deployment, migrations, Production changes, Cron/Worker changes, or order-engine changes.

## Provider decision after run #4647

- **Bit24: blocked** — explicit public activity/tradability evidence is still absent.
- **Kifpool: blocked** — precision/tick-size remains unverified and the observed values exceed the supported significant scale; do not round, truncate, or guess.
- PR #94 remains open, Draft, and unmerged.

## Kifpool documentation cross-check — 2026-12-14

- The currently indexed Kifpool developer quickstart documents one unauthenticated REST ticker example for `BTCUSDT`, returning `price` as a decimal string. It does not document an IRT market example, market-list/tradability metadata, price tick size, quantity step size, or the precision contract for GraphQL `priceSellIRT`.
- This documentation therefore does not validate the observed GraphQL IRT price precision and cannot be used to infer an executable IRT market. The sample is evidence only for the documented BTCUSDT ticker shape, not a provider-wide contract.
- The quickstart also contains example credential-like strings in its illustrative authentication section; they were not used, copied into project configuration, or treated as real credentials.
- Sources reviewed: Kifpool developer documentation home (`https://docs.kifpool.io/`) and quickstart (`https://docs.kifpool.io/blog/api-quickstart.html`).
- Decision unchanged: Kifpool remains blocked/fail-closed pending authoritative documentation or a verified public contract for IRT market identity, bid/ask or executable order book, tick/lot sizes, and exact price precision.

## Latest live CI verification — run #4649 (2026-12-14)

This section records the actual read-only provider output from the latest completed run on PR HEAD `f579185977b245946f7c92a9f631428b0cfcb50b` and supersedes earlier provider sample counts where they differ.

- GitHub Actions run `49224195526` completed SUCCESS. The `exact-decimal` job completed SUCCESS; 114 Node tests passed and 0 failed. The PostgreSQL schema-widening rehearsal, atomic rollback/lock-timeout checks, Market/Limit/Stop-Limit/TP-SL lifecycle and concurrency tests, captured Production-function regression rehearsal, and atomic Toman history-writer concurrency check all passed in isolated CI.
- Bit24 public `/api/v3/markets`: 351 markets across 4 pages; 175 priced IRT rows, 175 unique symbols, no duplicate rows. Activity flag values were `missing` for all priced IRT rows. Raw fractional scale reached 16, but zero prices had more than 10 significant non-trailing fractional digits. The public read-only contract probe passed; absence of an authoritative public activity flag still blocks tradability approval. The separate authenticated SDK endpoint/schema remains inapplicable to this public endpoint.
- Kifpool GraphQL: 1,219 coins; 1,218 had `priceSellIRT`. This run sampled 1,218 prices and found 279 values with more than 10 significant fractional digits; maximum significant scale was 21. Example raw values include `295034.91479999997`, `232230.16079999998`, and `81793.60919999999`. REST probes for `BTCIRT` and `BTCUSDT` could not resolve `api.kifpool.io` from the GitHub runner (`ENOTFOUND`); this is a runner DNS limitation, not evidence of provider outage. Matched-catalog reconciliation was skipped because no Supabase environment variables were configured; no Production catalog or secrets were accessed.
- Provider contract checks passing means the read-only probes and fail-closed assertions ran successfully. It does not mean either provider passed its tradability gate.

### Decision after run #4649

- **Bit24: blocked** — no authoritative public activity/tradability signal; do not infer tradability from price presence.
- **Kifpool: blocked** — precision/tick-size contract remains unverified and sampled values exceed supported significant scale; do not round, truncate, or guess.
- PR #94 remains Open, Draft, and Unmerged. No Production, Cron/Worker, deployment, migration, or order-engine changes were performed.

## Latest HEAD verification — CI run #4650 (2026-12-14)

- Tested PR HEAD: `1fb80b97def196a3d0d373e03a96ba7fa52f2b00`.
- GitHub Actions run `49224848100` completed SUCCESS. The `exact-decimal` job completed successfully; Node test suite: 114 passed, 0 failed. Exact-decimal arithmetic, PostgreSQL upsert and migration rehearsals, Market/Limit/Stop-Limit/TP-SL lifecycle and concurrency regressions, history-writer concurrency, and read-only provider contract checks all completed successfully.
- Bit24 public `/api/v3/markets`: 351 markets across 4 pages; 175 priced IRT rows / 175 unique symbols. Activity flag remains missing on all priced IRT rows. Maximum raw fractional scale 16; 175 values have more than 10 raw fractional digits, but zero have more than 10 significant non-trailing fractional digits. The separate authenticated SDK schema is not applicable to this public endpoint; Bit24 remains blocked.
- Kifpool GraphQL: 1,219 coins; 1,218 have `priceSellIRT`. This run found 294 of 1,218 sampled values with more than 10 significant fractional digits (maximum significant scale 21). Public REST probes for `BTCIRT` and `BTCUSDT` failed before HTTP because the runner could not resolve `api.kifpool.io` (`ENOTFOUND`); this is a runner DNS limitation, not evidence of provider outage. Kifpool remains fail-closed; no rounding, truncation, or inferred tick size is allowed.
- The live contract job validates read-only probes and fail-closed behavior only; it does not establish tradability or authorize provider activation. PR #94 remains Open / Draft / Unmerged. No Production writes, migrations, deployment, secrets, Cron/Worker changes, or order-engine actions were performed.


## Documentation gate and latest HEAD verification — 2026-12-15

- PR HEAD verified: `e8f509788c2214a64c76998dd9c8c6a16d507b20`.
- GitHub Actions run `49506558293` (`Exact decimal tests`) completed SUCCESS; its only reported job completed SUCCESS. The workflow's live-provider checks remain read-only contract/fail-closed checks, not provider activation approval.
- Kifpool first-party docs rechecked: `https://docs.kifpool.io/`, `https://docs.kifpool.io/blog/api-quickstart.html`, and `https://docs.kifpool.io/blog/rate-limits.html`. The concrete unauthenticated quickstart example remains a BTCUSDT ticker with a decimal-string `price`; it does not specify the GraphQL `priceSellIRT` precision/tick-size contract, IRT order book, or bulk IRT snapshot. The Free-tier page states 60 REST requests/minute and 2 WebSocket connections. These limits inform capacity planning only and do not clear the precision/tradability gate.
- Bit24 official public documentation was rechecked at `https://docs.bit24.cash/`. No authoritative public-v3 schema was located that establishes an active/tradable flag or tick/lot precision for the unauthenticated `/api/v3/markets` feed. The third-party SDK's `is_active` and decimal-count fields remain inapplicable evidence for that public endpoint.
- Direct documentation-tool fetches of `https://api.kifpool.io/v2/exchange-info` and `https://pro.bit24.cash/api/v3/markets` were inaccessible in the documentation browser; this is a tooling-access limitation, not evidence of endpoint failure or provider outage.
- Decision unchanged: Bit24 and Kifpool remain blocked/fail-closed. Do not infer activity, round/truncate Kifpool values, or claim tradability without authoritative per-market metadata and fresh two-sided executable market evidence.
- PR #94 remains Open / Draft / Unmerged. No Production reads/writes, secrets, migrations, deployments, Cron/Worker changes, or order-engine changes were performed in this documentation update.


## Latest HEAD verification — 2026-12-15 (run 49509636171)

- Current PR HEAD: `8ca7e0b2aed3ed78d9e13d816be3f26d4a983321`.
- GitHub Actions run `49509636171` (`Exact decimal tests`) completed SUCCESS for this exact HEAD. The `exact-decimal` job completed successfully; all 25 primary steps passed, including exact-decimal/browser integration, PostgreSQL arithmetic and Toman upsert regressions, disposable schema-widening preflight/rollback/lock-timeout rehearsals, isolated Market/Limit/Stop-Limit/TP-SL lifecycle checks, two-session cancellation/trigger race tests, atomic Toman history-writer concurrency, and read-only live Bit24/Kifpool provider contract checks.
- This CI success confirms the workflow and fail-closed checks ran successfully. It does not prove either provider is tradable or clear the documented provider gates.
- Provider decisions are unchanged: Bit24 remains blocked pending authoritative public active-market and tick/lot precision evidence; Kifpool remains blocked pending an authoritative IRT `priceSellIRT` precision/tick-size contract and independently verifiable executable two-sided data. No rounding, truncation, or inferred market status is permitted.
- PR #94 remains Open / Draft / Unmerged. No Production reads or writes, secrets, migrations, deployments, Cron/Worker changes, or order-engine changes were performed for this verification.


## Official Bit24 API documentation clarification — 2026-12-15

- First-party documentation at `https://docs.bit24.cash/` explicitly documents the authenticated market-list endpoint `GET https://rest.bit24.cash/pro/capi/v2/markets?quote_coin_symbol=IRT&page=1&per_page=40`; it requires the `X-BIT24-APIKEY` header and is limited to 250 requests/minute.
- The documented market-list response includes `base_coin_decimal`, `quote_coin_decimal`, `each_price`, and canonical base/quote symbols. The documentation defines the decimal fields as the number of decimal places, not as an explicit price tick-size/lot-step contract; do not equate decimal places with an executable tick-size without confirmation.
- The same first-party documentation's authenticated asset-list endpoint `GET /asset/capi/v1/wallet/assets` shows nested `markets[]` entries with `base_coin_symbol`, `quote_coin_symbol`, and `is_active` (example values include IRT and USDT markets). This validates the schema concept used by the existing `parseBit24ActiveMarkets()` helper, but it does not make these fields available on the unauthenticated public v3 feed.
- The currently wired DigiArz `fetchBit24()` still calls only the unauthenticated public `/api/v3/markets` endpoint and does not call either authenticated endpoint. Therefore the public adapter remains correctly fail-closed.
- Safe next step requires explicit approval for a dedicated least-privilege/read-only Bit24 API key and permission to store it as a secret; no key was requested, created, used, or added. Even with that approval, verify the key's permissions, response schema, market activity, price/amount precision, and fresh two-sided order book before enabling the provider.
- This discovery narrows the Bit24 blocker: an official authenticated market/asset schema exists, but no approved credential path is currently available. It does not clear the runtime activation gate.
- First-party source: `https://docs.bit24.cash/` (sections “اطلاعات دارایی” and “لیست بازارها”; the docs state that API calls require `X-BIT24-APIKEY`).
- No Production changes, secrets, private API calls, migrations, deployment, Cron/Worker changes, or order-engine changes were performed. PR #94 remains Open/Draft/Unmerged.


## Kifpool Testnet and credential-scope clarification — 2026-12-15

- The first-party Kifpool Best Practices page explicitly recommends testing against `https://testnet-api.kifpool.io` before production use. The page does not document a testnet market-data schema, IRT market coverage, GraphQL `priceSellIRT`, or price/amount tick-size semantics.
- The first-party API quickstart documents one unauthenticated public ticker example for `BTCUSDT`, with `price` represented as a decimal string. It also describes selecting Read access when creating an API key and warns against putting secrets in public code. The credential-like values shown in the page are illustrative and were not used.
- The first-party Best Practices page says Read-only access does not require Trade permission and recommends a separate API key per service. This supports a least-privilege design if authenticated Kifpool data is ever needed; it does not justify creating or using a key now.
- Decision: no testnet probe was run from this research pass, no Kifpool key was created or used, and no endpoint schema was inferred from the generic Testnet recommendation. Keep Kifpool fail-closed until a documented or independently verified IRT price contract, exact precision/tick-size, canonical market identity, and fresh two-sided market data are available.
- Sources: `https://docs.kifpool.io/blog/best-practices.html` and `https://docs.kifpool.io/blog/api-quickstart.html`.
- No code/runtime changes, secrets, Production changes, migrations, deployment, Cron/Worker changes, or order-engine actions. PR #94 remains Open/Draft/Unmerged.


## Bitpin live probe and Production catalog reconciliation — 2026-12-15

- GitHub Actions run #4685 on HEAD `0b10b0ad794a198d9fedbe2a0eb40d679f22a826` completed SUCCESS. Its read-only public Bitpin probe validated five distinct IRT order books: `BTC_IRT`, `ACNON_IRT`, `ADA_IRT`, `ANTON_IRT`, and `APEX_IRT`. The probe explicitly reported `canonicalProductionCatalogMapping=NOT_CHECKED` and `providerRuntime=DISABLED`; this is endpoint/book evidence only, not approval to publish prices.
- A subsequent read-only Production SELECT against `exchange_asset_observations` found **zero Bitpin observations overall** (grouped counts returned no `bitpin` row). Therefore none of the five probed markets currently has an authoritative Bitpin catalog mapping in Production.
- Cross-exchange symbol lookups are not sufficient substitutes for Bitpin identity: `BTC` is ambiguous in Bit24; `ADA` has matched rows in other exchanges (and duplicate Bit24 observations); `ACNON` is matched in Kifpool to `accenture-ondo-tokenized-stock`; `APEX` is matched in Tabdeal to `apex-token-2`; `ANTON` had no observation in the queried catalog results. These are leads only and must not be auto-copied to Bitpin.
- Current Production catalog totals from the same read-only audit: AbanTether 950 observations / 732 active matched; Bit24 351 / 291; EXIR 59 / 15; Kifpool 1,272 / 1,122; Nobitex 358 / 263; OMPFinex 482 / 0; Tabdeal 1,149 / 335; Wallex 373 / 279. Bitpin is absent.
- Decision: keep Bitpin runtime disabled until its own exchange observations are created/reconciled through the separately authorized catalog workflow, and each market passes canonical identity, active status, precision/tick-size, freshness, and two-sided-book checks. No Production rows were inserted or updated; no migration, deployment, Cron/Worker or order-engine change was made.
- PR #94 remains Open / Draft / Unmerged. CI success does not authorize catalog writes or provider activation.
