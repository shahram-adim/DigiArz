-- DRAFT ONLY — NOT A MIGRATION — DO NOT APPLY TO PRODUCTION.
-- Canonical pair_id order-entry RPCs. These functions intentionally target
-- the isolated canonical tables; legacy ticker-keyed RPCs and workers remain
-- unchanged until the complete lifecycle is implemented and reviewed.
--
-- Implemented here: market buy/sell, limit buy/sell placement, and cancellation.
-- Not implemented here: limit matching worker, TP/SL worker, Stop-Limit
-- activation/execution, refresh worker cutover, UI integration or rollout.

BEGIN;

-- Shared wallet-level escrow invariant: both order engines must use this
-- aggregate while holding the same public.wallets row FOR UPDATE.
CREATE OR REPLACE FUNCTION private.demo_usdt_outstanding_reservations(p_user_id uuid)
RETURNS numeric
LANGUAGE sql
VOLATILE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT
    COALESCE((
      SELECT sum(GREATEST(r.reserved_amount-r.consumed_amount-r.released_amount,0))
      FROM public.order_reservations r
      WHERE r.user_id=p_user_id AND r.asset='USDT' AND r.status='reserved'
    ),0)
    +
    COALESCE((
      SELECT sum(GREATEST(r.reserved_amount-r.consumed_amount-r.released_amount,0))
      FROM public.canonical_order_reservations r
      WHERE r.user_id=p_user_id AND r.reserved_asset='USDT' AND r.status='reserved'
    ),0);
