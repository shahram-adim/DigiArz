-- Disposable PostgreSQL 17 bootstrap from read-only Production catalog (2026-12-07).
-- Exact financial table columns/constraints + live helper/trigger behavior.
-- Test-only; never apply to Supabase or Production.
DO $$ BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role; END IF;
END $$;
CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE TABLE auth.users(id uuid PRIMARY KEY);
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT NULLIF(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
CREATE TABLE public.profiles(id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,email text,created_at timestamptz DEFAULT now(),is_active boolean NOT NULL DEFAULT true,deactivated_at timestamptz);
CREATE TABLE public.demo_trading_fees(quote_asset text PRIMARY KEY,maker_fee_rate numeric NOT NULL,taker_fee_rate numeric NOT NULL,is_enabled boolean NOT NULL DEFAULT true,updated_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.crypto_assets(coingecko_id text PRIMARY KEY,symbol text NOT NULL,name text NOT NULL,image_url text,market_cap_rank integer,current_price_usd numeric,price_toman numeric,price_change_percentage_24h numeric,market_cap_usd numeric,total_volume_usd numeric,last_updated timestamptz,is_active boolean NOT NULL DEFAULT true,created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.demo_trading_pairs(pair_symbol text PRIMARY KEY,base_coingecko_id text NOT NULL REFERENCES public.crypto_assets(coingecko_id),quote_asset text NOT NULL DEFAULT 'USDT',is_enabled boolean NOT NULL DEFAULT true,created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),CONSTRAINT demo_trading_pairs_quote_check CHECK(quote_asset='USDT'),CONSTRAINT demo_trading_pairs_symbol_format CHECK(pair_symbol ~ '^[A-Z0-9]{2,15}USDT$'),CONSTRAINT demo_trading_pairs_unique_base UNIQUE(base_coingecko_id));
CREATE TABLE public.orders(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
 symbol text NOT NULL,side text NOT NULL,order_type text NOT NULL DEFAULT 'market',amount numeric NOT NULL,price numeric,
 status text NOT NULL DEFAULT 'pending',created_at timestamptz DEFAULT now(),filled_amount numeric NOT NULL DEFAULT 0,remaining_amount numeric NOT NULL,
 CONSTRAINT orders_amount_accounting_chk CHECK(filled_amount+remaining_amount=amount),
 CONSTRAINT orders_amount_positive CHECK(amount>0),CONSTRAINT orders_filled_amount_range_chk CHECK(filled_amount>=0 AND filled_amount<=amount),
 CONSTRAINT orders_id_user_id_unique UNIQUE(id,user_id),CONSTRAINT orders_limit_price_required_chk CHECK(order_type<>'limit' OR price IS NOT NULL),
 CONSTRAINT orders_price_positive CHECK(price IS NULL OR price>0),CONSTRAINT orders_remaining_amount_range_chk CHECK(remaining_amount>=0 AND remaining_amount<=amount),
 CONSTRAINT orders_side_check CHECK(side=ANY(ARRAY['buy','sell'])),
 CONSTRAINT orders_status_valid CHECK(status=ANY(ARRAY['pending','partially_filled','triggered','filled','cancelled','rejected'])),
 CONSTRAINT orders_type_valid CHECK(order_type=ANY(ARRAY['market','limit','conditional']))
);
CREATE TABLE public.wallets(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,balance_usdt numeric NOT NULL DEFAULT 200,balance_irr numeric NOT NULL DEFAULT 1000000000,created_at timestamptz DEFAULT now(),CONSTRAINT wallets_nonnegative_balance CHECK(balance_usdt>=0 AND balance_irr>=0));
CREATE TABLE public.asset_balances(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,asset text NOT NULL,balance numeric NOT NULL DEFAULT 0,created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),CONSTRAINT asset_balances_asset_upper CHECK(asset=upper(asset)),CONSTRAINT asset_balances_nonnegative CHECK(balance>=0),CONSTRAINT asset_balances_user_asset_unique UNIQUE(user_id,asset));
CREATE TABLE public.market_prices(symbol text PRIMARY KEY,price numeric NOT NULL,source text NOT NULL,updated_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.transactions(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,currency text NOT NULL,amount numeric NOT NULL,transaction_type text NOT NULL,description text,created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.trades(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
 symbol text NOT NULL,side text NOT NULL,amount numeric NOT NULL,price numeric NOT NULL,created_at timestamptz DEFAULT now(),
 order_id uuid REFERENCES public.orders(id) ON DELETE SET NULL,
 CONSTRAINT trades_amount_positive CHECK(amount>0),CONSTRAINT trades_price_positive CHECK(price>0),
 CONSTRAINT trades_side_valid CHECK(side=ANY(ARRAY['buy','sell']))
);
CREATE TABLE public.order_reservations(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),order_id uuid NOT NULL,user_id uuid NOT NULL,asset text NOT NULL,reserved_amount numeric NOT NULL,released_amount numeric NOT NULL DEFAULT 0,status text NOT NULL DEFAULT 'reserved',created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),consumed_amount numeric NOT NULL DEFAULT 0,
 CONSTRAINT order_reservations_accounting_check CHECK(consumed_amount>=0 AND consumed_amount+released_amount<=reserved_amount),
 CONSTRAINT order_reservations_amount_check CHECK(released_amount<=reserved_amount),
 CONSTRAINT order_reservations_order_user_fk FOREIGN KEY(order_id,user_id) REFERENCES public.orders(id,user_id) ON DELETE CASCADE,
 CONSTRAINT order_reservations_released_amount_check CHECK(released_amount>=0),
 CONSTRAINT order_reservations_reserved_amount_check CHECK(reserved_amount>0),
 CONSTRAINT order_reservations_status_check CHECK(status=ANY(ARRAY['reserved','released','consumed'])));
CREATE UNIQUE INDEX order_reservations_order_unique ON public.order_reservations(order_id);
CREATE FUNCTION public.current_account_is_active() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$ SELECT coalesce((SELECT p.is_active FROM public.profiles p WHERE p.id=auth.uid()),false) $$;
CREATE FUNCTION public.get_demo_trading_fee_rate(p_quote_asset text,p_liquidity_type text) RETURNS numeric LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_rate numeric; BEGIN
 IF p_liquidity_type NOT IN ('maker','taker') THEN RAISE EXCEPTION 'Invalid liquidity type'; END IF;
 SELECT CASE WHEN p_liquidity_type='maker' THEN f.maker_fee_rate ELSE f.taker_fee_rate END INTO v_rate
 FROM public.demo_trading_fees f WHERE f.quote_asset=upper(btrim(p_quote_asset)) AND f.is_enabled IS TRUE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Trading fee is not configured for quote asset %',p_quote_asset; END IF;
 RETURN v_rate;
END $$;
CREATE FUNCTION private.guard_active_account_writes() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE v_active boolean; BEGIN
 SELECT p.is_active INTO v_active FROM public.profiles p WHERE p.id=NEW.user_id FOR SHARE;
 IF coalesce(v_active,false) IS NOT TRUE THEN RAISE EXCEPTION 'Account is inactive; reactivate the account before trading'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER guard_active_account_orders BEFORE INSERT ON public.orders FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
CREATE TRIGGER guard_active_account_trades BEFORE INSERT ON public.trades FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
-- Seed deterministic disposable account, market pair, and 0.1% maker fee.
INSERT INTO auth.users VALUES('20000000-0000-4000-8000-000000000001');
INSERT INTO public.profiles(id,is_active) VALUES('20000000-0000-4000-8000-000000000001',true);
INSERT INTO public.wallets(user_id,balance_usdt,balance_irr) VALUES('20000000-0000-4000-8000-000000000001',1000,0);
INSERT INTO public.crypto_assets(coingecko_id,symbol,name) VALUES('bitcoin','BTC','Bitcoin');
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,quote_asset,is_enabled) VALUES('BTCUSDT','bitcoin','USDT',true);
INSERT INTO public.demo_trading_fees(quote_asset,maker_fee_rate,taker_fee_rate,is_enabled) VALUES('USDT',0.001,0.001,true);
-- Exact read-only Production RPC snapshots captured 2026-11-26; TEST ONLY.
-- place_limit_order md5: 3eab167c47bf8ff2e1705b9f243380ec
-- cancel_limit_order md5: 69360684173b6aabebc5ff4e4de2eed9
-- Read-only Production source snapshot for Stop-Limit QA, captured 2026-11-26.
-- Source: pg_get_functiondef('public.place_limit_order(text,text,numeric,numeric)'::regprocedure).
-- PostgreSQL md5(pg_get_functiondef(...)): 3eab167c47bf8ff2e1705b9f243380ec
-- Verified metadata: owner=postgres; SECURITY DEFINER; search_path=""; EXECUTE anon=false, authenticated=true, service_role=true.
-- TEST FIXTURE ONLY. Never apply this file to Production or treat it as a migration.
CREATE OR REPLACE FUNCTION public.place_limit_order(p_symbol text, p_side text, p_amount numeric, p_limit_price numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_uid uuid;
    v_symbol text;
    v_side text;
    v_base_asset text;
    v_asset text;
    v_wallet_balance numeric := 0;
    v_asset_balance numeric := 0;
    v_reserved_balance numeric := 0;
    v_required_amount numeric := 0;
    v_order_id uuid;
    v_fee_rate numeric;
BEGIN
    v_uid := auth.uid();

    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF NOT public.current_account_is_active() THEN
        RAISE EXCEPTION 'Account is inactive';
    END IF;

    v_symbol := upper(btrim(p_symbol));
    v_side := lower(btrim(p_side));

    IF v_symbol IS NULL
       OR v_symbol !~ '^[A-Z0-9]{2,15}USDT$' THEN
        RAISE EXCEPTION 'Invalid trading symbol';
    END IF;

    IF v_side IS NULL OR v_side NOT IN ('buy', 'sell') THEN
        RAISE EXCEPTION 'Order side must be buy or sell';
    END IF;

    IF p_amount IS NULL OR p_amount <= 0 OR p_amount > 1000000 THEN
        RAISE EXCEPTION 'Invalid order amount';
    END IF;

    IF p_limit_price IS NULL OR p_limit_price <= 0 THEN
        RAISE EXCEPTION 'Invalid limit price';
    END IF;

    v_base_asset := left(v_symbol, length(v_symbol) - 4);

    IF v_base_asset = '' OR v_base_asset = 'USDT' THEN
        RAISE EXCEPTION 'Invalid base asset';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.demo_trading_pairs AS p
        WHERE p.pair_symbol = v_symbol
          AND p.quote_asset = 'USDT'
          AND p.is_enabled IS TRUE
    ) THEN
        RAISE EXCEPTION 'Trading pair is not enabled';
    END IF;

    SELECT w.balance_usdt
    INTO v_wallet_balance
    FROM public.wallets AS w
    WHERE w.user_id = v_uid
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User wallet not found';
    END IF;

    v_fee_rate := public.get_demo_trading_fee_rate('USDT', 'maker');
    IF v_side = 'buy' THEN
        v_asset := 'USDT';
        v_required_amount := p_amount * p_limit_price * (1 + v_fee_rate);

        SELECT COALESCE(
            SUM(GREATEST(
                r.reserved_amount - r.consumed_amount - r.released_amount,
                0
            )),
            0
        )
        INTO v_reserved_balance
        FROM public.order_reservations AS r
        WHERE r.user_id = v_uid
          AND r.asset = v_asset
          AND r.status = 'reserved';

        IF v_wallet_balance - v_reserved_balance < v_required_amount THEN
            RAISE EXCEPTION 'Insufficient available USDT balance';
        END IF;
    ELSE
        v_asset := v_base_asset;

        SELECT COALESCE(ab.balance, 0)
        INTO v_asset_balance
        FROM public.asset_balances AS ab
        WHERE ab.user_id = v_uid
          AND ab.asset = v_asset
        FOR UPDATE;

        IF NOT FOUND THEN
            v_asset_balance := 0;
        END IF;

        SELECT COALESCE(
            SUM(GREATEST(
                r.reserved_amount - r.consumed_amount - r.released_amount,
                0
            )),
            0
        )
        INTO v_reserved_balance
        FROM public.order_reservations AS r
        WHERE r.user_id = v_uid
          AND r.asset = v_asset
          AND r.status = 'reserved';

        IF v_asset_balance - v_reserved_balance < p_amount THEN
            RAISE EXCEPTION 'Insufficient available asset balance';
        END IF;

        v_required_amount := p_amount;
    END IF;

    INSERT INTO public.orders (
        user_id, symbol, side, order_type, amount, price, status,
        filled_amount, remaining_amount
    )
    VALUES (
        v_uid, v_symbol, v_side, 'limit', p_amount, p_limit_price,
        'pending', 0, p_amount
    )
    RETURNING id INTO v_order_id;

    INSERT INTO public.order_reservations (
        order_id, user_id, asset, reserved_amount,
        released_amount, consumed_amount, status
    )
    VALUES (
        v_order_id, v_uid, v_asset, v_required_amount,
        0, 0, 'reserved'
    );

    RETURN jsonb_build_object(
        'success', true,
        'message', 'Limit order placed successfully',
        'order_id', v_order_id,
        'symbol', v_symbol,
        'side', v_side,
        'order_type', 'limit',
        'amount', p_amount,
        'limit_price', p_limit_price,
        'reserved_asset', v_asset,
        'reserved_amount', v_required_amount,
        'fee_rate', v_fee_rate,
        'status', 'pending'
    );
