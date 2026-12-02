-- Source-faithful disposable harness for the exact live function snapshot.
-- CI PostgreSQL only. Never execute against Supabase Production.
\set ON_ERROR_STOP on
CREATE SCHEMA IF NOT EXISTS private;
\i supabase/tests/exact_decimal_conditional_exit_setup.sql
\i supabase/tests/fixtures/live_production_function_snapshot_2026-12-02.sql
\i supabase/tests/assert_live_function_snapshot_fingerprints.sql
\i supabase/tests/current_market_rpc_ticker_collision.sql
\i supabase/tests/current_limit_rpc_ticker_collision.sql
\i supabase/tests/current_conditional_rpc_ticker_collision.sql
