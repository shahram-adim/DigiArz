-- Verify catalog-derived disposable bootstrap only; synthetic schema, no business rows.
DO $verify$
DECLARE v_tables integer; v_columns integer; v_constraints integer; v_triggers integer; v_policies integer; v_rls integer;
BEGIN
 SELECT count(*) INTO v_tables FROM information_schema.tables
 WHERE table_schema='public' AND table_name IN
 ('profiles','orders','order_reservations','wallets','asset_balances','trades','transactions',
  'conditional_orders','demo_trading_pairs','market_prices','demo_trading_fees');
 IF v_tables<>11 THEN RAISE EXCEPTION 'Expected 11 captured financial tables, got %',v_tables; END IF;
 SELECT count(*) INTO v_columns FROM information_schema.columns
 WHERE table_schema='public' AND table_name IN
 ('profiles','orders','order_reservations','wallets','asset_balances','trades','transactions',
  'conditional_orders','demo_trading_pairs','market_prices','demo_trading_fees');
 IF v_columns<>85 THEN RAISE EXCEPTION 'Expected 85 captured columns, got %',v_columns; END IF;
 SELECT count(*) INTO v_constraints FROM pg_constraint c JOIN pg_namespace n ON n.oid=c.connamespace
 WHERE n.nspname='public' AND c.conrelid IN (
  'public.profiles'::regclass,'public.orders'::regclass,'public.order_reservations'::regclass,
  'public.wallets'::regclass,'public.asset_balances'::regclass,'public.trades'::regclass,
  'public.transactions'::regclass,'public.conditional_orders'::regclass,
  'public.demo_trading_pairs'::regclass,'public.market_prices'::regclass,'public.demo_trading_fees'::regclass);
 IF v_constraints<>64 THEN RAISE EXCEPTION 'Expected 64 captured constraints, got %',v_constraints; END IF;
 SELECT count(*) INTO v_triggers FROM pg_trigger t
 WHERE t.tgrelid IN ('public.orders'::regclass,'public.trades'::regclass,'public.transactions'::regclass)
 AND NOT t.tgisinternal;
 IF v_triggers<>3 THEN RAISE EXCEPTION 'Expected 3 captured active-account triggers, got %',v_triggers; END IF;
 SELECT count(*) INTO v_policies FROM pg_policies
 WHERE schemaname='public' AND tablename IN
 ('profiles','orders','order_reservations','wallets','asset_balances','trades','transactions',
  'conditional_orders','demo_trading_pairs','market_prices','demo_trading_fees');
 IF v_policies<>11 THEN RAISE EXCEPTION 'Expected 11 captured policies, got %',v_policies; END IF;
 SELECT count(*) INTO v_rls FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE n.nspname='public' AND c.relname IN
 ('profiles','orders','order_reservations','wallets','asset_balances','trades','transactions',
  'conditional_orders','demo_trading_pairs','market_prices','demo_trading_fees')
 AND c.relrowsecurity AND NOT c.relforcerowsecurity;
 IF v_rls<>11 THEN RAISE EXCEPTION 'Expected RLS enabled and not forced on 11 tables, got %',v_rls; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='private' AND p.proname='guard_active_account_writes'
  AND pg_get_functiondef(p.oid) ILIKE '%FOR SHARE%') THEN
  RAISE EXCEPTION 'Captured active-account guard with FOR SHARE is missing';
 END IF;
END
$verify$;
