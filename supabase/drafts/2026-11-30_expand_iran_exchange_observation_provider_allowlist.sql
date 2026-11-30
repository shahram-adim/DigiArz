-- DRAFT ONLY — do not apply to Production without explicit owner approval.
-- Scope: expand only exchange_asset_observations.exchange to admit Raastin,
-- Sarrafex, Phinix and Arzinja. Deliberately leaves exchange_asset_sync_requests.exchange
-- unchanged.
--
-- Execute the THREE forward stages in order. Each stage is a separate
-- transaction so the ACCESS EXCLUSIVE lock needed to ADD/DROP a CHECK is
-- released before the potentially long VALIDATE scan.
-- Every stage is fail-closed and uses short lock_timeout. If a stage fails,
-- stop; do not skip ahead. Inspect pg_constraint and resume from the
-- documented state rather than blindly rerunning an earlier stage.

-- =========================================================================
-- STAGE 1/3 — Add the expanded CHECK as NOT VALID, then commit immediately.
-- Existing 13-provider CHECK remains active. The new CHECK is enforced for
-- all new/updated rows from this point onward.
-- =========================================================================
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '60s';

DO $stage1_preflight$
DECLARE
  v_definition text;
  v_actual text[];
  v_expected text[];
  v_old_validated boolean;
BEGIN
  SELECT pg_get_constraintdef(oid), convalidated
    INTO v_definition, v_old_validated
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check'
    AND contype = 'c';

  IF v_definition IS NULL OR v_old_validated IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Missing or unvalidated baseline provider CHECK; stop and re-audit';
  END IF;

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
    RAISE EXCEPTION 'Unexpected baseline CHECK set. Actual: %, expected: %', v_actual, v_expected;
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.exchange_asset_observations'::regclass
      AND conname = 'exchange_asset_observations_exchange_check_v2'
  ) THEN
    RAISE EXCEPTION 'Stage 1 candidate constraint already exists; inspect current rollout state';
  END IF;
END;
$stage1_preflight$;

ALTER TABLE public.exchange_asset_observations
  ADD CONSTRAINT exchange_asset_observations_exchange_check_v2
  CHECK (exchange = ANY (ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool',
    'raastin','sarrafex','phinix','arzinja'
  ]::text[]))
  NOT VALID;

COMMIT;

-- =========================================================================
-- STAGE 2/3 — Validate separately. VALIDATE CHECK uses SHARE UPDATE
-- EXCLUSIVE; the ACCESS EXCLUSIVE lock from Stage 1 has already been
-- released. Set a bounded but realistic validation timeout.
-- =========================================================================
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '5min';

DO $stage2_preflight$
DECLARE
  v_old text;
  v_new text;
  v_actual text[];
  v_expected text[];
  v_validated boolean;
  v_old_validated boolean;
BEGIN
  SELECT pg_get_constraintdef(oid), convalidated
    INTO v_old, v_old_validated
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check'
    AND contype = 'c';

  SELECT pg_get_constraintdef(oid), convalidated
    INTO v_new, v_validated
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check_v2'
    AND contype = 'c';

  IF v_old IS NULL OR v_old_validated IS DISTINCT FROM true
     OR v_new IS NULL OR v_validated IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'Unexpected Stage 2 state; expected validated old CHECK plus unvalidated v2 CHECK';
  END IF;

  SELECT array_agg(captures[1] ORDER BY captures[1])
    INTO v_actual
  FROM regexp_matches(v_old, '''([^'']+)''', 'g') AS matches(captures);

  SELECT array_agg(provider ORDER BY provider)
    INTO v_expected
  FROM unnest(ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool'
  ]::text[]) AS provider;

  IF v_actual IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Baseline CHECK changed before validation. Actual: %, expected: %', v_actual, v_expected;
  END IF;

  SELECT array_agg(captures[1] ORDER BY captures[1])
    INTO v_actual
  FROM regexp_matches(v_new, '''([^'']+)''', 'g') AS matches(captures);

  SELECT array_agg(provider ORDER BY provider)
    INTO v_expected
  FROM unnest(ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool',
    'raastin','sarrafex','phinix','arzinja'
  ]::text[]) AS provider;

  IF v_actual IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Stage 2 candidate CHECK is not the exact 17-provider set. Actual: %, expected: %', v_actual, v_expected;
  END IF;
