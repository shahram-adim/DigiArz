-- RECOVERED APPLIED SOURCE — DO NOT REPLAY.
-- Copied read-only from supabase_migrations.schema_migrations 20261113162233 (index_conditional_execution_order_reference).
-- Exact applied statement text; retained separately from supabase/migrations for reconciliation.

CREATE INDEX IF NOT EXISTS conditional_orders_execution_order_id_idx ON public.conditional_orders(execution_order_id);