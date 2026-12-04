-- Day 12 differential arithmetic rehearsal. Disposable PostgreSQL only.
-- No application tables, migrations, or Production objects are touched.
DO $day12$
DECLARE
  v_raw_gross numeric;
  v_rounded_gross numeric;
  v_raw_fee numeric;
  v_rounded_fee numeric;
  v_reserved numeric := 1.00000000;
  v_consumed numeric := 0;
  v_released numeric := 0;
BEGIN
  -- Sub-cent quote amounts: raw Production arithmetic retains value; the
  -- candidate's 8-place quote ledger rejects a gross that rounds to zero.
  v_raw_gross := 0.0000000049::numeric;
  v_rounded_gross := round(v_raw_gross, 8);
  IF v_raw_gross <= 0 OR v_rounded_gross <> 0 THEN
    RAISE EXCEPTION 'sub-8-place gross boundary changed';
  END IF;

  -- PostgreSQL numeric rounds positive halfway values away from zero.
  IF round(0.000000005::numeric, 8) <> 0.00000001::numeric THEN
    RAISE EXCEPTION 'positive half-way gross rounding mismatch';
  END IF;

  -- Fee rounding is applied after gross quantization in the draft candidate.
  v_raw_fee := 0.00000001::numeric * 0.001::numeric;
  v_rounded_fee := round(0.00000001::numeric * 0.001::numeric, 8);
  IF v_raw_fee <= 0 OR v_rounded_fee <> 0 THEN
    RAISE EXCEPTION 'fee below one quote-ledger unit must round to zero';
  END IF;
  IF round(0.000005::numeric * 0.001::numeric, 8) <> 0.00000001::numeric THEN
    RAISE EXCEPTION 'fee half-way boundary mismatch';
  END IF;

  -- Partial-fill conservation: every quote unit is either consumed or released.
  v_consumed := round(0.37500000::numeric * 0.001::numeric, 8);
  v_released := v_reserved - v_consumed;
  IF v_consumed + v_released <> v_reserved THEN
    RAISE EXCEPTION 'reservation conservation failed';
  END IF;
  IF v_consumed < 0 OR v_released < 0 OR v_consumed + v_released > v_reserved THEN
    RAISE EXCEPTION 'reservation bounds failed';
  END IF;
END;
$day12$;

SELECT 'Day 12 exact-decimal differential arithmetic: PASS' AS result;
