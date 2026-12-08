-- DRAFT ONLY — DO NOT APPLY TO SUPABASE PRODUCTION.
-- Fix candidate for the confirmed account-deactivation/order-intake race.
--
-- All four user-facing order entrypoints call current_account_is_active():
--   execute_demo_trade, place_limit_order, place_conditional_exit_order,
--   place_stop_limit_order.
-- deactivate_my_account() updates the same profiles row first.
--
-- This replacement makes the shared helper acquire a row lock before returning
-- the active flag. The lock is held until the caller's transaction ends.
-- Consequently order intake and deactivation serialize on profiles(id).
--
-- This file intentionally does not alter ACLs. CREATE OR REPLACE preserves the
-- existing function owner and grants. Review the live ACL fingerprint before
-- any separately approved deployment.
--
-- Required validation before any rollout:
-- 1. Run source-faithful two-session tests for all four entrypoints vs deactivation.
-- 2. Verify no callers depend on STABLE semantics or invoke this helper in a
--    read-only transaction; this function is now VOLATILE by default.
-- 3. Check lock ordering and worker interactions across all financial RPCs.
-- 4. Compare function owner, SECURITY DEFINER, search_path and grants before/after.
-- 5. Confirm the deactivation idempotent/inactive branch still behaves correctly.
--
-- No production changes are made by this draft.

CREATE OR REPLACE FUNCTION public.current_account_is_active()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_is_active boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN false;
  END IF;

  SELECT p.is_active
  INTO v_is_active
  FROM public.profiles AS p
  WHERE p.id = auth.uid()
  FOR UPDATE;

  RETURN COALESCE(v_is_active, false);
END;
$function$;
