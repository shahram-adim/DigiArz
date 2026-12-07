-- Bring the disposable conditional_orders fixture up to the live Production catalog shape.
-- Source: read-only information_schema/pg_catalog inspection, 2026-12-07.
-- TEST ONLY. Never apply to Supabase or Production.
ALTER TABLE public.conditional_orders
  ADD CONSTRAINT conditional_orders_symbol_check CHECK (symbol ~ '^[A-Z0-9]{2,15}USDT$'),
  ADD CONSTRAINT conditional_orders_executed_price_check
    CHECK (executed_price IS NULL OR executed_price > 0),
  ADD CONSTRAINT conditional_orders_symbol_check CHECK (symbol ~ '^[A-Z0-9]{2,15}USDT

CREATE INDEX IF NOT EXISTS conditional_orders_execution_order_id_idx
  ON public.conditional_orders USING btree (execution_order_id);
CREATE INDEX IF NOT EXISTS conditional_orders_pending_created_idx
  ON public.conditional_orders USING btree (created_at)
  WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS conditional_orders_stop_limit_pending_idx
  ON public.conditional_orders USING btree (created_at)
  WHERE order_kind = 'stop_limit' AND status = 'pending';
CREATE INDEX IF NOT EXISTS conditional_orders_user_status_created_idx
  ON public.conditional_orders USING btree (user_id, status, created_at DESC);

ALTER TABLE public.conditional_orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY conditional_orders_select_own ON public.conditional_orders
  FOR SELECT TO authenticated USING ((SELECT auth.uid()) = user_id);
GRANT SELECT ON public.conditional_orders TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
  ON public.conditional_orders TO service_role;

DO $$
DECLARE
  v_columns text[];
  v_expected text[] := ARRAY[
    'id:uuid:NO','order_id:uuid:NO','user_id:uuid:NO','symbol:text:NO',
    'side:text:NO','order_kind:text:NO','trigger_price:numeric:NO','amount:numeric:NO',
    'status:text:NO','execution_order_id:uuid:YES','executed_price:numeric:YES',
    'attempt_count:integer:NO','last_error:text:YES','triggered_at:timestamp with time zone:YES',
    'executed_at:timestamp with time zone:YES','created_at:timestamp with time zone:NO',
    'updated_at:timestamp with time zone:NO','limit_price:numeric:YES'
  ];
  v_rls boolean;
  v_forced boolean;
  v_policy_count integer;
  v_trigger_count integer;
BEGIN
  SELECT array_agg(column_name || ':' || data_type || ':' ||
                   CASE WHEN is_nullable='YES' THEN 'YES' ELSE 'NO' END
                   ORDER BY ordinal_position)
    INTO v_columns
  FROM information_schema.columns
  WHERE table_schema='public' AND table_name='conditional_orders';
  IF v_columns IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'conditional_orders column parity failed: %', v_columns;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_symbol_check')
     OR NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_executed_price_check')
     OR NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_trigger_price_check')
     OR NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_order_id_key') THEN
    RAISE EXCEPTION 'conditional_orders required constraints are missing';
  END IF;

  IF (SELECT count(*) FROM pg_indexes WHERE schemaname='public' AND tablename='conditional_orders') <> 6 THEN
    RAISE EXCEPTION 'conditional_orders index count differs from Production';
  END IF;

  SELECT c.relrowsecurity,c.relforcerowsecurity INTO v_rls,v_forced
  FROM pg_class c WHERE c.oid='public.conditional_orders'::regclass;
  IF v_rls IS DISTINCT FROM true OR v_forced IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'conditional_orders RLS flags differ from Production';
  END IF;

  SELECT count(*) INTO v_policy_count FROM pg_policies
  WHERE schemaname='public' AND tablename='conditional_orders'
    AND policyname='conditional_orders_select_own' AND cmd='SELECT'
    AND roles @> ARRAY['authenticated']::name[]
    AND qual='(( SELECT auth.uid() AS uid) = user_id)';
  IF v_policy_count <> 1 THEN RAISE EXCEPTION 'conditional_orders RLS policy parity failed'; END IF;

  SELECT count(*) INTO v_trigger_count FROM information_schema.triggers
  WHERE event_object_schema='public' AND event_object_table='conditional_orders';
  IF v_trigger_count <> 0 THEN RAISE EXCEPTION 'Unexpected conditional_orders triggers: %',v_trigger_count; END IF;

  IF NOT has_table_privilege('anon','public.conditional_orders','SELECT')
     OR NOT has_table_privilege('authenticated','public.conditional_orders','SELECT')
     OR NOT has_table_privilege('service_role','public.conditional_orders','INSERT')
     OR NOT has_table_privilege('service_role','public.conditional_orders','UPDATE')
     OR NOT has_table_privilege('service_role','public.conditional_orders','DELETE') THEN
    RAISE EXCEPTION 'conditional_orders grant parity failed';
  END IF;
END $$;
),
  ADD CONSTRAINT conditional_orders_executed_price_check
    CHECK (executed_price IS NULL OR executed_price > 0);

