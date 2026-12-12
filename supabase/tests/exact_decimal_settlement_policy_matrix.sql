-- Draft settlement-policy matrix: disposable PostgreSQL CI only.
-- This validates arithmetic semantics, NOT the production worker, schema parity,
-- reservation lifecycle, or approval to deploy. The candidate policy quantizes
-- gross and fee independently to the wallet/ledger scale before deriving total.
DO $policy$
DECLARE
  v_gross numeric;
  v_fee numeric;
  v_total numeric;
  v_net numeric;
  v_sum numeric := 0;
  v_i integer;
BEGIN
  -- Four partial BUY fills: all accounting legs must use the same settled total.
  FOR v_i IN 1..4 LOOP
    v_gross := round(0.25::numeric * 10.123456789::numeric, 8);
    v_fee := round(v_gross * 0.001::numeric, 8);
    v_total := v_gross + v_fee;
    IF v_gross <> 2.53086420 OR v_fee <> 0.00253086
       OR v_total <> 2.53339506 THEN
      RAISE EXCEPTION 'unexpected BUY quantization on fill %: gross %, fee %, total %',
        v_i, v_gross, v_fee, v_total;
    END IF;
    v_sum := v_sum + v_total;
  END LOOP;
  IF v_sum <> 10.13358024 THEN
    RAISE EXCEPTION 'four-fill BUY wallet/reservation/ledger total mismatch: %', v_sum;
  END IF;

  -- SELL settlement: wallet credit and quote ledger use the same net amount.
  v_gross := round(1.234567895::numeric, 8);
  v_fee := round(v_gross * 0.001::numeric, 8);
  v_net := v_gross - v_fee;
  IF v_gross <> 1.23456790 OR v_fee <> 0.00123457
     OR v_net <> 1.23333333 THEN
    RAISE EXCEPTION 'unexpected SELL quantization: gross %, fee %, net %',
      v_gross, v_fee, v_net;
  END IF;

  -- Tiny positive base fill must be rejected when quote gross quantizes to zero.
  v_gross := round(0.000000001::numeric * 0.1::numeric, 8);
  IF v_gross <> 0 THEN
    RAISE EXCEPTION 'tiny-value guard fixture should quantize to zero, got %', v_gross;
  END IF;

  -- Insufficient reservation must reject the settled total, not raw precision.
  v_gross := round(0.25::numeric * 10.123456789::numeric, 8);
  v_fee := round(v_gross * 0.001::numeric, 8);
  v_total := v_gross + v_fee;
  IF NOT (2.533395059::numeric < v_total) THEN
    RAISE EXCEPTION 'insufficient-reservation boundary fixture is invalid';
  END IF;

  -- Fee half-way boundary uses PostgreSQL numeric round semantics.
  IF round(0.000000005::numeric, 8) <> 0.00000001 THEN
    RAISE EXCEPTION 'unexpected PostgreSQL numeric half-way rounding semantics';
  END IF;
END
$policy$;
SELECT 'draft 8-place quote settlement arithmetic matrix: PASS (arithmetic only)' AS result;
