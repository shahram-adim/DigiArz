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

- No assets or demo trading pairs are auto-enabled by the Edge Function.
- Bit24 observations remain inactive until an attributable Spot permission signal is verified.
- Kifpool catalog observations remain inactive and quote-free.
- Tabdeal only marks explicitly Spot-enabled TRADING markets active.
- No existing cron job, order engine, market-price worker, production secret, or production schema is changed by this PR.
- Applying the SQL draft, setting secrets, deploying the function, or scheduling the job requires explicit owner approval.