END;
$function$;

-- Read-only Production source snapshot for Stop-Limit QA, captured 2026-11-26.
-- Source: pg_get_functiondef('public.cancel_limit_order(uuid)'::regprocedure).
-- PostgreSQL md5(pg_get_functiondef(...)): 69360684173b6aabebc5ff4e4de2eed9
-- Verified metadata: owner=postgres; SECURITY DEFINER; search_path=""; EXECUTE anon=false, authenticated=true, service_role=true.
-- TEST FIXTURE ONLY. Never apply this file to Production or treat it as a migration.
CREATE OR REPLACE FUNCTION public.cancel_limit_order(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_uid uuid := auth.uid();
    v_order public.orders%ROWTYPE;
    v_rows integer;
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    SELECT *
    INTO v_order
    FROM public.orders
    WHERE id = p_order_id
      AND user_id = v_uid
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order not found';
    END IF;

    IF v_order.order_type <> 'limit' THEN
        RAISE EXCEPTION 'Only limit orders can be cancelled here';
    END IF;

    IF v_order.status NOT IN ('pending', 'partially_filled') THEN
        RAISE EXCEPTION 'Order cannot be cancelled';
    END IF;

    UPDATE public.order_reservations
    SET released_amount = reserved_amount - consumed_amount,
        status = CASE
            WHEN consumed_amount >= reserved_amount THEN 'consumed'
            ELSE 'released'
        END,
        updated_at = now()
    WHERE order_id = p_order_id
      AND user_id = v_uid
      AND status = 'reserved'
      AND consumed_amount >= 0
      AND released_amount >= 0
      AND consumed_amount + released_amount <= reserved_amount;

    GET DIAGNOSTICS v_rows = ROW_COUNT;

    IF v_rows <> 1 THEN
        RAISE EXCEPTION
            'Cannot cancel order: exactly one valid active reservation is required';
    END IF;

    UPDATE public.orders
    SET status = 'cancelled',
        remaining_amount = amount - filled_amount
    WHERE id = p_order_id
      AND user_id = v_uid;

    GET DIAGNOSTICS v_rows = ROW_COUNT;

    IF v_rows <> 1 THEN
        RAISE EXCEPTION 'Order cancellation update failed';
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'order_id', p_order_id,
        'status', 'cancelled',
        'filled_amount', v_order.filled_amount,
        'remaining_amount', v_order.amount - v_order.filled_amount
    );
