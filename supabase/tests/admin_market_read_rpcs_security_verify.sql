DO $verify$
DECLARE v_oid oid;
BEGIN
  v_oid := 'public.get_admin_market_listings()'::regprocedure;
  IF pg_catalog.has_function_privilege('anon',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'anon can still execute get_admin_market_listings';
  END IF;
  IF NOT pg_catalog.has_function_privilege('authenticated',v_oid,'EXECUTE')
     OR NOT pg_catalog.has_function_privilege('service_role',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'authenticated/service_role lost required admin RPC access';
  END IF;

  v_oid := 'public.get_exchange_discovered_market_assets()'::regprocedure;
  IF pg_catalog.has_function_privilege('anon',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'anon can still execute get_exchange_discovered_market_assets';
  END IF;
  IF NOT pg_catalog.has_function_privilege('authenticated',v_oid,'EXECUTE')
     OR NOT pg_catalog.has_function_privilege('service_role',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'authenticated/service_role lost required discovered-assets RPC access';
  END IF;
END
$verify$;

SET request.jwt.claim.sub = '00000000-0000-4000-8000-000000000001';
SET test.is_admin = 'false';
SET ROLE authenticated;
DO $non_admin$
DECLARE v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.get_admin_market_listings();
  IF v_count <> 0 THEN RAISE EXCEPTION 'Non-admin authenticated user received admin listings'; END IF;
  SELECT count(*) INTO v_count FROM public.get_exchange_discovered_market_assets();
  IF v_count <> 0 THEN RAISE EXCEPTION 'Non-admin authenticated user received discovered admin assets'; END IF;
END
$non_admin$;
RESET ROLE;

SET test.is_admin = 'true';
SET ROLE authenticated;
DO $admin$
DECLARE v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.get_admin_market_listings();
  IF v_count <> 1 THEN RAISE EXCEPTION 'Super-admin could not read curated market listings'; END IF;
  SELECT count(*) INTO v_count FROM public.get_exchange_discovered_market_assets();
  IF v_count <> 1 THEN RAISE EXCEPTION 'Super-admin could not read discovered market assets'; END IF;
END
$admin$;
RESET ROLE;

RESET request.jwt.claim.sub;
RESET test.is_admin;
SET request.jwt.claims = '{"role":"service_role"}';
SET ROLE service_role;
DO $service_role$
DECLARE v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.get_admin_market_listings();
  IF v_count <> 1 THEN RAISE EXCEPTION 'service_role lost its intended admin listings RPC access'; END IF;
  SELECT count(*) INTO v_count FROM public.get_exchange_discovered_market_assets();
  IF v_count <> 1 THEN RAISE EXCEPTION 'service_role lost its intended discovered-assets RPC access'; END IF;
END
$service_role$;
RESET ROLE;
RESET request.jwt.claims;
