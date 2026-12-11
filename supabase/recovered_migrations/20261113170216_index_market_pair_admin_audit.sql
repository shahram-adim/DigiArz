-- RECOVERED APPLIED SOURCE — DO NOT REPLAY.
-- Copied read-only from supabase_migrations.schema_migrations 20261113170216 (20261113183000_index_market_pair_admin_audit).
-- Exact applied statement text; retained separately from supabase/migrations for reconciliation.

CREATE INDEX IF NOT EXISTS market_pair_admin_audit_admin_user_idx
  ON private.market_pair_admin_audit(admin_user_id)
  WHERE admin_user_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS admin_market_listings_added_by_idx
  ON public.admin_market_listings(added_by)
  WHERE added_by IS NOT NULL;