-- READ-ONLY RLS BASELINE PROBE — test project only.
-- This validates that the existing authenticated role can execute the current
-- policies and that an unrelated UUID cannot see another user's rows.
-- It does NOT prove cross-user isolation where the tables contain no rows.
-- coin_review_reports is intentionally excluded: authenticated has no SELECT
-- privilege there, which is a separate and currently protective ACL boundary.

BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
                  '00000000-0000-4000-8000-000000000001', true);

SELECT jsonb_object_agg(table_name, visible_rows) AS visibility_probe
FROM (
  SELECT 'profiles'::text AS table_name, count(*) AS visible_rows FROM public.profiles
  UNION ALL SELECT 'order_reservations', count(*) FROM public.order_reservations
  UNION ALL SELECT 'asset_balances', count(*) FROM public.asset_balances
  UNION ALL SELECT 'orders', count(*) FROM public.orders
  UNION ALL SELECT 'trades', count(*) FROM public.trades
  UNION ALL SELECT 'transactions', count(*) FROM public.transactions
  UNION ALL SELECT 'wallets', count(*) FROM public.wallets
  UNION ALL SELECT 'coin_reviews', count(*) FROM public.coin_reviews
) AS visible;

ROLLBACK;

-- Expected with the deliberately unseeded UUID: zero visible rows for all
-- eight tables. Any nonzero count requires investigation before proceeding.
