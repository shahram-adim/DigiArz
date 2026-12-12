DO $$
DECLARE
  v_type text;
  v_view boolean;
BEGIN
  SELECT format_type(a.atttypid,a.atttypmod) INTO v_type
  FROM pg_attribute a
  WHERE a.attrelid='public.market_prices'::regclass AND a.attname='price' AND NOT a.attisdropped;
  IF v_type <> 'numeric(38,18)' THEN RAISE EXCEPTION 'expected numeric(38,18), got %',v_type; END IF;
  SELECT to_regclass('public.market_prices_with_toman') IS NOT NULL INTO v_view;
  IF NOT v_view THEN RAISE EXCEPTION 'market_prices_with_toman view missing'; END IF;
  IF NOT has_table_privilege('service_role','public.market_prices_with_toman','SELECT')
     OR NOT has_table_privilege('anon','public.market_prices_with_toman','SELECT')
     OR NOT has_table_privilege('authenticated','public.market_prices_with_toman','SELECT') THEN
    RAISE EXCEPTION 'expected view grants are missing';
  END IF;
END $$;
