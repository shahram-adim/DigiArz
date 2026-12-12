-- DRAFT ONLY — NOT A MIGRATION — DO NOT APPLY TO PRODUCTION.
-- Canonical pair_id Limit worker v1. Isolated from the legacy ticker worker.
-- Preserves the existing 25% partial-fill cadence, maker fee, one-minute
-- quote freshness, advisory lock, SKIP LOCKED, and reservation accounting.
-- Requires the canonical schema + reviewed source-faithful harness before use.

BEGIN;

CREATE OR REPLACE FUNCTION public.process_canonical_limit_orders()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_candidate record;
  v_order record;
  v_res public.canonical_order_reservations%ROWTYPE;
  v_price numeric;
  v_qty numeric;
  v_gross numeric;
  v_fee numeric;
  v_fee_rate numeric;
  v_quote_delta numeric;
  v_new_filled numeric;
  v_new_remaining numeric;
  v_consumed numeric;
  v_released numeric;
  v_wallet numeric;
  v_usdt_reserved numeric := 0;
  v_balance numeric;
  v_rows integer;
  v_processed integer := 0;
  v_partial integer := 0;
  v_completed integer := 0;
  v_skipped integer := 0;
BEGIN
  IF NOT pg_catalog.pg_try_advisory_xact_lock(739201127) THEN
    RETURN jsonb_build_object('success',true,'message','Another canonical limit cycle is running','processed',0);
  END IF;

  -- Match the live legacy engine's wallet -> order -> reservation lock order.
  -- Candidate discovery is intentionally unlocked; each candidate is revalidated
  -- only after its wallet row has been locked.
  FOR v_candidate IN
    SELECT o.id,o.user_id
    FROM public.canonical_demo_orders o
    JOIN public.profiles pr ON pr.id=o.user_id AND pr.is_active IS TRUE
    WHERE o.order_type='limit'
      AND o.status IN ('pending','partially_filled')
      AND o.remaining_amount > 0
    ORDER BY o.created_at,o.id
  LOOP
    SELECT w.balance_usdt INTO v_wallet
    FROM public.wallets w
    WHERE w.user_id=v_candidate.user_id
    FOR UPDATE;
    IF NOT FOUND THEN v_skipped:=v_skipped+1; CONTINUE; END IF;

    SELECT o.id,o.user_id,o.pair_id,o.base_coingecko_id,o.display_symbol,
           o.side,o.amount,o.price,o.filled_amount,o.remaining_amount,
           q.price AS market_price
    INTO v_order
    FROM public.canonical_demo_orders o
    JOIN public.canonical_demo_pairs p
      ON p.pair_id=o.pair_id
     AND p.base_coingecko_id=o.base_coingecko_id
     AND p.is_enabled IS TRUE
    JOIN public.canonical_market_quotes q
      ON q.pair_id=o.pair_id
     AND q.provider='CoinGecko'
     AND q.observed_at >= now()-interval '1 minute'
     AND q.price > 0
    WHERE o.id=v_candidate.id
      AND o.user_id=v_candidate.user_id
      AND o.order_type='limit'
      AND o.status IN ('pending','partially_filled')
      AND o.remaining_amount > 0
    FOR UPDATE OF o SKIP LOCKED;
    IF NOT FOUND THEN CONTINUE; END IF;

    IF v_order.side NOT IN ('buy','sell')
       OR v_order.amount IS NULL OR v_order.amount<=0 OR v_order.amount>1000000
       OR v_order.price IS NULL OR v_order.price<=0
       OR v_order.filled_amount<0 OR v_order.filled_amount>v_order.amount
       OR v_order.remaining_amount<=0
       OR v_order.filled_amount+v_order.remaining_amount<>v_order.amount
       OR v_order.market_price IS NULL OR v_order.market_price<=0
       OR v_order.market_price>=10000000000000000::numeric
       OR pg_catalog.scale(v_order.market_price)>18
       OR pg_catalog.scale(v_order.amount)>18
       OR pg_catalog.scale(v_order.price)>18 THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    IF (v_order.side='buy' AND v_order.market_price>v_order.price)
       OR (v_order.side='sell' AND v_order.market_price<v_order.price) THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    SELECT * INTO v_res
    FROM public.canonical_order_reservations
    WHERE order_id=v_order.id AND user_id=v_order.user_id
      AND pair_id=v_order.pair_id
      AND base_coingecko_id=v_order.base_coingecko_id
    FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved'
       OR v_res.reserved_amount<=0
       OR v_res.consumed_amount<0 OR v_res.released_amount<0
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    -- Wallet is already locked before the order and reservation rows.
    v_usdt_reserved := private.demo_usdt_outstanding_reservations(v_order.user_id);

    v_qty:=LEAST(v_order.remaining_amount,round(v_order.amount*0.25,18));
    IF v_qty<=0 THEN v_qty:=LEAST(v_order.remaining_amount,0.000000000000000001::numeric); END IF;
    IF v_order.remaining_amount>v_qty
       AND round((v_order.remaining_amount-v_qty)*v_order.market_price,8)<=0 THEN
      v_qty:=v_order.remaining_amount;
    END IF;

    v_gross:=round(v_qty*v_order.market_price,8);
    IF v_qty<=0 OR v_gross<=0 THEN v_skipped:=v_skipped+1; CONTINUE; END IF;
    v_fee_rate:=public.get_demo_trading_fee_rate('USDT','maker');
    v_fee:=round(v_gross*v_fee_rate,8);

    IF v_order.side='buy' THEN
      v_quote_delta:=v_gross+v_fee;
      IF v_res.reserved_asset<>'USDT'
         OR v_res.consumed_amount+v_res.released_amount+v_quote_delta>v_res.reserved_amount
         OR v_quote_delta>9999999999999999.99999999::numeric
         OR v_wallet<v_usdt_reserved THEN
        v_skipped:=v_skipped+1; CONTINUE;
      END IF;
      UPDATE public.wallets SET balance_usdt=balance_usdt-v_quote_delta
      WHERE user_id=v_order.user_id AND balance_usdt>=v_quote_delta;
      IF NOT FOUND THEN v_skipped:=v_skipped+1; CONTINUE; END IF;

      INSERT INTO public.canonical_asset_balances(user_id,coingecko_id,balance)
      VALUES(v_order.user_id,v_order.base_coingecko_id,v_qty)
      ON CONFLICT(user_id,coingecko_id)
      DO UPDATE SET balance=public.canonical_asset_balances.balance+EXCLUDED.balance,
                    updated_at=now();
    ELSE
      v_quote_delta:=v_gross-v_fee;
      IF v_res.reserved_asset<>'BASE'
         OR v_res.reserved_coingecko_id<>v_order.base_coingecko_id
         OR v_res.consumed_amount+v_res.released_amount+v_qty>v_res.reserved_amount
         OR v_quote_delta<=0
         OR v_quote_delta>9999999999999999.99999999::numeric THEN
        v_skipped:=v_skipped+1; CONTINUE;
      END IF;
      SELECT b.balance INTO v_balance
      FROM public.canonical_asset_balances b
      WHERE b.user_id=v_order.user_id
        AND b.coingecko_id=v_order.base_coingecko_id
      FOR UPDATE;
      IF NOT FOUND OR v_balance<v_qty THEN v_skipped:=v_skipped+1; CONTINUE; END IF;

      UPDATE public.canonical_asset_balances
      SET balance=balance-v_qty,updated_at=now()
      WHERE user_id=v_order.user_id
        AND coingecko_id=v_order.base_coingecko_id
        AND balance>=v_qty;
      IF NOT FOUND THEN v_skipped:=v_skipped+1; CONTINUE; END IF;
      UPDATE public.wallets SET balance_usdt=balance_usdt+v_quote_delta
      WHERE user_id=v_order.user_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'Canonical wallet disappeared for order %',v_order.id; END IF;
    END IF;

    v_new_filled:=v_order.filled_amount+v_qty;
    v_new_remaining:=v_order.amount-v_new_filled;
    IF v_new_remaining<0 THEN RAISE EXCEPTION 'Canonical fill exceeds order amount'; END IF;

    INSERT INTO public.canonical_demo_trades(
      order_id,user_id,pair_id,base_coingecko_id,display_symbol,side,
      amount,price,fee,quote_amount
    ) VALUES (
      v_order.id,v_order.user_id,v_order.pair_id,v_order.base_coingecko_id,
      v_order.display_symbol,v_order.side,v_qty,v_order.market_price,v_fee,v_quote_delta
    );

    UPDATE public.canonical_demo_orders
    SET filled_amount=v_new_filled,
        remaining_amount=v_new_remaining,
        status=CASE WHEN v_new_remaining=0 THEN 'filled' ELSE 'partially_filled' END,
        updated_at=now()
    WHERE id=v_order.id AND user_id=v_order.user_id;
    GET DIAGNOSTICS v_rows=ROW_COUNT;
    IF v_rows<>1 THEN RAISE EXCEPTION 'Canonical order update failed'; END IF;

    v_consumed:=v_res.consumed_amount+
      CASE WHEN v_order.side='buy' THEN v_quote_delta ELSE v_qty END;
    v_released:=v_res.released_amount;
    IF v_new_remaining=0 THEN
      v_released:=v_res.reserved_amount-v_consumed;
    END IF;
    UPDATE public.canonical_order_reservations
    SET consumed_amount=v_consumed,
        released_amount=v_released,
        status=CASE WHEN v_new_remaining=0
          THEN CASE WHEN v_consumed>=v_res.reserved_amount THEN 'consumed' ELSE 'released' END
          ELSE 'reserved' END,
        updated_at=now()
    WHERE id=v_res.id AND status='reserved';

    INSERT INTO public.transactions(user_id,currency,amount,transaction_type,description)
    VALUES(v_order.user_id,'USDT',v_quote_delta,
      CASE WHEN v_order.side='buy' THEN 'limit_buy' ELSE 'limit_sell' END,
      'Canonical pair_id limit fill '||v_order.pair_id::text);

    v_processed:=v_processed+1;
    IF v_new_remaining=0 THEN v_completed:=v_completed+1;
    ELSE v_partial:=v_partial+1; END IF;
  END LOOP;

  RETURN jsonb_build_object(
    'success',true,'processed',v_processed,'partial',v_partial,
    'completed',v_completed,'skipped',v_skipped
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.process_canonical_limit_orders() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.process_canonical_limit_orders() TO service_role;

COMMIT;
