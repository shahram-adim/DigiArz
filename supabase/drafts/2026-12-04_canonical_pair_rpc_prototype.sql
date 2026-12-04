-- Draft-only canonical wallet summary RPC prototype.
-- Apply ONLY in disposable PostgreSQL 17 tests. Never run on Production.
-- Read-only RPC: derives the owner from auth.uid(); accepts no caller-supplied user ID.
CREATE OR REPLACE FUNCTION public.get_my_demo_wallet_summary()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $wallet_summary$
DECLARE
  v_user_id uuid;
  v_balance numeric(50,24) := 0;
  v_reserved numeric(50,24) := 0;
  v_available numeric(50,24) := 0;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT w.balance
    INTO v_balance
    FROM public.canonical_demo_wallets AS w
   WHERE w.user_id = v_user_id;

  v_balance := COALESCE(v_balance, 0);

  SELECT COALESCE(SUM(r.reserved_amount - r.consumed_amount - r.released_amount), 0)
    INTO v_reserved
    FROM public.canonical_order_reservations AS r
   WHERE r.user_id = v_user_id
     AND r.reserved_asset = 'USDT'
     AND r.status IN ('reserved', 'partially_consumed');

  v_available := GREATEST(v_balance - v_reserved, 0);

  RETURN jsonb_build_object(
    'balance_usdt', v_balance::text,
    'reserved_usdt', v_reserved::text,
    'available_usdt', v_available::text,
    'over_reserved', v_reserved > v_balance
  );
END;
$wallet_summary$;

REVOKE ALL ON FUNCTION public.get_my_demo_wallet_summary() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_demo_wallet_summary() TO authenticated;
