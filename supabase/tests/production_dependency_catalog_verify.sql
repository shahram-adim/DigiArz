-- Read-only assertions against the synthetic dependency fixture only.
DO $verify$
DECLARE r record;
BEGIN
  IF current_database() = 'postgres' THEN
    RAISE EXCEPTION 'Refusing to run catalog rehearsal in the default postgres database';
  END IF;

  IF to_regclass('public.crypto_assets') IS NULL
     OR to_regclass('public.admin_market_listings') IS NULL
     OR to_regclass('private.market_price_sync_requests') IS NULL
     OR to_regclass('private.digiarz_pg_net_queue_backup_20261121') IS NULL
     OR to_regclass('private.digiarz_pg_net_response_backup_20261121') IS NULL THEN
    RAISE EXCEPTION 'One or more required dependency relations are missing';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='crypto_assets'
      AND column_name='coingecko_id' AND data_type='text'
  ) OR NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='crypto_assets'
      AND column_name='is_active' AND data_type='boolean'
  ) THEN
    RAISE EXCEPTION 'crypto_assets minimum worker contract mismatch';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='admin_market_listings'
      AND column_name='created_at' AND is_nullable='NO'
  ) THEN
    RAISE EXCEPTION 'admin_market_listings.created_at contract mismatch';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='private' AND table_name='market_price_sync_requests'
      AND column_name='provider' AND column_default LIKE '%CoinGecko%'
  ) THEN
    RAISE EXCEPTION 'market_price_sync_requests.provider default mismatch';
  END IF;

  IF NOT has_schema_privilege('anon','private','USAGE')
     AND NOT has_table_privilege('anon','private.digiarz_pg_net_queue_backup_20261121','SELECT')
     AND NOT has_table_privilege('anon','private.digiarz_pg_net_response_backup_20261121','SELECT') THEN
    NULL;
  ELSE
    RAISE EXCEPTION 'anon unexpectedly has a path to read private backup relations';
  END IF;

  IF NOT has_table_privilege('authenticated','private.digiarz_pg_net_queue_backup_20261121','SELECT')
     AND NOT has_table_privilege('authenticated','private.digiarz_pg_net_response_backup_20261121','SELECT')
     AND NOT has_table_privilege('authenticated','private.digiarz_pg_net_queue_backup_20261121','INSERT')
     AND NOT has_table_privilege('authenticated','private.digiarz_pg_net_response_backup_20261121','INSERT') THEN
    NULL;
  ELSE
    RAISE EXCEPTION 'authenticated unexpectedly has DML on private backup relations';
  END IF;

  IF has_table_privilege('service_role','private.digiarz_pg_net_queue_backup_20261121','SELECT')
     OR has_table_privilege('service_role','private.digiarz_pg_net_response_backup_20261121','SELECT') THEN
    RAISE EXCEPTION 'service_role unexpectedly has SELECT on private backup relations';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='private'
      AND c.relname IN ('digiarz_pg_net_queue_backup_20261121','digiarz_pg_net_response_backup_20261121')
      AND c.relrowsecurity
  ) THEN
    RAISE EXCEPTION 'Fixture drift: expected observed RLS-disabled backup-table finding';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='crypto_assets'
      AND policyname='crypto_assets_public_read' AND cmd='SELECT'
  ) THEN
    RAISE EXCEPTION 'crypto_assets public read policy contract missing';
  END IF;

  RAISE NOTICE 'PASS: dependency catalog contract and effective backup-table isolation verified in disposable database';
END
$verify$;