END;
$function$;


-- Exact read-only Production process_limit_orders() snapshot, captured 2026-11-26.
-- PostgreSQL md5(pg_get_functiondef(...)): 00ab429596fb99392666632967cde9c0
-- Read-only Production source snapshot for Stop-Limit child Limit execution QA, captured 2026-11-26.
-- Source: pg_get_functiondef('public.process_limit_orders()'::regprocedure).
-- PostgreSQL md5(pg_get_functiondef(...)): 00ab429596fb99392666632967cde9c0
-- Verified metadata: owner=postgres; SECURITY DEFINER; search_path=""; EXECUTE anon=false, authenticated=false, service_role=true.
-- TEST FIXTURE ONLY. Never apply this file to Production or treat it as a migration.
CREATE OR REPLACE FUNCTION public.process_limit_orders()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_order RECORD;
    v_reservation RECORD;
    v_market_price numeric;
    v_qty numeric;
    v_gross numeric;
    v_fee numeric;
    v_fee_rate numeric;
    v_total numeric;
    v_net numeric;
    v_remaining numeric;
    v_new_filled numeric;
    v_new_remaining numeric;
    v_consumed numeric;
    v_released numeric;
    v_target_remaining_reserve numeric;
    v_base_asset text;
    v_processed integer := 0;
    v_partial integer := 0;
    v_completed integer := 0;
    v_skipped integer := 0;
    v_rows integer;
