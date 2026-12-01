# Three-provider scheduled discovery — deployment contract

Status: Draft only. No Production changes have been applied.

## Scope

The dedicated scheduler invocation is restricted in code to exactly:
- Bit24
- Kifpool
- Tabdeal

Manual super-admin invocation retains the existing full-catalog behavior. Scheduler authorization uses a dedicated high-entropy secret, compared fail-closed; it does not grant access to the full catalog.

## Why the legacy SQL path must be retired for these providers

- Legacy Kifpool ingestion treated the `headerCoins` catalog as active IRT markets. The dedicated adapter records catalog-only observations with `quote_symbol = null` and `is_active = false`.
- Legacy Tabdeal ingestion used `dynamic-info`; the dedicated adapter uses `exchangeInfo` and requires `status = TRADING` plus `isSpotTradingAllowed = true`.
- The SQL request function is therefore replaced to stop queueing legacy Tabdeal/Kifpool requests. Other legacy request providers remain unchanged.
- Existing job 13 (request) and job 14 (process) schedules are preserved. A separate job invokes the three-provider Edge Function every ten minutes.

## Secrets

Set these manually in secure Supabase settings; never paste them into chat or commit them:
- Edge Function secret `DIGIARZ_EXCHANGE_SYNC_CRON_SECRET`
- Vault secret `digiarz_exchange_sync_cron_secret` with the exact same random value (minimum 32 characters)
- Optional Edge Function secret `BIT24_API_KEY`

If the Vault cron secret is absent, the SQL job sends no HTTP request. If Bit24's API key is absent, the function reports Bit24 as skipped/error while continuing Kifpool and Tabdeal.

## Gateway security

`supabase/config.toml` disables gateway JWT verification only for this function because the scheduled request is authenticated by its dedicated header. The function itself still fails closed: without the valid scheduler secret, it requires the existing super-admin RPC. Scheduler mode is limited to the three named providers.

## Safety boundaries

- The Edge Function itself only stages observations; it does not create or enable demo pairs. The separate SQL matcher/curation trigger may add verified canonical identities to `admin_market_listings` without enabling a pair.
- Production currently has a separate job 18 that can automatically create demo pairs under its own volume/rank/fresh-price guards. The PR now contains a separate draft to pause that job; this is not applied and requires owner approval.
- Bit24 observations remain inactive until an attributable Spot permission signal is verified.
- Kifpool catalog observations remain inactive and quote-free.
- Tabdeal only marks explicitly Spot-enabled TRADING markets active.
- No Production cron job, order engine, market-price worker, secret, or schema has been changed. The draft cutover plan explicitly pauses legacy Bit24 jobs 15/16 and separately proposes pausing automatic pair-activation job 18; these remain unapplied until owner approval.
- Applying the SQL draft, setting secrets, deploying the function, or scheduling the job requires explicit owner approval.

## Bit24 official API contract verification — 2026-12-01

Official documentation: https://docs.bit24.cash/

The documented market-list endpoint is `GET https://rest.bit24.cash/pro/capi/v2/markets` and requires the `X-BIT24-APIKEY` header. The documentation's example response confirms the adapter's required envelope and pagination fields: `success`, `data.current_page`, `data.total_data`, `data.last_page`, `data.per_page`, `data.has_paginate`, and `data.results`. The documented row shape includes `id`, `market_name`, nested `base_coin` and `quote_coin`, plus margin/bot status objects. It does not document a Spot-permission boolean on this market-list response.

Consequences:
- The v2 endpoint and header are now supported by the exchange's official docs, not just an inferred endpoint.
- The adapter's strict pagination contract and nested base/quote parsing match the documented schema.
- `margin_order_status` and `bot_order_status` must never be interpreted as Spot permission. Until a separately documented Spot signal is found, Bit24 observations stay `is_active=false`.
- The API token is sensitive and the official docs warn that it grants access to the account; never expose it in chat, source control, logs, or observation payloads. The docs support IP allowlisting. No token was read, created, configured, or tested in this work.
- The Edge Function skips Bit24 if `BIT24_API_KEY` is absent; this is the intended fail-closed behavior.

The existing adapter fixture already covers the documented response structure, API-key header, multi-page completeness, Persian base-coin name preservation, and the rule that undocumented Spot fields cannot activate a market.
