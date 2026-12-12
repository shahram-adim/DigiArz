-- REVIEW / REHEARSAL ONLY — NOT A MIGRATION.
-- Production read-only advisor snapshot (2026-12-12) reported 11 auth_rls_initplan
-- findings. This script recreates those policies with initplan-friendly scalar
-- subqueries while preserving roles, commands, ownership predicates, and account
-- activation checks exactly as observed.
--
-- SAFETY: This script deliberately ends in ROLLBACK. It is for a disposable,
-- isolated rehearsal only. Do not remove ROLLBACK or apply to Production.
-- Before any test-project rehearsal, compare pg_policies against the source
-- snapshot below and stop if any policy differs.

BEGIN;

DROP POLICY IF EXISTS "View own profile" ON public.profiles;
CREATE POLICY "View own profile" ON public.profiles
  FOR SELECT TO public
  USING ((SELECT auth.uid()) = id);

DROP POLICY IF EXISTS "Users can view own order reservations" ON public.order_reservations;
CREATE POLICY "Users can view own order reservations" ON public.order_reservations
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can view own asset balances" ON public.asset_balances;
CREATE POLICY "Users can view own asset balances" ON public.asset_balances
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()));

DROP POLICY IF EXISTS "View own orders" ON public.orders;
CREATE POLICY "View own orders" ON public.orders
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()));

DROP POLICY IF EXISTS "View own trades" ON public.trades;
CREATE POLICY "View own trades" ON public.trades
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()));

DROP POLICY IF EXISTS "View own transactions" ON public.transactions;
CREATE POLICY "View own transactions" ON public.transactions
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()));

DROP POLICY IF EXISTS "View own wallet" ON public.wallets;
CREATE POLICY "View own wallet" ON public.wallets
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()));

DROP POLICY IF EXISTS "Users can create own coin reviews" ON public.coin_reviews;
CREATE POLICY "Users can create own coin reviews" ON public.coin_reviews
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()));

DROP POLICY IF EXISTS "Users can update own coin reviews" ON public.coin_reviews;
CREATE POLICY "Users can update own coin reviews" ON public.coin_reviews
  FOR UPDATE TO authenticated
  USING ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()))
  WITH CHECK ((SELECT auth.uid()) = user_id AND (SELECT public.current_account_is_active()));

DROP POLICY IF EXISTS "Users can delete own coin reviews" ON public.coin_reviews;
CREATE POLICY "Users can delete own coin reviews" ON public.coin_reviews
  FOR DELETE TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can report coin reviews" ON public.coin_review_reports;
CREATE POLICY "Users can report coin reviews" ON public.coin_review_reports
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT auth.uid()) = reporter_user_id AND (SELECT public.current_account_is_active()));

-- Read-back checklist for the isolated rehearsal:
-- 1. Compare pg_policies roles/cmd/qual/with_check with the 2026-12-12 snapshot.
-- 2. Verify inactive accounts remain blocked where the original policy blocked them.
-- 3. Verify reservation SELECT remains owner-only even for inactive accounts
--    (the original policy intentionally had no active-account predicate).
-- 4. Verify public coin-review SELECT policy remains unchanged.
-- 5. Run cross-user, anon, active-user, and inactive-user access tests.
-- No production writes, user data changes, grants, indexes, or order-engine changes.

ROLLBACK;
