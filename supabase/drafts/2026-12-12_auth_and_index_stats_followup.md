# 2026-12-12 follow-up: index statistics and Auth security status

## Test project read-only observations
- `exchange_asset_observations`: pg_stat_user_tables reports 0 live / 0 dead tuples at this snapshot, despite planner reltuples estimate ~4,960 and relation size 8,680 kB. Every listed index has idx_scan=0. These statistics are internally inconsistent/stale or reset and are not suitable evidence for adding/dropping an index.
- `order_reservations`: 0 live / 14 dead tuples, 64 kB; existing `(user_id,status)` index shows 12 scans. The FK advisor finding alone does not justify a composite index for this tiny test relation.
- No index DDL performed. No unused index removed.

## Production security snapshot (read-only)
- Production project currently reports ACTIVE_HEALTHY, PostgreSQL 17.11.0.018.
- Security issues: 2 anon-callable SECURITY DEFINER functions (catalog listing and discovered assets), 23 authenticated-callable SECURITY DEFINER functions, and Auth leaked-password protection disabled.
- Earlier source review found admin guards and ownership checks in relevant RPC bodies, but this is not a substitute for runtime adversarial tests. Do not apply blanket REVOKE: some RPCs are intentionally part of the authenticated application API; admin RPCs need function-by-function privilege/guard verification.
- Auth leaked-password protection cannot be changed via the currently discovered read-only database/advisor actions. No Auth setting was changed.

## Safety
No Production changes, grants, Auth settings, RLS policies, indexes, Cron, workers, or order-engine changes. Next action should be a function-by-function RPC authorization matrix and a dedicated two-account runtime test; any persistent change requires explicit approval.
