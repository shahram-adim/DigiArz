DO $$
BEGIN
 IF to_regclass('public.conditional_orders') IS NOT NULL THEN RAISE EXCEPTION 'conditional_orders survived transaction rollback'; END IF;
 IF to_regprocedure('public.deactivate_my_account()') IS NOT NULL THEN RAISE EXCEPTION 'deactivate function survived transaction rollback'; END IF;
 IF to_regprocedure('public.place_conditional_exit_order(text,text,numeric,numeric)') IS NOT NULL THEN RAISE EXCEPTION 'placement function survived transaction rollback'; END IF;
END $$;