END;
$stage2_preflight$;

ALTER TABLE public.exchange_asset_observations
  VALIDATE CONSTRAINT exchange_asset_observations_exchange_check_v2;

COMMIT;

-- =========================================================================
-- STAGE 3/3 — Brief name swap after v2 is validated. This transaction
-- obtains ACCESS EXCLUSIVE only for the metadata swap, bounded by 3 seconds.
-- =========================================================================
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '60s';

DO $stage3_preflight$
DECLARE
  v_old text;
  v_new text;
  v_actual text[];
  v_expected text[];
  v_validated boolean;
  v_old_validated boolean;
BEGIN
  SELECT pg_get_constraintdef(oid), convalidated
    INTO v_old, v_old_validated
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check'
    AND contype = 'c';

  SELECT pg_get_constraintdef(oid), convalidated
    INTO v_new, v_validated
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check_v2'
    AND contype = 'c';

  IF v_old IS NULL OR v_old_validated IS DISTINCT FROM true
     OR v_new IS NULL OR v_validated IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Stage 3 requires both exact CHECKs to be validated';
  END IF;

  SELECT array_agg(captures[1] ORDER BY captures[1])
    INTO v_actual
  FROM regexp_matches(v_old, '''([^'']+)''', 'g') AS matches(captures);

  SELECT array_agg(provider ORDER BY provider)
    INTO v_expected
  FROM unnest(ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool'
  ]::text[]) AS provider;

  IF v_actual IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Baseline CHECK changed before swap. Actual: %, expected: %', v_actual, v_expected;
  END IF;

  SELECT array_agg(captures[1] ORDER BY captures[1])
    INTO v_actual
  FROM regexp_matches(v_new, '''([^'']+)''', 'g') AS matches(captures);

  SELECT array_agg(provider ORDER BY provider)
    INTO v_expected
  FROM unnest(ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool',
    'raastin','sarrafex','phinix','arzinja'
  ]::text[]) AS provider;

  IF v_actual IS DISTINCT FROM v_expected THEN
    RAISE EXCEPTION 'Validated v2 CHECK is not the exact 17-provider set. Actual: %, expected: %', v_actual, v_expected;
  END IF;
END;
$stage3_preflight$;

ALTER TABLE public.exchange_asset_observations
  DROP CONSTRAINT exchange_asset_observations_exchange_check;

ALTER TABLE public.exchange_asset_observations
  RENAME CONSTRAINT exchange_asset_observations_exchange_check_v2
  TO exchange_asset_observations_exchange_check;

COMMIT;

