-- Disposable PostgreSQL 17 CI fixture only. Never run against Supabase Production.
-- Two independent users model worker-first and cancel-first interleavings.
INSERT INTO public.profiles(id,is_active) VALUES
 ('81000000-0000-0000-0000-000000000001',true),
 ('82000000-0000-0000-0000-000000000002',false);

INSERT INTO public.demo_trading_pairs VALUES ('BTCUSDT','USDT',true);
INSERT INTO public.market_prices VALUES ('BTCUSDT',11.000000000000000001,now());
INSERT INTO public.wallets(user_id,balance_usdt) VALUES
 ('81000000-0000-0000-0000-000000000001',100),
 ('82000000-0000-0000-0000-000000000002',100);

INSERT INTO public.orders(
 id,user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status
) VALUES
 ('81000000-0000-0000-0000-000000000011','81000000-0000-0000-0000-000000000001',
  'BTCUSDT','buy','conditional',1,10.5,0,1,'pending'),
 ('82000000-0000-0000-0000-000000000012','82000000-0000-0000-0000-000000000002',
  'BTCUSDT','buy','conditional',1,10.5,0,1,'pending');

INSERT INTO public.conditional_orders(
 id,order_id,user_id,symbol,side,order_kind,trigger_price,limit_price,amount,status,attempt_count
) VALUES
 ('81000000-0000-0000-0000-000000000021','81000000-0000-0000-0000-000000000011',
  '81000000-0000-0000-0000-000000000001','BTCUSDT','buy','stop_limit',10,10.5,1,'pending',0),
 ('82000000-0000-0000-0000-000000000022','82000000-0000-0000-0000-000000000012',
  '82000000-0000-0000-0000-000000000002','BTCUSDT','buy','stop_limit',10,10.5,1,'pending',0);

INSERT INTO public.order_reservations(
 id,order_id,user_id,asset,reserved_amount,consumed_amount,released_amount,status
) VALUES
 ('81000000-0000-0000-0000-000000000031','81000000-0000-0000-0000-000000000011',
  '81000000-0000-0000-0000-000000000001','USDT',10.5105,0,0,'reserved'),
 ('82000000-0000-0000-0000-000000000032','82000000-0000-0000-0000-000000000012',
  '82000000-0000-0000-0000-000000000002','USDT',10.5105,0,0,'reserved');

-- Pause only the worker-first user's child Limit INSERT after parent/conditional
-- and reservation locks have been acquired by process_stop_limit_orders().
CREATE OR REPLACE FUNCTION public.digiarz_pause_stop_limit_child_insert()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $pause$
BEGIN
 IF NEW.user_id='81000000-0000-0000-0000-000000000001'::uuid
    AND NEW.order_type='limit' THEN
   PERFORM pg_catalog.pg_sleep(2);
 END IF;
 RETURN NEW;
END
$pause$;

CREATE TRIGGER digiarz_pause_stop_limit_child_insert
BEFORE INSERT ON public.orders
FOR EACH ROW EXECUTE FUNCTION public.digiarz_pause_stop_limit_child_insert();