$function$;
REVOKE ALL ON FUNCTION private.demo_usdt_outstanding_reservations(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.demo_usdt_outstanding_reservations(uuid) TO service_role;

CREATE OR REPLACE FUNCTION public.place_canonical_market_order(
  p_pair_id uuid,
  p_side text,
  p_amount numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_side text := pg_catalog.lower(pg_catalog.btrim(p_side));
  v_pair public.canonical_demo_pairs%ROWTYPE;
  v_price numeric;
  v_fee_rate numeric;
  v_gross numeric;
  v_fee numeric;
  v_total numeric;
  v_wallet numeric;
  v_balance numeric;
  v_reserved numeric := 0;
  v_order_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF p_pair_id IS NULL OR v_side IS NULL OR v_side NOT IN ('buy','sell')
     OR p_amount IS NULL OR p_amount <= 0 OR p_amount > 1000000 THEN
    RAISE EXCEPTION 'Invalid canonical market order parameters';
  END IF;

  SELECT * INTO v_pair
  FROM public.canonical_demo_pairs
  WHERE pair_id = p_pair_id AND is_enabled IS TRUE
  FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Canonical trading pair is not enabled'; END IF;

  SELECT q.price INTO v_price
  FROM public.canonical_market_quotes q
  WHERE q.pair_id = p_pair_id
    AND q.provider = 'CoinGecko'
    AND q.observed_at >= now() - interval '1 minute'
    AND q.price > 0
  FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Canonical market quote unavailable or outdated'; END IF;

  -- Keep the established wallet-first lock order used by the current engine.
  SELECT w.balance_usdt INTO v_wallet
  FROM public.wallets w WHERE w.user_id = v_uid FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'User wallet not found'; END IF;

  v_fee_rate := public.get_demo_trading_fee_rate('USDT','taker');
  v_gross := p_amount * v_price;
  v_fee := v_gross * v_fee_rate;

  IF v_side = 'buy' THEN
    v_reserved := private.demo_usdt_outstanding_reservations(v_uid);

    v_total := v_gross + v_fee;
    IF v_wallet - v_reserved < v_total THEN
      RAISE EXCEPTION 'Insufficient available USDT balance';
    END IF;

    UPDATE public.wallets
    SET balance_usdt = balance_usdt - v_total
    WHERE user_id = v_uid AND balance_usdt >= v_total;
    IF NOT FOUND THEN RAISE EXCEPTION 'Insufficient USDT balance'; END IF;
  ELSE
    SELECT b.balance INTO v_balance
    FROM public.canonical_asset_balances b
    WHERE b.user_id = v_uid AND b.coingecko_id = v_pair.base_coingecko_id
    FOR UPDATE;
    IF NOT FOUND THEN v_balance := 0; END IF;

    SELECT COALESCE(sum(r.reserved_amount-r.consumed_amount-r.released_amount),0)
    INTO v_reserved
    FROM public.canonical_order_reservations r
    WHERE r.user_id = v_uid AND r.reserved_asset = 'BASE'
      AND r.reserved_coingecko_id = v_pair.base_coingecko_id
      AND r.status = 'reserved';

    IF v_balance - v_reserved < p_amount THEN
      RAISE EXCEPTION 'Insufficient available canonical asset balance';
    END IF;

    v_total := v_gross - v_fee;
    UPDATE public.canonical_asset_balances
    SET balance = balance - p_amount, updated_at = now()
    WHERE user_id = v_uid
      AND coingecko_id = v_pair.base_coingecko_id
      AND balance >= p_amount;
    IF NOT FOUND THEN RAISE EXCEPTION 'Insufficient canonical asset balance'; END IF;

    UPDATE public.wallets
    SET balance_usdt = balance_usdt + v_total
    WHERE user_id = v_uid;
    IF NOT FOUND THEN RAISE EXCEPTION 'User wallet not found'; END IF;
  END IF;

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES (
    v_uid,p_pair_id,v_pair.base_coingecko_id,v_pair.display_symbol,v_side,
    'market',p_amount,v_price,p_amount,0,'filled'
  ) RETURNING id INTO v_order_id;

  IF v_side = 'buy' THEN
    INSERT INTO public.canonical_asset_balances(user_id,coingecko_id,balance)
    VALUES(v_uid,v_pair.base_coingecko_id,p_amount)
    ON CONFLICT(user_id,coingecko_id)
    DO UPDATE SET balance = public.canonical_asset_balances.balance + EXCLUDED.balance,
                  updated_at = now();
  END IF;

  INSERT INTO public.canonical_demo_trades(
    order_id,user_id,pair_id,base_coingecko_id,display_symbol,side,
    amount,price,fee,quote_amount
  ) VALUES (
    v_order_id,v_uid,p_pair_id,v_pair.base_coingecko_id,v_pair.display_symbol,
    v_side,p_amount,v_price,v_fee,v_total
  );

  INSERT INTO public.transactions(user_id,currency,amount,transaction_type,description)
  VALUES(v_uid,'USDT',v_total,v_side,
    'Canonical demo market '||v_side||' pair_id='||p_pair_id::text);

  RETURN jsonb_build_object(
    'success',true,'order_id',v_order_id,'pair_id',p_pair_id,
    'base_coingecko_id',v_pair.base_coingecko_id,'symbol',v_pair.display_symbol,
    'side',v_side,'amount',p_amount,'price',v_price,'fee',v_fee,
    'total',v_total,'currency','USDT'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.place_canonical_limit_order(
  p_pair_id uuid,
  p_side text,
  p_amount numeric,
  p_limit_price numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_side text := pg_catalog.lower(pg_catalog.btrim(p_side));
  v_pair public.canonical_demo_pairs%ROWTYPE;
  v_fee_rate numeric;
  v_required numeric;
  v_wallet numeric;
  v_balance numeric;
  v_reserved numeric := 0;
  v_reserve_asset text;
  v_reserve_id text;
  v_order_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF p_pair_id IS NULL OR v_side IS NULL OR v_side NOT IN ('buy','sell')
     OR p_amount IS NULL OR p_amount <= 0 OR p_amount > 1000000
     OR p_limit_price IS NULL OR p_limit_price <= 0 THEN
    RAISE EXCEPTION 'Invalid canonical limit order parameters';
  END IF;

  SELECT * INTO v_pair
  FROM public.canonical_demo_pairs
  WHERE pair_id = p_pair_id AND is_enabled IS TRUE
  FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Canonical trading pair is not enabled'; END IF;

  SELECT w.balance_usdt INTO v_wallet
  FROM public.wallets w WHERE w.user_id = v_uid FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'User wallet not found'; END IF;

  v_fee_rate := public.get_demo_trading_fee_rate('USDT','maker');
  IF v_side = 'buy' THEN
    v_reserve_asset := 'USDT';
    v_reserve_id := NULL;
    v_required := p_amount * p_limit_price * (1 + v_fee_rate);

    v_reserved := private.demo_usdt_outstanding_reservations(v_uid);
    IF v_wallet - v_reserved < v_required THEN
      RAISE EXCEPTION 'Insufficient available USDT balance';
    END IF;
  ELSE
    v_reserve_asset := 'BASE';
    v_reserve_id := v_pair.base_coingecko_id;

    SELECT b.balance INTO v_balance
    FROM public.canonical_asset_balances b
    WHERE b.user_id = v_uid AND b.coingecko_id = v_pair.base_coingecko_id
    FOR UPDATE;
    IF NOT FOUND THEN v_balance := 0; END IF;

    SELECT COALESCE(sum(r.reserved_amount-r.consumed_amount-r.released_amount),0)
    INTO v_reserved
    FROM public.canonical_order_reservations r
    WHERE r.user_id = v_uid AND r.reserved_asset = 'BASE'
      AND r.reserved_coingecko_id = v_pair.base_coingecko_id
      AND r.status = 'reserved';
    v_required := p_amount;
    IF v_balance - v_reserved < v_required THEN
      RAISE EXCEPTION 'Insufficient available canonical asset balance';
    END IF;
  END IF;

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES (
    v_uid,p_pair_id,v_pair.base_coingecko_id,v_pair.display_symbol,v_side,
    'limit',p_amount,p_limit_price,0,p_amount,'pending'
  ) RETURNING id INTO v_order_id;

  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
    reserved_coingecko_id,reserved_amount,status
  ) VALUES (
    v_order_id,v_uid,p_pair_id,v_pair.base_coingecko_id,v_reserve_asset,
    v_reserve_id,v_required,'reserved'
  );

  RETURN jsonb_build_object(
    'success',true,'order_id',v_order_id,'pair_id',p_pair_id,
    'symbol',v_pair.display_symbol,'side',v_side,'order_type','limit',
    'amount',p_amount,'limit_price',p_limit_price,
    'reserved_asset',v_reserve_asset,'reserved_asset_id',v_reserve_id,
    'reserved_amount',v_required,'fee_rate',v_fee_rate,'status','pending'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.cancel_canonical_limit_order(p_order_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.canonical_demo_orders%ROWTYPE;
  v_res public.canonical_order_reservations%ROWTYPE;
  v_rows integer;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF p_order_id IS NULL THEN RAISE EXCEPTION 'Order ID is required'; END IF;

  -- Keep the same wallet -> order -> reservation lock order as both workers.
  PERFORM 1 FROM public.wallets w WHERE w.user_id=v_uid FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'User wallet not found'; END IF;

  SELECT * INTO v_order
  FROM public.canonical_demo_orders
  WHERE id = p_order_id AND user_id = v_uid
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Order not found'; END IF;
  IF v_order.order_type <> 'limit'
     OR v_order.status NOT IN ('pending','partially_filled')
     OR v_order.remaining_amount <= 0 THEN
    RAISE EXCEPTION 'Only open canonical limit orders can be cancelled';
  END IF;

  SELECT * INTO v_res
  FROM public.canonical_order_reservations
  WHERE order_id = v_order.id AND user_id = v_uid
  FOR UPDATE;
  IF NOT FOUND OR v_res.status <> 'reserved'
     OR v_res.consumed_amount < 0 OR v_res.released_amount < 0
     OR v_res.consumed_amount + v_res.released_amount > v_res.reserved_amount THEN
    RAISE EXCEPTION 'Canonical order reservation is invalid';
  END IF;

  UPDATE public.canonical_order_reservations
  SET released_amount = reserved_amount - consumed_amount,
      status = 'released', updated_at = now()
  WHERE id = v_res.id AND status = 'reserved';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 1 THEN RAISE EXCEPTION 'Reservation release failed'; END IF;

  UPDATE public.canonical_demo_orders
  SET status = 'cancelled', updated_at = now()
  WHERE id = v_order.id AND user_id = v_uid
    AND status IN ('pending','partially_filled');
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 1 THEN RAISE EXCEPTION 'Order cancellation failed'; END IF;

  RETURN jsonb_build_object(
    'success',true,'order_id',v_order.id,'pair_id',v_order.pair_id,
    'status','cancelled','released_amount',v_res.reserved_amount-v_res.consumed_amount
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.place_canonical_market_order(uuid,text,numeric)
  FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.place_canonical_limit_order(uuid,text,numeric,numeric)
  FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.cancel_canonical_limit_order(uuid)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.place_canonical_market_order(uuid,text,numeric)
  TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.place_canonical_limit_order(uuid,text,numeric,numeric)
  TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.cancel_canonical_limit_order(uuid)
  TO authenticated, service_role;

COMMIT;
