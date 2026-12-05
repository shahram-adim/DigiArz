DO $verify$
DECLARE
  v_price numeric;
  v_owner text;
  v_options text[];
  v_acl text;
  v_type text;
  v_consumer_price numeric;
  v_columns text[];
BEGIN
  SELECT price_toman INTO v_price
  FROM public.market_prices_with_toman WHERE symbol='MICROUSDT';
  IF v_price IS DISTINCT FROM 0.000000001::numeric THEN
    RAISE EXCEPTION 'Migration did not preserve positive fractional Toman value: %',v_price;
  END IF;
  SELECT pg_catalog.pg_get_userbyid(c.relowner),c.reloptions,c.relacl::text
    INTO v_owner,v_options,v_acl
  FROM pg_catalog.pg_class c
  WHERE c.oid='public.market_prices_with_toman'::regclass;
  IF v_owner <> 'postgres' THEN RAISE EXCEPTION 'View owner changed: %',v_owner; END IF;
  IF NOT ('security_invoker=true'=ANY(v_options)) THEN RAISE EXCEPTION 'security_invoker option missing: %',v_options; END IF;
  IF v_acl NOT LIKE '%anon=%' OR v_acl NOT LIKE '%authenticated=%' OR v_acl NOT LIKE '%service_role=%' THEN
    RAISE EXCEPTION 'View grants changed: %',v_acl;
  END IF;
  SELECT format_type(a.atttypid,a.atttypmod) INTO v_type
  FROM pg_catalog.pg_attribute a
  WHERE a.attrelid='public.market_prices_with_toman'::regclass
    AND a.attname='price_toman' AND NOT a.attisdropped;
  IF v_type NOT LIKE 'numeric%' THEN RAISE EXCEPTION 'Unexpected price_toman type: %',v_type; END IF;
  SELECT array_agg(a.attname::text ORDER BY a.attnum)
    INTO v_columns
  FROM pg_catalog.pg_attribute a
  WHERE a.attrelid='public.market_prices_with_toman'::regclass
    AND a.attnum > 0 AND NOT a.attisdropped;
  IF v_columns IS DISTINCT FROM ARRAY[
    'symbol','price_usd','price_toman','usd_rate_toman',
    'source','updated_at','fx_updated_at','fx_is_stale'
  ]::text[] THEN
    RAISE EXCEPTION 'View column contract changed: %',v_columns;
  END IF;
  SELECT price_toman INTO v_consumer_price
  FROM public.market_prices_with_toman_consumer WHERE symbol='MICROUSDT';
  IF v_consumer_price IS DISTINCT FROM 0.000000001::numeric THEN
    RAISE EXCEPTION 'Existing dependent consumer was invalidated or lost fractional value: %',v_consumer_price;
  END IF;
END
$verify$;
