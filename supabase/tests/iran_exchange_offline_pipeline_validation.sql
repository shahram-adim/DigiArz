-- The offline harness emits the same four new-provider rows as the Edge Function.
-- The schema-contract test expects the current Production CHECK to reject them;
-- therefore no rows may be persisted in this disposable pipeline database.
DO $$
DECLARE
  v_count bigint;
  v_constraint text;
BEGIN
  SELECT count(*) INTO v_count FROM public.exchange_asset_observations;
  IF v_count <> 1 OR NOT EXISTS (
    SELECT 1 FROM public.exchange_asset_observations
    WHERE exchange = 'wallex' AND market_symbol = 'SCHEMA-CONTRACT-USDT'
  ) THEN
    RAISE EXCEPTION 'Expected only the accepted legacy schema-contract row; observed % rows', v_count;
  END IF;

  SELECT pg_get_constraintdef(oid) INTO v_constraint
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check';

  IF v_constraint IS NULL
     OR position('kifpool' in v_constraint) = 0
     OR position('raastin' in v_constraint) > 0
     OR position('sarrafex' in v_constraint) > 0
     OR position('phinix' in v_constraint) > 0
     OR position('arzinja' in v_constraint) > 0 THEN
    RAISE EXCEPTION 'Disposable schema does not match the observed Production provider allowlist: %', v_constraint;
  END IF;
END;
$$;
SELECT 'new-provider upsert correctly rejected by current Production allowlist: PASS' AS result;
