-- Verify the source-catalog-shaped synthetic dependency fixture only.
-- This is not a Production connection and intentionally does not install/call pg_net.
DO $verify$
DECLARE v_count integer;
BEGIN
  IF current_database()='postgres' THEN
    RAISE EXCEPTION 'Refusing to run dependency rehearsal in default postgres database';
  END IF;

  -- crypto_assets: complete observed column set, types, primary key, indexes, RLS/policy.
  SELECT count(*) INTO v_count FROM information_schema.columns
  WHERE table_schema='public' AND table_name='crypto_assets';
  IF v_count<>14 THEN RAISE EXCEPTION 'crypto_assets expected 14 columns, got %',v_count; END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public'
    AND table_name='crypto_assets' AND column_name='current_price_usd' AND data_type='numeric'
    AND numeric_precision=30 AND numeric_scale=12) THEN
    RAISE EXCEPTION 'crypto_assets.current_price_usd precision mismatch';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname='public'
    AND indexname='crypto_assets_upper_symbol_active_idx'
    AND indexdef LIKE '%upper(symbol)%' AND indexdef LIKE '%is_active%') THEN
    RAISE EXCEPTION 'crypto_assets active uppercase symbol index missing';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.crypto_assets'::regclass
    AND conname='crypto_assets_pkey' AND contype='p') THEN
    RAISE EXCEPTION 'crypto_assets primary key missing';
  END IF;
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.crypto_assets'::regclass)
    OR NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public'
      AND tablename='crypto_assets' AND policyname='crypto_assets_public_read' AND cmd='SELECT') THEN
    RAISE EXCEPTION 'crypto_assets RLS/policy contract mismatch';
  END IF;
  IF NOT has_table_privilege('anon','public.crypto_assets','SELECT')
    OR NOT has_table_privilege('authenticated','public.crypto_assets','SELECT')
    OR has_table_privilege('anon','public.crypto_assets','INSERT')
    OR NOT has_table_privilege('service_role','public.crypto_assets','UPDATE') THEN
    RAISE EXCEPTION 'crypto_assets effective ACL mismatch';
  END IF;

  -- admin_market_listings: policy exists but current table ACL intentionally denies anon/auth.
  IF (SELECT count(*) FROM information_schema.columns WHERE table_schema='public'
      AND table_name='admin_market_listings')<>3 THEN
    RAISE EXCEPTION 'admin_market_listings column count mismatch';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.admin_market_listings'::regclass
    AND conname='admin_market_listings_coingecko_id_fkey'
    AND pg_get_constraintdef(oid) LIKE '%ON DELETE RESTRICT%') THEN
    RAISE EXCEPTION 'admin_market_listings crypto FK mismatch';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname='public'
    AND indexname='admin_market_listings_added_by_idx') THEN
    RAISE EXCEPTION 'admin_market_listings audit index missing';
  END IF;
  IF NOT has_table_privilege('anon','public.admin_market_listings','SELECT')
    OR NOT has_table_privilege('authenticated','public.admin_market_listings','SELECT') THEN
    NULL;
  ELSE
    RAISE EXCEPTION 'admin_market_listings unexpectedly grants direct API SELECT';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid='public.admin_market_listings'::regclass
    AND tgname='admin_market_listing_unique_ticker' AND NOT tgisinternal) THEN
    RAISE EXCEPTION 'curated listing ticker trigger missing';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE oid='private.enforce_unique_admin_market_listing_symbol()'::regprocedure
    AND prosecdef AND proconfig @> ARRAY['search_path=""']) THEN
    RAISE EXCEPTION 'curated listing trigger function security contract mismatch';
  END IF;

  -- Request queue and retained backup relations.
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='private.market_price_sync_requests'::regclass
    AND conname='market_price_sync_requests_pkey' AND contype='p') THEN
    RAISE EXCEPTION 'market_price_sync_requests primary key missing';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='private'
    AND table_name='market_price_sync_requests' AND column_name='provider'
    AND is_nullable='NO' AND column_default LIKE '%CoinGecko%') THEN
    RAISE EXCEPTION 'market_price_sync_requests.provider contract mismatch';
  END IF;
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='private.market_price_sync_requests'::regclass) THEN
    RAISE EXCEPTION 'market_price_sync_requests RLS expected enabled';
  END IF;
  IF (SELECT count(*) FROM information_schema.columns WHERE table_schema='private'
    AND table_name='digiarz_pg_net_queue_backup_20261121')<>7
    OR (SELECT count(*) FROM information_schema.columns WHERE table_schema='private'
    AND table_name='digiarz_pg_net_response_backup_20261121')<>9 THEN
    RAISE EXCEPTION 'pg_net backup relation column shape mismatch';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_class WHERE oid IN
    ('private.digiarz_pg_net_queue_backup_20261121'::regclass,
     'private.digiarz_pg_net_response_backup_20261121'::regclass) AND relrowsecurity) THEN
    RAISE EXCEPTION 'Fixture drift: backup relation RLS-disabled finding changed';
  END IF;
  IF has_schema_privilege('anon','private','USAGE')
    OR has_schema_privilege('service_role','private','USAGE')
    OR has_table_privilege('authenticated','private.digiarz_pg_net_queue_backup_20261121','SELECT')
    OR has_table_privilege('authenticated','private.digiarz_pg_net_response_backup_20261121','SELECT') THEN
    RAISE EXCEPTION 'private backup relations API-role isolation mismatch';
  END IF;

  -- pg_net contract: extension itself is NOT installed; these are inert local stubs.
  IF to_regclass('net.http_request_queue') IS NULL OR to_regclass('net._http_response') IS NULL
    OR to_regclass('net.http_request_queue_id_seq') IS NULL THEN
    RAISE EXCEPTION 'pg_net dependency relation shape missing';
  END IF;
  IF NOT has_schema_privilege('anon','net','USAGE')
    OR NOT has_schema_privilege('authenticated','net','USAGE')
    OR NOT has_schema_privilege('service_role','net','USAGE') THEN
    RAISE EXCEPTION 'pg_net schema USAGE observation mismatch';
  END IF;
  IF NOT has_table_privilege('anon','net.http_request_queue','INSERT')
    OR NOT has_table_privilege('authenticated','net._http_response','SELECT')
    OR NOT has_table_privilege('service_role','net.http_request_queue','INSERT') THEN
    RAISE EXCEPTION 'pg_net current effective table ACL observation mismatch';
  END IF;
  IF NOT has_function_privilege('anon','net.http_get(text,jsonb,jsonb,integer)','EXECUTE')
    OR NOT has_function_privilege('authenticated','net.http_get(text,jsonb,jsonb,integer)','EXECUTE')
    OR NOT has_function_privilege('service_role','net.http_get(text,jsonb,jsonb,integer)','EXECUTE')
    OR NOT has_function_privilege('anon','net.http_post(text,jsonb,jsonb,jsonb,integer)','EXECUTE')
    OR NOT has_function_privilege('authenticated','net.http_post(text,jsonb,jsonb,jsonb,integer)','EXECUTE')
    OR NOT has_function_privilege('anon','net.http_delete(text,jsonb,jsonb,integer,jsonb)','EXECUTE')
    OR NOT has_function_privilege('authenticated','net.http_delete(text,jsonb,jsonb,integer,jsonb)','EXECUTE') THEN
    RAISE EXCEPTION 'pg_net current effective EXECUTE ACL observation mismatch';
  END IF;

  -- This warning is intentional: the fixture reproduces a live Production exposure.
  -- Passing this parity test does NOT mean the privileges are safe or approved.
  RAISE WARNING 'SECURITY RELEASE BLOCKER: anon/authenticated have net schema USAGE and pg_net HTTP EXECUTE; pg_net queue/response relations grant PUBLIC DML. Do not deploy until owner-approved least-privilege remediation is verified.';
  RAISE WARNING 'SECURITY FOLLOW-UP: postgres/public default ACL grants future tables, sequences and functions to anon, authenticated and service_role.';
  IF (SELECT count(*) FROM pg_indexes WHERE schemaname='net'
    AND indexname='_http_response_created_idx')<>1 THEN
    RAISE EXCEPTION 'pg_net response retention index missing';
  END IF;

  -- The captured Production default ACL includes public-schema table/function/sequence grants.
  IF NOT EXISTS (SELECT 1 FROM pg_default_acl d WHERE d.defaclrole='postgres'::regrole
    AND d.defaclnamespace='public'::regnamespace AND d.defaclobjtype='r'
    AND d.defaclacl::text LIKE '%anon=arwdDxtm%'
    AND d.defaclacl::text LIKE '%authenticated=arwdDxtm%'
    AND d.defaclacl::text LIKE '%service_role=arwdDxtm%') THEN
    RAISE EXCEPTION 'public table default ACL drift';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_default_acl d WHERE d.defaclrole='postgres'::regrole
    AND d.defaclnamespace='public'::regnamespace AND d.defaclobjtype='f'
    AND d.defaclacl::text LIKE '%anon=X%' AND d.defaclacl::text LIKE '%authenticated=X%') THEN
    RAISE EXCEPTION 'public function default ACL drift';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_default_acl d WHERE d.defaclrole='postgres'::regrole
    AND d.defaclnamespace='public'::regnamespace AND d.defaclobjtype='S'
    AND d.defaclacl::text LIKE '%anon=rwU%' AND d.defaclacl::text LIKE '%authenticated=rwU%') THEN
    RAISE EXCEPTION 'public sequence default ACL drift';
  END IF;

  RAISE NOTICE 'PASS: source-catalog-shaped dependencies, triggers, effective ACLs and inert pg_net API verified';
END
$verify$;
