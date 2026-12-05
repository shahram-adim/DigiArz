-- Disposable CI guard: fail if the pinned live function snapshot drifts.
-- Hashes were captured by read-only pg_get_functiondef SELECTs on 2026-12-02.
-- This asserts exact function source loaded into the disposable PostgreSQL DB.
-- Never run against or apply to Supabase Production.
DO $fingerprints$
DECLARE
  v_name text;
  v_expected text;
  v_actual text;
  v_item record;
BEGIN
  FOR v_item IN
    SELECT * FROM (VALUES
      ('public.execute_demo_trade(text,text,numeric,numeric)', '4289e358b0c7293fc33f86c2511486d7'),
      ('public.place_limit_order(text,text,numeric,numeric)', '3eab167c47bf8ff2e1705b9f243380ec'),
      ('public.process_limit_orders()', '00ab429596fb99392666632967cde9c0'),
      ('public.place_conditional_exit_order(text,text,numeric,numeric)', 'e4de4667d89e6663f04d92d47ac4d5cf'),
      ('public.process_conditional_orders()', '5cfbf0e2e73474ae64e42643b3feb28a'),
      ('public.refresh_market_prices()', '3788666d57957a66bf59031f54ceff03'),
      ('private.guard_active_account_writes()', '29b8e23c1de8eb4762a8cf1a9c9343ce')
    ) AS expected(function_identity, expected_md5)
  LOOP
    v_name := v_item.function_identity;
    v_expected := v_item.expected_md5;
    EXECUTE format('SELECT md5(pg_get_functiondef(%L::regprocedure))', v_name)
      INTO v_actual;
    IF v_actual IS DISTINCT FROM v_expected THEN
      RAISE EXCEPTION 'Live function snapshot fingerprint mismatch for %: expected %, got %',
        v_name, v_expected, v_actual;
    END IF;
  END LOOP;
  RAISE NOTICE 'All seven pinned live function definitions match their 2026-12-02 catalog fingerprints.';
END
$fingerprints$;