BEGIN
    IF NOT pg_catalog.pg_try_advisory_xact_lock(739201126) THEN
        RETURN jsonb_build_object(
            'success', true,
            'message', 'Another execution cycle is running',
            'processed', 0
        );
    END IF;

    FOR v_order IN
        SELECT
            o.id,
            o.user_id,
            o.symbol,
            o.side,
            o.amount,
            o.price,
            o.filled_amount,
            o.remaining_amount
        FROM public.orders AS o
        WHERE o.order_type = 'limit'
          AND o.status IN ('pending', 'partially_filled')
          AND o.remaining_amount > 0
          AND EXISTS (SELECT 1 FROM public.profiles AS p WHERE p.id = o.user_id AND p.is_active IS TRUE)
        ORDER BY o.created_at ASC
        FOR UPDATE SKIP LOCKED
    LOOP
        IF v_order.symbol IS NULL
           OR v_order.symbol !~ '^[A-Z0-9]{2,15}USDT$'
           OR v_order.side IS NULL
           OR v_order.side NOT IN ('buy', 'sell')
           OR v_order.amount IS NULL
           OR v_order.amount <= 0
           OR v_order.price IS NULL
           OR v_order.price <= 0
           OR v_order.remaining_amount IS NULL
           OR v_order.remaining_amount <= 0 THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        v_base_asset := left(v_order.symbol, length(v_order.symbol) - 4);

        IF v_base_asset = '' OR v_base_asset = 'USDT' THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM public.demo_trading_pairs AS p
            WHERE p.pair_symbol = v_order.symbol
              AND p.quote_asset = 'USDT'
              AND p.is_enabled IS TRUE
        ) THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        SELECT mp.price
        INTO v_market_price
        FROM public.market_prices AS mp
        WHERE mp.symbol = v_order.symbol
          AND mp.updated_at >= now() - interval '1 minute';

        IF NOT FOUND OR v_market_price IS NULL OR v_market_price <= 0 THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        IF v_order.side = 'buy' AND v_market_price > v_order.price THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        IF v_order.side = 'sell' AND v_market_price < v_order.price THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        SELECT
            r.id,
            r.user_id,
            r.asset,
            r.reserved_amount,
            r.consumed_amount,
            r.released_amount,
            r.status
        INTO v_reservation
        FROM public.order_reservations AS r
        WHERE r.order_id = v_order.id
        FOR UPDATE;

        IF NOT FOUND
           OR v_reservation.user_id <> v_order.user_id
           OR v_reservation.status <> 'reserved'
           OR v_reservation.reserved_amount <= 0
           OR v_reservation.consumed_amount < 0
           OR v_reservation.released_amount < 0
           OR v_reservation.consumed_amount + v_reservation.released_amount
                > v_reservation.reserved_amount THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        -- Keep the same wallet-first lock order as trade placement.
        PERFORM 1
        FROM public.wallets AS w
        WHERE w.user_id = v_order.user_id
        FOR UPDATE;

        IF NOT FOUND THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        v_remaining := v_order.remaining_amount;
        v_qty := LEAST(v_remaining, v_order.amount * 0.25);

        IF v_qty <= 0 THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        v_gross := v_qty * v_market_price;
        v_fee_rate := public.get_demo_trading_fee_rate('USDT', 'maker');
        v_fee := v_gross * v_fee_rate;

        IF v_order.side = 'buy' THEN
            v_total := v_gross + v_fee;
            v_net := 0;

            IF v_reservation.asset <> 'USDT'
               OR v_reservation.consumed_amount
                  + v_reservation.released_amount + v_total
                  > v_reservation.reserved_amount THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            UPDATE public.wallets
            SET balance_usdt = balance_usdt - v_total
            WHERE user_id = v_order.user_id
              AND balance_usdt >= v_total;

            IF NOT FOUND THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            INSERT INTO public.asset_balances (
                user_id, asset, balance, updated_at
            )
            VALUES (
                v_order.user_id, v_base_asset, v_qty, now()
            )
            ON CONFLICT (user_id, asset)
            DO UPDATE SET
                balance = public.asset_balances.balance + EXCLUDED.balance,
                updated_at = now();
        ELSE
            v_total := 0;
            v_net := v_gross - v_fee;

            IF v_reservation.asset <> v_base_asset
               OR v_reservation.consumed_amount
                  + v_reservation.released_amount + v_qty
                  > v_reservation.reserved_amount THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            UPDATE public.asset_balances
            SET balance = balance - v_qty,
                updated_at = now()
            WHERE user_id = v_order.user_id
              AND asset = v_base_asset
              AND balance >= v_qty;

            IF NOT FOUND THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            UPDATE public.wallets
            SET balance_usdt = balance_usdt + v_net
            WHERE user_id = v_order.user_id;

            IF NOT FOUND THEN
                RAISE EXCEPTION 'Wallet not found for order %', v_order.id;
            END IF;
        END IF;

        v_new_filled := v_order.filled_amount + v_qty;
        v_new_remaining := GREATEST(v_order.amount - v_new_filled, 0);

        UPDATE public.orders
        SET filled_amount = v_new_filled,
            remaining_amount = v_new_remaining,
            status = CASE
                WHEN v_new_remaining <= 0 THEN 'filled'
                ELSE 'partially_filled'
            END
        WHERE id = v_order.id
          AND user_id = v_order.user_id;

        GET DIAGNOSTICS v_rows = ROW_COUNT;

        IF v_rows <> 1 THEN
            RAISE EXCEPTION 'Order update failed for order %', v_order.id;
        END IF;

        IF v_order.side = 'buy' THEN
            v_consumed := v_reservation.consumed_amount + v_total;
            v_target_remaining_reserve :=
                v_new_remaining * v_order.price * (1 + v_fee_rate);
        ELSE
            v_consumed := v_reservation.consumed_amount + v_qty;
            v_target_remaining_reserve := v_new_remaining;
        END IF;

        v_released := GREATEST(
            v_reservation.released_amount,
            v_reservation.reserved_amount
                - v_consumed
                - v_target_remaining_reserve
        );

        v_released := LEAST(
            v_released,
            v_reservation.reserved_amount - v_consumed
        );

        UPDATE public.order_reservations
        SET consumed_amount = v_consumed,
            released_amount = v_released,
            status = CASE
                WHEN v_new_remaining <= 0 THEN
                    CASE WHEN v_released > 0 THEN 'released'
                         ELSE 'consumed' END
                ELSE 'reserved'
            END,
            updated_at = now()
        WHERE id = v_reservation.id
          AND order_id = v_order.id
          AND user_id = v_order.user_id
          AND status = 'reserved';

        GET DIAGNOSTICS v_rows = ROW_COUNT;

        IF v_rows <> 1 THEN
            RAISE EXCEPTION 'Reservation update failed for order %', v_order.id;
        END IF;

        INSERT INTO public.trades (
            order_id, user_id, symbol, side, amount, price
        )
        VALUES (
            v_order.id, v_order.user_id, v_order.symbol,
            v_order.side, v_qty, v_market_price
        );

        IF v_order.side = 'buy' THEN
            INSERT INTO public.transactions (
                user_id, currency, amount, transaction_type, description
            )
            VALUES (
                v_order.user_id, 'USDT', v_total,
                'limit_buy', 'Limit buy execution: ' || v_order.symbol
            );
        ELSE
            INSERT INTO public.transactions (
                user_id, currency, amount, transaction_type, description
            )
            VALUES (
                v_order.user_id, 'USDT', v_net,
                'limit_sell', 'Limit sell execution: ' || v_order.symbol
            );
        END IF;

        v_processed := v_processed + 1;

        IF v_new_remaining <= 0 THEN
            v_completed := v_completed + 1;
        ELSE
            v_partial := v_partial + 1;
        END IF;
    END LOOP;

    RETURN jsonb_build_object(
        'success', true,
        'processed', v_processed,
        'partially_filled', v_partial,
        'completed', v_completed,
        'skipped', v_skipped,
        'fee_rate', v_fee_rate
    );
END;
$function$
