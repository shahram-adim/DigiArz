-- Diagnostic characterization only: demonstrates the current 18-place gross/fee
-- amount versus the 8-place USDT settlement boundary. Disposable PostgreSQL CI only.
-- A PASS means the discrepancy is reproduced, NOT that accounting is approved.
DO $test$
DECLARE
  v_gross numeric := 10.123456789::numeric * 0.25::numeric;
  v_fee numeric;
  v_reserved numeric;
  v_ledger numeric;
  v_per_fill_delta numeric;
  v_four_fill_delta numeric;
BEGIN
  v_fee := v_gross * 0.001::numeric;
  v_reserved := v_gross + v_fee;
  v_ledger := round(v_reserved, 8);
  v_per_fill_delta := v_reserved - v_ledger;
  v_four_fill_delta := v_per_fill_delta * 4;

  IF v_reserved <> 2.53339506144725::numeric THEN
    RAISE EXCEPTION 'unexpected high-precision reserved amount: %', v_reserved;
  END IF;
  IF v_ledger <> 2.53339506::numeric THEN
    RAISE EXCEPTION 'unexpected 8-place ledger amount: %', v_ledger;
  END IF;
  IF v_per_fill_delta <> 0.00000000144725::numeric THEN
    RAISE EXCEPTION 'unexpected per-fill precision delta: %', v_per_fill_delta;
  END IF;
  IF v_four_fill_delta <> 0.00000000578900::numeric THEN
    RAISE EXCEPTION 'unexpected four-fill accumulated delta: %', v_four_fill_delta;
  END IF;

  RAISE NOTICE 'DIAGNOSTIC ONLY: reservation %, 8-place ledger %, per-fill delta %, four-fill delta %',
    v_reserved, v_ledger, v_per_fill_delta, v_four_fill_delta;
END
$test$;
SELECT 'precision-boundary discrepancy reproduced; accounting policy remains unresolved' AS result;
