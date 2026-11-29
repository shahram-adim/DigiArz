-- Contract copied from the read-only Production pg_constraint definition.
-- This test intentionally asserts that the current schema rejects the two
-- newly added providers until an approved schema migration is prepared/applied.
DO $$
DECLARE
  v_definition text;
  v_constraint text;
BEGIN
  SELECT pg_get_constraintdef(oid) INTO v_definition
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check';

  IF v_definition IS NULL THEN
    RAISE EXCEPTION 'Missing Production exchange allowlist CHECK constraint';
  END IF;

  FOREACH v_constraint IN ARRAY ARRAY[
    'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
    'bit24','balinex','abantether','okex','tetherland','kifpool'
  ] LOOP
    IF position(v_constraint in v_definition) = 0 THEN
      RAISE EXCEPTION 'Production allowlist unexpectedly omits existing provider %: %', v_constraint, v_definition;
    END IF;
  END LOOP;

  IF position('raastin' in v_definition) > 0 OR position('sarrafex' in v_definition) > 0 THEN
    RAISE EXCEPTION 'Production allowlist changed; review this contract test before updating it: %', v_definition;
  END IF;
END;
$$;

INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, source_url, source_payload, is_active)
VALUES
  ('wallex', 'SCHEMA-CONTRACT-USDT', 'SCHEMA-CONTRACT', 'USDT', 'https://example.test', '{}'::jsonb, false);

DO $$
DECLARE
  v_constraint text;
BEGIN
  BEGIN
    INSERT INTO public.exchange_asset_observations
      (exchange, market_symbol, base_symbol, quote_symbol, source_url, source_payload, is_active)
    VALUES
      ('raastin', 'SCHEMA-CONTRACT-RAASTIN', 'RAASTIN', 'USDT', 'https://example.test', '{}'::jsonb, false);
    RAISE EXCEPTION 'Raastin unexpectedly passed the current Production CHECK';
  EXCEPTION WHEN check_violation THEN
    GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
    IF v_constraint <> 'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
  END;

  BEGIN
    INSERT INTO public.exchange_asset_observations
      (exchange, market_symbol, base_symbol, quote_symbol, source_url, source_payload, is_active)
    VALUES
      ('sarrafex', 'SCHEMA-CONTRACT-SARRAFEX', 'SARRAFEX', 'USDT', 'https://example.test', '{}'::jsonb, false);
    RAISE EXCEPTION 'Sarrafex unexpectedly passed the current Production CHECK';
  EXCEPTION WHEN check_violation THEN
    GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
    IF v_constraint <> 'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
  END;
END;
$$;

SELECT 'Production exchange allowlist contract: PASS (legacy accepted; Raastin/Sarrafex rejected)' AS result;
