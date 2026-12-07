-- Disposable-only SQL reservation ledger fixture. Never apply to Supabase Production.
DROP SCHEMA IF EXISTS reservation_lab CASCADE;
CREATE SCHEMA reservation_lab;
CREATE TABLE reservation_lab.wallets(
 user_id text NOT NULL, asset text NOT NULL,
 available numeric(38,18) NOT NULL CHECK(available>=0),
 reserved numeric(38,18) NOT NULL CHECK(reserved>=0),
 PRIMARY KEY(user_id,asset)
);
CREATE TABLE reservation_lab.orders(
 order_id text PRIMARY KEY, user_id text NOT NULL,
 side text NOT NULL CHECK(side IN ('buy','sell')),
 base_asset text NOT NULL, quote_asset text NOT NULL,
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','filled','cancelled')),
 fee_rate numeric(18,18) NOT NULL CHECK(fee_rate>=0 AND fee_rate<1),
 quote_budget numeric(38,18), base_quantity numeric(38,18),
 filled_base numeric(38,18) NOT NULL DEFAULT 0,
 filled_quote numeric(38,18) NOT NULL DEFAULT 0,
 fee_paid numeric(38,18) NOT NULL DEFAULT 0,
 reserved_remaining numeric(38,18) NOT NULL CHECK(reserved_remaining>=0),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE reservation_lab.fills(
 provider_fill_id text PRIMARY KEY,
 order_id text NOT NULL REFERENCES reservation_lab.orders(order_id),
 base_quantity numeric(38,18) NOT NULL CHECK(base_quantity>0),
 quote_quantity numeric(38,18) NOT NULL CHECK(quote_quantity>0),
 fee numeric(38,18) NOT NULL CHECK(fee>=0),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION reservation_lab.reserve_order(
 p_order_id text,p_user_id text,p_side text,p_base_asset text,p_quote_asset text,
 p_quote_budget numeric DEFAULT NULL,p_base_quantity numeric DEFAULT NULL,
 p_fee_rate numeric DEFAULT 0.001
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_reserve numeric(38,18); v_asset text;
BEGIN
 IF p_order_id IS NULL OR p_order_id='' OR p_user_id IS NULL OR p_user_id='' THEN RAISE EXCEPTION 'invalid_identity'; END IF;
 IF p_side NOT IN ('buy','sell') OR p_fee_rate<0 OR p_fee_rate>=1 THEN RAISE EXCEPTION 'invalid_order_parameters'; END IF;
 IF p_side='buy' THEN
   IF p_quote_budget IS NULL OR p_quote_budget<=0 THEN RAISE EXCEPTION 'invalid_quote_budget'; END IF;
   v_asset:=p_quote_asset;
   v_reserve:=p_quote_budget + ceil(p_quote_budget*p_fee_rate*1000000000000000000)/1000000000000000000;
 ELSE
   IF p_base_quantity IS NULL OR p_base_quantity<=0 THEN RAISE EXCEPTION 'invalid_base_quantity'; END IF;
   v_asset:=p_base_asset; v_reserve:=p_base_quantity;
 END IF;
 INSERT INTO reservation_lab.wallets(user_id,asset,available,reserved)
 VALUES(p_user_id,v_asset,0,0) ON CONFLICT DO NOTHING;
 PERFORM 1 FROM reservation_lab.wallets WHERE user_id=p_user_id AND asset=v_asset FOR UPDATE;
 UPDATE reservation_lab.wallets SET available=available-v_reserve,reserved=reserved+v_reserve
 WHERE user_id=p_user_id AND asset=v_asset AND available>=v_reserve;
 IF NOT FOUND THEN RAISE EXCEPTION 'insufficient_available_balance'; END IF;
 INSERT INTO reservation_lab.orders(order_id,user_id,side,base_asset,quote_asset,fee_rate,quote_budget,base_quantity,reserved_remaining)
 VALUES(p_order_id,p_user_id,p_side,p_base_asset,p_quote_asset,p_fee_rate,p_quote_budget,p_base_quantity,v_reserve);
END $$;
CREATE OR REPLACE FUNCTION reservation_lab.apply_fill(
 p_order_id text,p_fill_id text,p_base_quantity numeric,p_quote_quantity numeric
) RETURNS text LANGUAGE plpgsql AS $$
DECLARE o reservation_lab.orders%ROWTYPE; v_fee numeric(38,18); v_debit numeric(38,18); v_asset text;
BEGIN
 IF p_fill_id IS NULL OR p_fill_id='' THEN RAISE EXCEPTION 'missing_fill_id'; END IF;
 IF p_base_quantity<=0 OR p_quote_quantity<=0 THEN RAISE EXCEPTION 'invalid_fill_amount'; END IF;
 SELECT * INTO o FROM reservation_lab.orders WHERE order_id=p_order_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'unknown_order'; END IF;
 IF EXISTS(SELECT 1 FROM reservation_lab.fills WHERE provider_fill_id=p_fill_id) THEN
   IF EXISTS(SELECT 1 FROM reservation_lab.fills WHERE provider_fill_id=p_fill_id AND order_id=p_order_id) THEN RETURN 'duplicate'; END IF;
   RAISE EXCEPTION 'fill_id_conflict';
 END IF;
 IF o.status<>'open' THEN RAISE EXCEPTION 'order_not_open'; END IF;
 v_fee:=trunc(p_quote_quantity*o.fee_rate,18);
 IF o.side='buy' THEN
   v_debit:=p_quote_quantity+v_fee;
   IF v_debit>o.reserved_remaining OR o.filled_quote+p_quote_quantity>o.quote_budget THEN RAISE EXCEPTION 'buy_fill_exceeds_reservation'; END IF;
   UPDATE reservation_lab.wallets SET reserved=reserved-v_debit WHERE user_id=o.user_id AND asset=o.quote_asset AND reserved>=v_debit;
   IF NOT FOUND THEN RAISE EXCEPTION 'quote_reservation_invariant'; END IF;
   INSERT INTO reservation_lab.wallets(user_id,asset,available,reserved) VALUES(o.user_id,o.base_asset,p_base_quantity,0)
   ON CONFLICT(user_id,asset) DO UPDATE SET available=reservation_lab.wallets.available+EXCLUDED.available;
   UPDATE reservation_lab.orders SET filled_base=filled_base+p_base_quantity,filled_quote=filled_quote+p_quote_quantity,
    fee_paid=fee_paid+v_fee,reserved_remaining=reserved_remaining-v_debit WHERE order_id=p_order_id;
 ELSE
   IF p_base_quantity>o.reserved_remaining THEN RAISE EXCEPTION 'sell_fill_exceeds_reservation'; END IF;
   UPDATE reservation_lab.wallets SET reserved=reserved-p_base_quantity WHERE user_id=o.user_id AND asset=o.base_asset AND reserved>=p_base_quantity;
   IF NOT FOUND THEN RAISE EXCEPTION 'base_reservation_invariant'; END IF;
   INSERT INTO reservation_lab.wallets(user_id,asset,available,reserved) VALUES(o.user_id,o.quote_asset,p_quote_quantity-v_fee,0)
   ON CONFLICT(user_id,asset) DO UPDATE SET available=reservation_lab.wallets.available+EXCLUDED.available;
   UPDATE reservation_lab.orders SET filled_base=filled_base+p_base_quantity,filled_quote=filled_quote+p_quote_quantity,
    fee_paid=fee_paid+v_fee,reserved_remaining=reserved_remaining-p_base_quantity WHERE order_id=p_order_id;
 END IF;
 INSERT INTO reservation_lab.fills(provider_fill_id,order_id,base_quantity,quote_quantity,fee)
 VALUES(p_fill_id,p_order_id,p_base_quantity,p_quote_quantity,v_fee);
 RETURN 'applied';
END $$;
CREATE OR REPLACE FUNCTION reservation_lab.close_order(p_order_id text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE o reservation_lab.orders%ROWTYPE; v_asset text; v_status text;
BEGIN
 SELECT * INTO o FROM reservation_lab.orders WHERE order_id=p_order_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'unknown_order'; END IF;
 IF o.status<>'open' THEN RETURN o.status; END IF;
 v_asset:=CASE WHEN o.side='buy' THEN o.quote_asset ELSE o.base_asset END;
 UPDATE reservation_lab.wallets SET reserved=reserved-o.reserved_remaining,available=available+o.reserved_remaining
 WHERE user_id=o.user_id AND asset=v_asset AND reserved>=o.reserved_remaining;
 IF NOT FOUND THEN RAISE EXCEPTION 'close_reservation_invariant'; END IF;
 v_status:=CASE WHEN (o.side='buy' AND o.filled_quote>=o.quote_budget) OR (o.side='sell' AND o.filled_base>=o.base_quantity) THEN 'filled' ELSE 'cancelled' END;
 UPDATE reservation_lab.orders SET reserved_remaining=0,status=v_status WHERE order_id=p_order_id;
 RETURN v_status;
END $$;
