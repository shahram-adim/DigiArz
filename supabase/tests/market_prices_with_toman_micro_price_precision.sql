-- Disposable PostgreSQL regression: USD-to-Toman conversion must retain positive micro-prices.
-- This test intentionally contrasts the legacy whole-Toman view expression with
-- the exact numeric candidate. It does not create or alter any Production object.

DO $test$
DECLARE
  v_usd numeric(38,18) := 0.000000000000000001;
  v_fx numeric(30,10) := 1000000000;
  v_exact_toman numeric;
  v_legacy_rounded_toman numeric;
BEGIN
  v_exact_toman := v_usd * v_fx;
  v_legacy_rounded_toman := round(v_usd * v_fx, 0);

  IF v_exact_toman <> 0.000000001::numeric THEN
    RAISE EXCEPTION 'Exact USD-to-Toman multiplication changed: %', v_exact_toman;
  END IF;
  IF v_exact_toman <= 0 THEN
    RAISE EXCEPTION 'Positive USD micro-price became non-positive after conversion: %', v_exact_toman;
  END IF;
  IF v_legacy_rounded_toman <> 0 THEN
    RAISE EXCEPTION 'Fixture no longer demonstrates legacy whole-Toman rounding: %', v_legacy_rounded_toman;
  END IF;
  IF NOT (v_exact_toman > v_legacy_rounded_toman) THEN
    RAISE EXCEPTION 'Exact conversion must retain more value than legacy rounded conversion';
  END IF;
END
$test$;
