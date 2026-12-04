-- Production active-account trigger and private refresh queue parity checks.
-- Disposable PostgreSQL only. Never run against Supabase Production.
BEGIN;

INSERT INTO public.profiles(id,is_active)
VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false),
       ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',true);

DO $guard_test$
DECLARE
  v_rejected boolean;
  v_message text;
  v_trigger_count integer;
  v_queue_rls boolean;
  v_queue_acl aclitem[];
BEGIN
  v_rejected:=false;
  BEGIN
    INSERT INTO public.orders(user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status)
    VALUES ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','AEROUSDT','buy','market',1,1,1,0,'filled');
  EXCEPTION WHEN OTHERS THEN
    v_message:=SQLERRM;
    v_rejected:=v_message='Account is inactive; reactivate the account before trading';
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'Inactive account order insert was not rejected by the Production guard'; END IF;

  v_rejected:=false;
  BEGIN
    INSERT INTO public.trades(order_id,user_id,symbol,side,amount,price)
    VALUES (gen_random_uuid(),'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','AEROUSDT','buy',1,1);
  EXCEPTION WHEN OTHERS THEN
    v_message:=SQLERRM;
    v_rejected:=v_message='Account is inactive; reactivate the account before trading';
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'Inactive account trade insert was not rejected by the Production guard'; END IF;

  INSERT INTO public.orders(user_id,symbol,side,order_type,amount,price,filled_amount,remaining_amount,status)
  VALUES ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','AEROUSDT','buy','market',1,1,1,0,'filled');
  INSERT INTO public.trades(order_id,user_id,symbol,side,amount,price)
  SELECT id,user_id,symbol,side,amount,price FROM public.orders
  WHERE user_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

  SELECT count(*) INTO v_trigger_count
  FROM pg_trigger t
  WHERE t.tgrelid IN ('public.orders'::regclass,'public.trades'::regclass)
    AND NOT t.tgisinternal AND t.tgfoid='private.guard_active_account_writes()'::regprocedure
    AND t.tgenabled='O';
  IF v_trigger_count<>2 THEN RAISE EXCEPTION 'Expected two enabled Production active-account triggers, got %',v_trigger_count; END IF;

  SELECT c.relrowsecurity,c.relacl INTO v_queue_rls,v_queue_acl
  FROM pg_class c WHERE c.oid='private.market_price_sync_requests'::regclass;
  IF v_queue_rls IS NOT TRUE THEN RAISE EXCEPTION 'Private market sync queue must have RLS enabled'; END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='private' AND tablename='market_price_sync_requests') THEN
    RAISE EXCEPTION 'Private market sync queue unexpectedly has client policies';
  END IF;
  IF EXISTS (
    SELECT 1 FROM aclexplode(coalesce(v_queue_acl,acldefault('r', 'postgres'::regrole)))
    WHERE grantee IN ('anon'::regrole,'authenticated'::regrole,'service_role'::regrole)
  ) THEN RAISE EXCEPTION 'Private market sync queue unexpectedly grants table privileges to client roles'; END IF;

  IF (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
      WHERE n.nspname='private' AND p.proname='guard_active_account_writes')<>1 THEN
    RAISE EXCEPTION 'Production active-account guard function missing';
  END IF;
END
$guard_test$;

ROLLBACK;
