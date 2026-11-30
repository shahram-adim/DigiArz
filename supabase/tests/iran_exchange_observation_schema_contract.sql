-- Contract copied from the read-only Production pg_constraint definition.
-- This test intentionally asserts that the current schema rejects the four
-- newly added providers until an approved schema migration is prepared/applied.
DO $schema_contract$
DECLARE
  v_definition text;
  v_actual text[];
  v_expected text[];
BEGIN
  SELECT pg_get_constraintdef(oid) INTO v_definition
  FROM pg_constraint
  WHERE conrelid = 'public.exchange_asset_observations'::regclass
    AND conname = 'exchange_asset_observations_exchange_check';

  IF v_definition IS NULL THEN
    RAISE EXCEPTION 'Missing Production exchange allowlist CHECK constraint';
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
    RAISE EXCEPTION 'Production allowlist differs from the exact expected 13-provider set. Actual: %, expected: %', v_actual, v_expected;
  END IF;
END;
$$schema_contract$;

INSERT INTO public.exchange_asset_observations
  (exchange, market_symbol, base_symbol, quote_symbol, source_url, source_payload, is_active)
VALUES
  ('wallex', 'SCHEMA-CONTRACT-USDT', 'SCHEMA-CONTRACT', 'USDT', 'https://example.test', '{}'::jsonb, false);

DO $schema_contract$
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
 
  BEGIN
    INSERT INTO public.exchange_asset_observations
      (exchange, market_symbol, base_symbol, quote_symbol, source_url, source_payload, is_active)
    VALUES
      ('phinix', 'SCHEMA-CONTRACT-PHINIX', 'PHINIX', 'TMN', 'https://api.phinix.ir/v1/markets', '{}'::jsonb, false);
    RAISE EXCEPTION 'Phinix unexpectedly passed the current Production CHECK';
  EXCEPTION WHEN check_violation THEN
    GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
    IF v_constraint <> 'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
  END;
  BEGIN
    INSERT INTO public.exchange_asset_observations
      (exchange, market_symbol, base_symbol, quote_symbol, source_url, source_payload, is_active)
    VALUES
      ('arzinja', 'SCHEMA-CONTRACT-ARZINJA', 'ARZINJA', 'IRT', 'https://api-v2.arzinja.app/api/v1/services/market/all-market', '{}'::jsonb, false);
    RAISE EXCEPTION 'Arzinja unexpectedly passed the current Production CHECK';
  EXCEPTION WHEN check_violation THEN
    GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
    IF v_constraint <> 'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
  END;
END;
$schema_contract$;

SELECT 'Production exchange allowlist contract: PASS (legacy accepted; Raastin/Sarrafex/Phinix/Arzinja rejected)' AS result;
