-- RECOVERED SOURCE ONLY — DO NOT PLACE IN supabase/migrations OR REPLAY.
-- Authoritative statement text copied read-only from public project gfoaubfilhttnwjykaox
-- supabase_migrations.schema_migrations version 20261121050216, name temporarily_throttle_exchange_asset_processors_20261121.
-- Recovered 2026-12-01. This file is evidence for reconciliation, not deployment input.

select cron.alter_job(14, schedule := '1,31 * * * *');
select cron.alter_job(16, schedule := '16,46 * * * *');
