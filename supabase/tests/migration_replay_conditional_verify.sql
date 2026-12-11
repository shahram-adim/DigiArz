DO $$
BEGIN
 IF to_regclass('public.conditional_orders') IS NULL THEN RAISE EXCEPTION 'conditional_orders missing'; END IF;
 IF to_regprocedure('public.deactivate_my_account()') IS NULL THEN RAISE EXCEPTION 'deactivate_my_account missing'; END IF;
 IF to_regprocedure('public.place_conditional_exit_order(text,text,numeric,numeric)') IS NULL THEN RAISE EXCEPTION 'placement RPC missing'; END IF;
 IF to_regprocedure('public.cancel_conditional_exit_order(uuid)') IS NULL THEN RAISE EXCEPTION 'cancel RPC missing'; END IF;
 IF to_regprocedure('public.process_conditional_orders()') IS NULL THEN RAISE EXCEPTION 'worker RPC missing'; END IF;
 IF NOT has_table_privilege('authenticated','public.conditional_orders','SELECT') THEN RAISE EXCEPTION 'authenticated SELECT grant missing'; END IF;
 IF has_table_privilege('authenticated','public.conditional_orders','INSERT') THEN RAISE EXCEPTION 'authenticated INSERT unexpectedly granted'; END IF;
END $$;