-- =========================================================================
-- ROLLBACK
-- =========================================================================
-- A) If Stage 1 or Stage 2 completed but Stage 3 has NOT run:
-- The original 13-provider CHECK is still active. Remove only the extra
-- candidate CHECK in a short transaction:
--
-- BEGIN;
-- SET LOCAL lock_timeout = '3s';
-- ALTER TABLE public.exchange_asset_observations
--   DROP CONSTRAINT exchange_asset_observations_exchange_check_v2;
-- COMMIT;
--
-- B) If Stage 3 completed, rollback is allowed only if no Raastin/Sarrafex/Phinix/Arzinja
-- observations exist. Use three separate transactions, preserving the same
-- short-lock / validate-outside-ACCESS-EXCLUSIVE discipline:
--
-- B1 — Add old 13-provider CHECK under a temporary name, NOT VALID:
-- BEGIN;
-- SET LOCAL lock_timeout = '3s';
-- SET LOCAL statement_timeout = '60s';
-- LOCK TABLE public.exchange_asset_observations IN ACCESS EXCLUSIVE MODE;
-- The explicit lock closes the gap between checking for new-provider rows
-- and installing the restrictive NOT VALID CHECK; no concurrent insert can
-- race into that gap.
-- DO $rollback_preflight$
-- BEGIN
--   IF EXISTS (
--     SELECT 1 FROM public.exchange_asset_observations
--     WHERE exchange IN ('raastin','sarrafex','phinix','arzinja')
--   ) THEN
--     RAISE EXCEPTION 'Rollback blocked: Raastin/Sarrafex observations exist';
--   END IF;
--   IF NOT EXISTS (
--     SELECT 1 FROM pg_constraint
--     WHERE conrelid = 'public.exchange_asset_observations'::regclass
--       AND conname = 'exchange_asset_observations_exchange_check'
--       AND convalidated
--   ) THEN
--     RAISE EXCEPTION 'Expected validated 17-provider CHECK is missing';
--   END IF;
-- END;
-- $rollback_preflight$;
-- ALTER TABLE public.exchange_asset_observations
--   ADD CONSTRAINT exchange_asset_observations_exchange_check_v2
--   CHECK (exchange = ANY (ARRAY[
--     'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
--     'bit24','balinex','abantether','okex','tetherland','kifpool'
--   ]::text[]))
--   NOT VALID;
-- COMMIT;
--
-- B2 — Validate the old set in its own transaction:
-- BEGIN;
-- SET LOCAL lock_timeout = '3s';
-- SET LOCAL statement_timeout = '5min';
-- ALTER TABLE public.exchange_asset_observations
--   VALIDATE CONSTRAINT exchange_asset_observations_exchange_check_v2;
-- COMMIT;
--
-- B3 — Brief swap back. Preflight both exact sets and validation state
-- before dropping either CHECK:
-- BEGIN;
-- SET LOCAL lock_timeout = '3s';
-- SET LOCAL statement_timeout = '60s';
-- DO $rollback_swap_preflight$
-- DECLARE
--   v_current text;
--   v_candidate text;
--   v_actual text[];
--   v_expected text[];
--   v_validated boolean;
--   v_current_validated boolean;
-- BEGIN
--   SELECT pg_get_constraintdef(oid), convalidated
--     INTO v_current, v_current_validated
--   FROM pg_constraint
--   WHERE conrelid = 'public.exchange_asset_observations'::regclass
--     AND conname = 'exchange_asset_observations_exchange_check'
--     AND contype = 'c';
--   SELECT pg_get_constraintdef(oid), convalidated
--     INTO v_candidate, v_validated
--   FROM pg_constraint
--   WHERE conrelid = 'public.exchange_asset_observations'::regclass
--     AND conname = 'exchange_asset_observations_exchange_check_v2'
--     AND contype = 'c';
--   IF v_current IS NULL OR v_current_validated IS DISTINCT FROM true
--      OR v_candidate IS NULL OR v_validated IS DISTINCT FROM true THEN
--     RAISE EXCEPTION 'Rollback swap requires both current and candidate CHECKs validated';
--   END IF;
--   SELECT array_agg(captures[1] ORDER BY captures[1]) INTO v_actual
--   FROM regexp_matches(v_current, '''([^'']+)''', 'g') AS matches(captures);
--   SELECT array_agg(provider ORDER BY provider) INTO v_expected
--   FROM unnest(ARRAY[
--     'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
--     'bit24','balinex','abantether','okex','tetherland','kifpool',
--     'raastin','sarrafex','phinix','arzinja'
--   ]::text[]) AS provider;
--   IF v_actual IS DISTINCT FROM v_expected THEN
--     RAISE EXCEPTION 'Current CHECK is not the exact 17-provider set. Actual: %, expected: %', v_actual, v_expected;
--   END IF;
--   SELECT array_agg(captures[1] ORDER BY captures[1]) INTO v_actual
--   FROM regexp_matches(v_candidate, '''([^'']+)''', 'g') AS matches(captures);
--   SELECT array_agg(provider ORDER BY provider) INTO v_expected
--   FROM unnest(ARRAY[
--     'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
--     'bit24','balinex','abantether','okex','tetherland','kifpool'
--   ]::text[]) AS provider;
--   IF v_actual IS DISTINCT FROM v_expected THEN
--     RAISE EXCEPTION 'Rollback candidate is not the exact 13-provider set. Actual: %, expected: %', v_actual, v_expected;
--   END IF;
-- END;
-- $rollback_swap_preflight$;
-- ALTER TABLE public.exchange_asset_observations
--   DROP CONSTRAINT exchange_asset_observations_exchange_check;
-- ALTER TABLE public.exchange_asset_observations
--   RENAME CONSTRAINT exchange_asset_observations_exchange_check_v2
--   TO exchange_asset_observations_exchange_check;
-- COMMIT;
--
-- Do not execute either rollback path automatically. Re-audit current
-- pg_constraint state and obtain explicit owner approval first.
