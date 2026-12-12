DO $$
DECLARE v_type text;
BEGIN
  SELECT format_type(a.atttypid,a.atttypmod) INTO v_type
  FROM pg_attribute a
  WHERE a.attrelid='public.market_prices'::regclass AND a.attname='price' AND NOT a.attisdropped;
  IF v_type <> 'numeric(28,8)' THEN RAISE EXCEPTION 'failed archive replay was not rolled back; type is %',v_type; END IF;
  IF to_regclass('public.market_prices_with_toman') IS NOT NULL THEN RAISE EXCEPTION 'unexpected view after failed replay'; END IF;
END $$;