CREATE INDEX IF NOT EXISTS conditional_orders_execution_order_id_idx
  ON public.conditional_orders USING btree (execution_order_id);
CREATE INDEX IF NOT EXISTS conditional_orders_pending_created_idx
  ON public.conditional_orders USING btree (created_at)
  WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS conditional_orders_stop_limit_pending_idx
  ON public.conditional_orders USING btree (created_at)
  WHERE order_kind = 'stop_limit' AND status = 'pending';
CREATE INDEX IF NOT EXISTS conditional_orders_user_status_created_idx
  ON public.conditional_orders USING btree (user_id, status, created_at DESC);

ALTER TABLE public.conditional_orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY conditional_orders_select_own ON public.conditional_orders
  FOR SELECT TO authenticated USING ((SELECT auth.uid()) = user_id);
GRANT SELECT ON public.conditional_orders TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
  ON public.conditional_orders TO service_role;

DO $$
DECLARE
  v_columns text[];
  v_expected text[] := ARRAY[
    'id:uuid:NO','order_id:uuid:NO','user_id:uuid:NO','symbol:text:NO',
    'side:text:NO','order_kind:text:NO','trigger_price:numeric:NO','amount:numeric:NO',
    'status:text:NO','execution_order_id:uuid:YES','executed_price:numeric:YES',
    'attempt_count:integer:NO','last_error:text:YES','triggered_at:timestamp with time zone:YES',
    'executed_at:timestamp with time zone:YES','created_at:timestamp with time zone:NO',
    'updated_at:timestamp with time zone:NO','limit_price:numeric:YES'
  ];
  v_rls boolean;
  v_forced boolean;
  v_policy_count integer;
  v_trigger_count integer;
BEGIN
  SELECT array_agg(column_name || ':' || data_type || ':' ||
                   CASE WHEN is_nullable='YES' THEN 'YES' ELSE 'NO' END
                   ORDER BY ordinal_position)
    INTO v_columns
  FROM information_schema.columns
  WHERE table_schema='public' AND table_name='conditional_orders';
  IF v_columns IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'conditional_orders column parity failed: %', v_columns;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_symbol_check')
     OR NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_executed_price_check')
     OR NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_user_id_fkey')
     OR NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.conditional_orders'::regclass
                 AND conname='conditional_orders_order_id_key') THEN
    RAISE EXCEPTION 'conditional_orders required constraints are missing';
  END IF;

  IF (SELECT count(*) FROM pg_indexes WHERE schemaname='public' AND tablename='conditional_orders') <> 6 THEN
    RAISE EXCEPTION 'conditional_orders index count differs from Production';
  END IF;

  SELECT c.relrowsecurity,c.relforcerowsecurity INTO v_rls,v_forced
  FROM pg_class c WHERE c.oid='public.conditional_orders'::regclass;
  IF v_rls IS DISTINCT FROM true OR v_forced IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'conditional_orders RLS flags differ from Production';
  END IF;

  SELECT count(*) INTO v_policy_count FROM pg_policies
  WHERE schemaname='public' AND tablename='conditional_orders'
    AND policyname='conditional_orders_select_own' AND cmd='SELECT'
    AND roles @> ARRAY['authenticated']::name[]
    AND qual='(( SELECT auth.uid() AS uid) = user_id)';
  IF v_policy_count <> 1 THEN RAISE EXCEPTION 'conditional_orders RLS policy parity failed'; END IF;

  SELECT count(*) INTO v_trigger_count FROM information_schema.triggers
  WHERE event_object_schema='public' AND event_object_table='conditional_orders';
  IF v_trigger_count <> 0 THEN RAISE EXCEPTION 'Unexpected conditional_orders triggers: %',v_trigger_count; END IF;

  IF NOT has_table_privilege('anon','public.conditional_orders','SELECT')
     OR NOT has_table_privilege('authenticated','public.conditional_orders','SELECT')
     OR NOT has_table_privilege('service_role','public.conditional_orders','INSERT')
     OR NOT has_table_privilege('service_role','public.conditional_orders','UPDATE')
     OR NOT has_table_privilege('service_role','public.conditional_orders','DELETE') THEN
    RAISE EXCEPTION 'conditional_orders grant parity failed';
  END IF;
END $$;
