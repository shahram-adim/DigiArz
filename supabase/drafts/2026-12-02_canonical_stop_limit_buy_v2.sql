-- DRAFT ONLY — NOT A MIGRATION — DO NOT APPLY TO PRODUCTION.
-- Canonical Stop-Limit buy + sell support v2.
-- Adds buy-side USDT reservation and creates a side-matched child limit order.
-- Requires canonical demo schema v1, canonical limit worker v1 and
-- canonical conditional/Stop-Limit v1. Existing sell RPC remains as wrapper.

BEGIN;

ALTER TABLE public.canonical_stop_limit_orders
  ADD COLUMN IF NOT EXISTS side text NOT NULL DEFAULT 'sell';

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conrelid='public.canonical_stop_limit_orders'::regclass
      AND conname='canonical_stop_limit_orders_side_check'
  ) THEN
    ALTER TABLE public.canonical_stop_limit_orders
      ADD CONSTRAINT canonical_stop_limit_orders_side_check
      CHECK (side IN ('buy','sell'));
  END IF;
END
$constraint$;

CREATE OR REPLACE FUNCTION public.place_canonical_stop_limit_order(
  p_pair_id uuid,
  p_side text,
  p_amount numeric,
  p_trigger_price numeric,
  p_limit_price numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_uid uuid:=auth.uid();
  v_side text:=pg_catalog.lower(pg_catalog.btrim(p_side));
  v_pair public.canonical_demo_pairs%ROWTYPE;
  v_balance numeric;
  v_reserved numeric:=0;
  v_wallet numeric;
  v_required numeric;
  v_fee_rate numeric;
  v_reserve_asset text;
  v_reserve_id text;
  v_parent_id uuid;
  v_stop_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF p_pair_id IS NULL OR v_side IS NULL OR v_side NOT IN ('buy','sell')
     OR p_amount IS NULL OR p_amount<=0 OR p_amount>1000000
     OR p_trigger_price IS NULL OR p_trigger_price<=0
     OR p_limit_price IS NULL OR p_limit_price<=0 THEN
    RAISE EXCEPTION 'Invalid canonical Stop-Limit parameters';
  END IF;
  IF (v_side='buy' AND p_limit_price<p_trigger_price)
     OR (v_side='sell' AND p_limit_price>p_trigger_price) THEN
    RAISE EXCEPTION 'Invalid Stop-Limit trigger/limit relationship';
  END IF;

  SELECT * INTO v_pair FROM public.canonical_demo_pairs
  WHERE pair_id=p_pair_id AND is_enabled IS TRUE FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Canonical trading pair is not enabled'; END IF;

  IF v_side='sell' THEN
    SELECT b.balance INTO v_balance FROM public.canonical_asset_balances b
    WHERE b.user_id=v_uid AND b.coingecko_id=v_pair.base_coingecko_id FOR UPDATE;
    IF NOT FOUND THEN v_balance:=0; END IF;

    SELECT COALESCE(sum(r.reserved_amount-r.consumed_amount-r.released_amount),0)
    INTO v_reserved FROM public.canonical_order_reservations r
    WHERE r.user_id=v_uid AND r.reserved_asset='BASE'
      AND r.reserved_coingecko_id=v_pair.base_coingecko_id AND r.status='reserved';
    v_required:=p_amount;
    IF v_balance-v_reserved<v_required THEN
      RAISE EXCEPTION 'Insufficient available canonical asset balance';
    END IF;
    v_reserve_asset:='BASE';
    v_reserve_id:=v_pair.base_coingecko_id;
  ELSE
    SELECT w.balance_usdt INTO v_wallet FROM public.wallets w
    WHERE w.user_id=v_uid FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'User wallet not found'; END IF;

    v_fee_rate:=public.get_demo_trading_fee_rate('USDT','maker');
    v_required:=p_amount*p_limit_price*(1+v_fee_rate);
    v_reserved:=private.demo_usdt_outstanding_reservations(v_uid);
    IF v_wallet-v_reserved<v_required THEN
      RAISE EXCEPTION 'Insufficient available USDT balance';
    END IF;
    v_reserve_asset:='USDT';
    v_reserve_id:=NULL;
  END IF;

  INSERT INTO public.canonical_demo_orders(
    user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
    amount,price,filled_amount,remaining_amount,status
  ) VALUES (
    v_uid,p_pair_id,v_pair.base_coingecko_id,v_pair.display_symbol,v_side,
    'stop_limit',p_amount,p_limit_price,0,p_amount,'pending'
  ) RETURNING id INTO v_parent_id;

  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
    reserved_coingecko_id,reserved_amount,status
  ) VALUES (
    v_parent_id,v_uid,p_pair_id,v_pair.base_coingecko_id,v_reserve_asset,
    v_reserve_id,v_required,'reserved'
  );

  INSERT INTO public.canonical_stop_limit_orders(
    parent_order_id,user_id,pair_id,base_coingecko_id,side,
    trigger_price,limit_price,amount
  ) VALUES (
    v_parent_id,v_uid,p_pair_id,v_pair.base_coingecko_id,v_side,
    p_trigger_price,p_limit_price,p_amount
  ) RETURNING id INTO v_stop_id;

  RETURN jsonb_build_object(
    'success',true,'stop_limit_id',v_stop_id,'order_id',v_parent_id,
    'pair_id',p_pair_id,'symbol',v_pair.display_symbol,'side',v_side,
    'trigger_price',p_trigger_price,'limit_price',p_limit_price,
    'amount',p_amount,'reserved_asset',v_reserve_asset,
    'reserved_asset_id',v_reserve_id,'reserved_amount',v_required,'status','pending'
  );
