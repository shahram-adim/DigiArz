-- Arithmetic-only regression for the draft Market buy reservation rounding.
-- Disposable PostgreSQL only. This proves numeric(50,24) never rounds the
-- prototype's buffered notional downward; it does NOT approve 100 bps as
-- product policy or validate the full RPC/schema provenance.
DO $market_reservation_quantum$
DECLARE
  v_quantum CONSTANT numeric := 0.000000000000000000000001;
  v_buffer CONSTANT numeric := 1.01;
  v_notional numeric;
  v_buffered numeric;
  v_rounded numeric;
  v_stored numeric(50,24);
  v_cases integer := 0;
BEGIN
  -- Values straddle a 1e-24 boundary after applying the prototype buffer,
  -- including immediately below, exactly on, and immediately above 1.01.
  FOR v_notional IN
    SELECT unnest(ARRAY[
      0.999999999999999999999999::numeric,
      1.000000000000000000000000::numeric,
      1.000000000000000000000001::numeric,
      0.000000000000000000000001::numeric,
      0.000000000000000000000002::numeric,
      20.000000000000000000000001::numeric,
      99999999999999999999999999.999999999999999999999999::numeric
    ])
  LOOP
    v_buffered := v_notional * v_buffer;
    v_rounded := ceil(v_buffered / v_quantum) * v_quantum;
    v_stored := v_rounded::numeric(50,24);

    IF v_stored < v_buffered THEN
      RAISE EXCEPTION
        'Market reservation underflow: notional %, buffered %, rounded %, stored %',
        v_notional, v_buffered, v_rounded, v_stored;
    END IF;
    IF v_stored <> v_rounded THEN
      RAISE EXCEPTION
        'numeric(50,24) storage changed rounded quantum: rounded %, stored %',
        v_rounded, v_stored;
    END IF;
    v_cases := v_cases + 1;
  END LOOP;

  IF v_cases <> 7 THEN
    RAISE EXCEPTION 'Expected 7 Market reservation quantum cases, ran %', v_cases;
  END IF;
END;
$market_reservation_quantum$;

SELECT 'canonical Market reservation 1e-24 ceiling: PASS' AS result;
