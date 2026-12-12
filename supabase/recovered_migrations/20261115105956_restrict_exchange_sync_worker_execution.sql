-- RECOVERED SOURCE ONLY — DO NOT PLACE IN supabase/migrations OR REPLAY.
-- Authoritative statement text copied read-only from public project gfoaubfilhttnwjykaox
-- supabase_migrations.schema_migrations version 20261115105956, name restrict_exchange_sync_worker_execution.
-- Recovered 2026-12-01. This file is evidence for reconciliation, not deployment input.

revoke all on function public.request_iran_exchange_asset_sync() from public, anon, authenticated;
revoke all on function public.request_bit24_exchange_sync() from public, anon, authenticated;
revoke all on function public.process_iran_exchange_asset_sync() from public, anon, authenticated;
revoke all on function public.process_bit24_exchange_sync() from public, anon, authenticated;
