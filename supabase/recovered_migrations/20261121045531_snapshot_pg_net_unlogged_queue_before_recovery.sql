-- RECOVERED SOURCE ONLY — DO NOT PLACE IN supabase/migrations OR REPLAY.
-- Authoritative statement text copied read-only from public project gfoaubfilhttnwjykaox
-- supabase_migrations.schema_migrations version 20261121045531, name snapshot_pg_net_unlogged_queue_before_recovery.
-- Recovered 2026-12-01. This file is evidence for reconciliation, not deployment input.

CREATE TABLE private.digiarz_pg_net_queue_backup_20261121 AS
SELECT clock_timestamp() AS captured_at, q.*
FROM net.http_request_queue q;

CREATE TABLE private.digiarz_pg_net_response_backup_20261121 AS
SELECT clock_timestamp() AS captured_at, r.*
FROM net._http_response r;
