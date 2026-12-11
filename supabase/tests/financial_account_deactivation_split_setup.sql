-- Disposable PostgreSQL 17 only. Reuses the source-faithful account guard fixture.
-- This tests lock primitives and a split deactivation prototype, not a deployable RPC.
\i supabase/tests/financial_account_guard_lock_cycle_setup.sql

CREATE OR REPLACE FUNCTION public.deactivate_profile_only()
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE public.profiles
  SET is_active=false,deactivated_at=now()
  WHERE id='11111111-1111-4111-8111-111111111111' AND is_active IS TRUE;
END;
$$;

-- Simplified idempotent cleanup for the Limit rows in this focused fixture only.
-- It is intentionally a second transaction, called only after profile deactivation commits.
CREATE OR REPLACE FUNCTION public.cleanup_inactive_account_fixture()
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT is_active FROM public.profiles
      WHERE id='11111111-1111-4111-8111-111111111111') IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'cleanup requires a committed inactive profile';
  END IF;

  UPDATE public.order_reservations r
  SET released_amount=r.reserved_amount-r.consumed_amount,
      status=CASE WHEN r.consumed_amount>=r.reserved_amount THEN 'consumed' ELSE 'released' END,
      updated_at=now()
  FROM public.orders o
  WHERE r.order_id=o.id AND r.user_id='11111111-1111-4111-8111-111111111111'
    AND o.user_id=r.user_id AND o.order_type='limit'
    AND o.status IN ('pending','partially_filled')
    AND r.status='reserved'
    AND r.consumed_amount>=0 AND r.consumed_amount<=r.reserved_amount;

  UPDATE public.orders
  SET status='cancelled',remaining_amount=amount-filled_amount
  WHERE user_id='11111111-1111-4111-8111-111111111111'
    AND order_type='limit' AND status IN ('pending','partially_filled');
END;
$$;
