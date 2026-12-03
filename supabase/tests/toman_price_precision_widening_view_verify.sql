DO $verify$
DECLARE
  v_owner text;
  v_options text[];
  v_acl text;
BEGIN
  SELECT pg_catalog.pg_get_userbyid(c.relowner),c.reloptions,c.relacl::text
  INTO v_owner,v_options,v_acl
  FROM pg_catalog.pg_class c
  WHERE c.oid='public.market_toman_performance'::regclass;
  IF v_owner <> 'postgres' THEN RAISE EXCEPTION 'View owner changed: %',v_owner; END IF;
  IF NOT ('security_invoker=true'=ANY(v_options)) THEN RAISE EXCEPTION 'security_invoker option was not preserved'; END IF;
  IF v_acl NOT LIKE '%anon=%' OR v_acl NOT LIKE '%authenticated=%' OR v_acl NOT LIKE '%service_role=%' THEN
    RAISE EXCEPTION 'Expected view grants were not restored: %',v_acl;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.market_toman_performance WHERE asset_symbol='KIF21' AND price_toman=0.123456789012345678901::numeric) THEN
    RAISE EXCEPTION 'Dependent view does not expose widened exact decimal values';
  END IF;
END
$verify$;