END;
$function$;

-- Backward-compatible sell-only entry point.
CREATE OR REPLACE FUNCTION public.place_canonical_stop_limit_sell(
  p_pair_id uuid,
  p_amount numeric,
  p_trigger_price numeric,
  p_limit_price numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  RETURN public.place_canonical_stop_limit_order(
    p_pair_id,'sell',p_amount,p_trigger_price,p_limit_price
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.process_canonical_stop_limit_orders()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_stop record;
  v_res public.canonical_order_reservations%ROWTYPE;
  v_price numeric;
  v_child_id uuid;
  v_child_reserve numeric;
  v_fee_rate numeric;
  v_rows integer;
  v_triggered integer:=0;
  v_completed integer:=0;
  v_skipped integer:=0;
BEGIN
  IF NOT pg_catalog.pg_try_advisory_xact_lock(739201129) THEN
    RETURN jsonb_build_object('success',true,'message','Another canonical Stop-Limit cycle is running','triggered',0);
  END IF;

  FOR v_stop IN
    SELECT s.id,s.parent_order_id,s.user_id,s.pair_id,s.base_coingecko_id,
           s.side,s.trigger_price,s.limit_price,s.amount,s.child_order_id,s.status,
           o.status AS parent_status
    FROM public.canonical_stop_limit_orders s
    JOIN public.canonical_demo_orders o
      ON o.id=s.parent_order_id AND o.user_id=s.user_id
     AND o.pair_id=s.pair_id AND o.base_coingecko_id=s.base_coingecko_id
     AND o.side=s.side
    JOIN public.canonical_demo_pairs p ON p.pair_id=s.pair_id AND p.is_enabled IS TRUE
    JOIN public.profiles pr ON pr.id=s.user_id AND pr.is_active IS TRUE
    WHERE s.status IN ('pending','child_pending')
    ORDER BY s.created_at,s.id
    FOR UPDATE OF o,s SKIP LOCKED
  LOOP
    IF v_stop.status='child_pending' THEN
      IF EXISTS (
        SELECT 1 FROM public.canonical_demo_orders c
        WHERE c.id=v_stop.child_order_id AND c.user_id=v_stop.user_id
          AND c.status='filled' AND c.remaining_amount=0
      ) THEN
        UPDATE public.canonical_stop_limit_orders
        SET status='filled',updated_at=now()
        WHERE id=v_stop.id AND status='child_pending';
        UPDATE public.canonical_demo_orders
        SET status='filled',filled_amount=amount,remaining_amount=0,updated_at=now()
        WHERE id=v_stop.parent_order_id AND user_id=v_stop.user_id
          AND status IN ('pending','triggered');
        v_completed:=v_completed+1;
      ELSIF EXISTS (
        SELECT 1 FROM public.canonical_demo_orders c
        WHERE c.id=v_stop.child_order_id AND c.user_id=v_stop.user_id
          AND c.status IN ('cancelled','rejected')
      ) THEN
        UPDATE public.canonical_stop_limit_orders
        SET status=CASE WHEN EXISTS (
              SELECT 1 FROM public.canonical_demo_orders c
              WHERE c.id=v_stop.child_order_id AND c.status='rejected'
            ) THEN 'rejected' ELSE 'cancelled' END,
            last_error='Child limit order did not remain active',updated_at=now()
        WHERE id=v_stop.id AND status='child_pending';
        -- Preserve the actual partial fills of the child limit order on its
        -- Stop-Limit parent; the parent is the user-facing lifecycle record.
        UPDATE public.canonical_demo_orders p
        SET filled_amount=LEAST(GREATEST(c.filled_amount,0),p.amount),
            remaining_amount=GREATEST(
              p.amount-LEAST(GREATEST(c.filled_amount,0),p.amount),0
            ),
            status=CASE WHEN c.status='rejected' THEN 'rejected' ELSE 'cancelled' END,
            updated_at=now()
        FROM public.canonical_demo_orders c
        WHERE p.id=v_stop.parent_order_id AND p.user_id=v_stop.user_id
          AND p.status IN ('pending','triggered')
          AND c.id=v_stop.child_order_id AND c.user_id=v_stop.user_id
          AND c.status IN ('cancelled','rejected');
      END IF;
      CONTINUE;
    END IF;

    SELECT q.price INTO v_price FROM public.canonical_market_quotes q
    WHERE q.pair_id=v_stop.pair_id AND q.provider='CoinGecko'
      AND q.provider_asset_id=v_stop.base_coingecko_id
      AND q.observed_at>=now()-interval '1 minute' AND q.price>0
    FOR SHARE;
    IF NOT FOUND OR
       (v_stop.side='buy' AND v_price<v_stop.trigger_price) OR
       (v_stop.side='sell' AND v_price>v_stop.trigger_price) THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    SELECT * INTO v_res FROM public.canonical_order_reservations r
    WHERE r.order_id=v_stop.parent_order_id AND r.user_id=v_stop.user_id
      AND r.pair_id=v_stop.pair_id AND r.base_coingecko_id=v_stop.base_coingecko_id
    FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved'
       OR v_res.consumed_amount<0 OR v_res.released_amount<0
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
      UPDATE public.canonical_stop_limit_orders
      SET attempt_count=attempt_count+1,last_error='Canonical Stop-Limit reservation validation failed',updated_at=now()
      WHERE id=v_stop.id;
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    IF v_stop.side='sell' THEN
      IF v_res.reserved_asset<>'BASE'
         OR v_res.reserved_coingecko_id<>v_stop.base_coingecko_id
         OR v_res.reserved_amount<v_stop.amount THEN
        UPDATE public.canonical_stop_limit_orders
        SET attempt_count=attempt_count+1,last_error='Canonical BASE reservation mismatch',updated_at=now()
        WHERE id=v_stop.id;
        v_skipped:=v_skipped+1; CONTINUE;
      END IF;
      v_child_reserve:=v_stop.amount;
    ELSE
      v_fee_rate:=public.get_demo_trading_fee_rate('USDT','maker');
      v_child_reserve:=v_stop.amount*v_stop.limit_price*(1+v_fee_rate);
      IF v_res.reserved_asset<>'USDT' OR v_res.reserved_coingecko_id IS NOT NULL
         OR v_res.reserved_amount<v_child_reserve THEN
        UPDATE public.canonical_stop_limit_orders
        SET attempt_count=attempt_count+1,last_error='Canonical USDT reservation mismatch',updated_at=now()
        WHERE id=v_stop.id;
        v_skipped:=v_skipped+1; CONTINUE;
      END IF;
    END IF;

    BEGIN
      INSERT INTO public.canonical_demo_orders(
        user_id,pair_id,base_coingecko_id,display_symbol,side,order_type,
        amount,price,filled_amount,remaining_amount,status
      ) VALUES (
        v_stop.user_id,v_stop.pair_id,v_stop.base_coingecko_id,
        (SELECT display_symbol FROM public.canonical_demo_pairs WHERE pair_id=v_stop.pair_id),
        v_stop.side,'limit',v_stop.amount,v_stop.limit_price,0,v_stop.amount,'pending'
      ) RETURNING id INTO v_child_id;

      INSERT INTO public.canonical_order_reservations(
        order_id,user_id,pair_id,base_coingecko_id,reserved_asset,
        reserved_coingecko_id,reserved_amount,status
      ) VALUES (
        v_child_id,v_stop.user_id,v_stop.pair_id,v_stop.base_coingecko_id,
        v_res.reserved_asset,v_res.reserved_coingecko_id,v_child_reserve,'reserved'
      );

      UPDATE public.canonical_order_reservations
      SET released_amount=reserved_amount-consumed_amount,status='released',updated_at=now()
      WHERE id=v_res.id AND status='reserved';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit parent reservation transfer failed'; END IF;

      UPDATE public.canonical_stop_limit_orders
      SET status='child_pending',child_order_id=v_child_id,triggered_at=now(),
          last_error=NULL,updated_at=now()
      WHERE id=v_stop.id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit child link failed'; END IF;

      UPDATE public.canonical_demo_orders
      SET status='triggered',updated_at=now()
      WHERE id=v_stop.parent_order_id AND user_id=v_stop.user_id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit parent transition failed'; END IF;
      v_triggered:=v_triggered+1;
    EXCEPTION WHEN OTHERS THEN
      UPDATE public.canonical_stop_limit_orders
      SET attempt_count=attempt_count+1,last_error=pg_catalog.left(SQLERRM,500),updated_at=now()
      WHERE id=v_stop.id;
      v_skipped:=v_skipped+1;
    END;
  END LOOP;

  RETURN jsonb_build_object('success',true,'triggered',v_triggered,'completed',v_completed,'skipped',v_skipped);
END;
$function$;

REVOKE ALL ON FUNCTION public.place_canonical_stop_limit_order(uuid,text,numeric,numeric,numeric)
  FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.place_canonical_stop_limit_order(uuid,text,numeric,numeric,numeric)
  TO authenticated,service_role;

COMMIT;
