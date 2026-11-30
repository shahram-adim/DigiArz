-- DRAFT ONLY — do not apply to Production without explicit owner approval.
-- Scope: expand only exchange_asset_observations.exchange to admit the two
-- providers whose adapters are already present in PR #70.
-- Deliberately leaves exchange_asset_sync_requests.exchange unchanged.
--
-- Preflight is fail-closed: the live allowlist must still be the known 13
-- providers and must not already contain either new provider.
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '60s';

DO $preflight$
DECLARE
  v_definition text;
  v_actual text[];
  v_expected text[];
BEGIN
  SELECT pg_get_constraintdef(oid)
    INTO v_definition
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check'
    AND contype = 'c';

  IF v_definition IS NULL THEN
    RAISE EXCEPTION 'Missing Production provider CHECK; stop and re-audit before applying';
  END IF;

  -- Compare the complete set, not just the presence of known names. This
  -- fails closed if Production has gained, lost, or renamed any provider.
  SELECT array_agg(captures[1] ORDER BY captures[1])
    INTO v_actual
  FROM regexp_matches(v_definition, '''([^'']+)''', 'g') AS matches(captures);

  SELECT array_agg(provider ORDER BY provider)
    INTO v_expected
  FROM unnest(ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool'
  ]::text[]) AS provider;

  IF v_actual IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Unexpected Production provider CHECK set; stop and re-audit. Actual: %, expected: %', v_actual, v_expected;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conrelid = 'public.exchange_asset_observations'::regclass
      AND conname = 'exchange_asset_observations_exchange_check_v2'
  ) THEN
    RAISE EXCEPTION 'Candidate constraint name already exists; stop for manual review';
  END IF;
END;
$preflight$;

-- Validate the expanded CHECK before dropping the old CHECK. Existing rows
-- must already satisfy the 13-provider baseline; new writes remain protected.
ALTER TABLE public.exchange_asset_observations
  ADD CONSTRAINT exchange_asset_observations_exchange_check_v2
  CHECK (exchange = ANY (ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool',
    'raastin','sarrafex'
  ]::text[]))
  NOT VALID;

ALTER TABLE public.exchange_asset_observations
  VALIDATE CONSTRAINT exchange_asset_observations_exchange_check_v2;

-- Swap names only after the new CHECK is fully validated.
ALTER TABLE public.exchange_asset_observations
  DROP CONSTRAINT exchange_asset_observations_exchange_check;

ALTER TABLE public.exchange_asset_observations
  RENAME CONSTRAINT exchange_asset_observations_exchange_check_v2
  TO exchange_asset_observations_exchange_check;

COMMIT;

-- Rollback (run separately, only if no Raastin/Sarrafex rows have been stored):
-- BEGIN;
-- SET LOCAL lock_timeout = '3s';
-- SET LOCAL statement_timeout = '60s';
-- DO $rollback_preflight$
-- BEGIN
--   IF EXISTS (
--     SELECT 1 FROM public.exchange_asset_observations
--     WHERE exchange IN ('raastin','sarrafex')
--   ) THEN
--     RAISE EXCEPTION 'Cannot restore the 13-provider CHECK while Raastin/Sarrafex observations exist';
--   END IF;
-- END;
-- $rollback_preflight$;
-- ALTER TABLE public.exchange_asset_observations
--   DROP CONSTRAINT exchange_asset_observations_exchange_check;
-- ALTER TABLE public.exchange_asset_observations
--   ADD CONSTRAINT exchange_asset_observations_exchange_check
--   CHECK (exchange = ANY (ARRAY[
--     'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
--     'bit24','balinex','abantether','okex','tetherland','kifpool'
--   ]::text[]))
--   NOT VALID;
-- ALTER TABLE public.exchange_asset_observations
--   VALIDATE CONSTRAINT exchange_asset_observations_exchange_check;
-- COMMIT;
