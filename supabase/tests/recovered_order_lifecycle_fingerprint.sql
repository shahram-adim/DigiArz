-- Installs recovered schema and function definitions in a disposable PostgreSQL 17 DB.
-- Verifies source fingerprints; no trading function is invoked.

CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
$$ SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid $$;

\i supabase/tests/fixtures/recovered_order_lifecycle_schema_2026-12-01.sql
\i supabase/tests/fixtures/recovered_order_lifecycle_functions_2026-12-01.sql
\i supabase/tests/fixtures/recovered_order_lifecycle_helpers_2026-12-01.sql

CREATE TRIGGER guard_active_account_orders
BEFORE INSERT ON public.orders
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
CREATE TRIGGER guard_active_account_trades
BEFORE INSERT ON public.trades
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();
CREATE TRIGGER guard_active_account_transactions
BEFORE INSERT ON public.transactions
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();

DO $$
DECLARE
  item record;
  actual text;
BEGIN
  FOR item IN
    SELECT * FROM (VALUES
      ('cancel_conditional_exit_order(uuid)', 'efa4c8a200d299f76b0d2cbe2d0b49e9'),
      ('cancel_limit_order(uuid)', '69360684173b6aabebc5ff4e4de2eed9'),
      ('cancel_stop_limit_order(uuid)', '82cedc2c442b0c826a8684044aed5f8d'),
      ('place_conditional_exit_order(text,text,numeric,numeric)', 'e4de4667d89e6663f04d92d47ac4d5cf'),
      ('place_limit_order(text,text,numeric,numeric)', '3eab167c47bf8ff2e1705b9f243380ec'),
      ('place_stop_limit_order(text,text,numeric,numeric,numeric)', 'd6f4ff7478b83fbabbab519c7c711bcd'),
      ('process_conditional_orders()', '5cfbf0e2e73474ae64e42643b3feb28a'),
      ('process_limit_orders()', '00ab429596fb99392666632967cde9c0'),
      ('process_stop_limit_orders()', '66357ab4a2247019f22a8b6ab6eac6fe'),
      ('current_account_is_active()', 'd932cd1d0da21bb96bdc0a381f7dcbc3'),
      ('execute_demo_trade(text,text,numeric,numeric)', '4289e358b0c7293fc33f86c2511486d7'),
      ('get_demo_trading_fee_rate(text,text)', '546d80d7105228ed97da26c5ed0c7b7f'),
      ('private.guard_active_account_writes()', '29b8e23c1de8eb4762a8cf1a9c9343ce'),
      ('auth.uid()', 'ea3b41bf29e2ad573067939329aa088e')
    ) AS expected(signature, fingerprint)
  LOOP
    EXECUTE format(
      'SELECT md5(pg_get_functiondef(%L::regprocedure))',
      item.signature
    ) INTO actual;
    IF actual <> item.fingerprint THEN
      RAISE EXCEPTION 'Fingerprint mismatch for %: expected %, got %',
        item.signature, item.fingerprint, actual;
    END IF;
  END LOOP;
  RAISE NOTICE 'PASS: all fourteen recovered function fingerprints match against recovered schema fixture';
END;
$$;
