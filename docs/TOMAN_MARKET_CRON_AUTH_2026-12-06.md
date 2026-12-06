# Toman market Cron authentication

The refresh Edge Function supports two authentication paths:

- Interactive callers must still present a valid Supabase user session.
- The scheduled PostgreSQL Cron caller must present the existing `x-digiarz-scheduler-token` header, whose value is compared against the Edge Function secret `DIGIARZ_CRON_SECRET`.

## Required deployment configuration

Before deploying this function version, configure the Edge Function secret `DIGIARZ_CRON_SECRET` to the same value already stored in the database Vault secret `digiarz_cron_secret`. Do not print, commit, or place the secret in SQL migration files, GitHub Actions logs, or client code.

The existing Cron job already sends `x-digiarz-scheduler-token`; no Cron schedule or order-engine change is required. Keep gateway JWT verification enabled. The Cron request must continue to include its existing valid `apikey` and bearer JWT so it passes the Edge gateway before the handler validates the dedicated scheduler token.

## Safe rollout

1. Configure the Edge Function secret without exposing its value.
2. Deploy only `refresh-toman-market-prices` after explicit Production approval.
3. Confirm a scheduled invocation returns HTTP 200 and advances `market_toman_prices.fetched_at`.
4. Confirm ordinary unauthenticated requests still return 401 and a wrong scheduler token is rejected.
5. Do not change the Cron schedule, migrations, or order engine as part of this fix.

This branch contains code and tests only; it does not configure secrets, deploy the function, invoke it, or change Production.
