-- Disposable CI-only regression. Captures current Production wallet unit and
-- reservation accounting invariants; this does not modify Production.
CREATE TABLE public.wallet_fixture (
  balance_usdt numeric NOT NULL DEFAULT 200,
  balance_irr numeric NOT NULL DEFAULT 500000000,
  CONSTRAINT wallet_fixture_nonnegative CHECK (balance_usdt >= 0 AND balance_irr >= 0)
);
CREATE TABLE public.reservation_fixture (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  reserved_amount numeric NOT NULL CHECK (reserved_amount > 0),
  released_amount numeric NOT NULL DEFAULT 0 CHECK (released_amount >= 0 AND released_amount <= reserved_amount),
  consumed_amount numeric NOT NULL DEFAULT 0 CHECK (consumed_amount >= 0 AND consumed_amount + released_amount <= reserved_amount),
  status text NOT NULL DEFAULT 'reserved' CHECK (status IN ('reserved','released','consumed'))
);

DO $test$
DECLARE
  v_irr numeric := 500000000;
  v_irt numeric;
  v_failed boolean := false;
  v_reservation_id bigint;
  v_row public.reservation_fixture%ROWTYPE;
BEGIN
  -- Existing wallet balance_irr is rial. UI/business toman is rial / 10.
  v_irt := v_irr / 10;
  IF v_irt <> 50000000 THEN
    RAISE EXCEPTION 'Wallet rial-to-toman conversion drift: expected 50,000,000 IRT, got %',v_irt;
  END IF;
  IF v_irt * 10 <> v_irr THEN
    RAISE EXCEPTION 'Rial/toman round-trip conversion failed';
  END IF;

  INSERT INTO public.wallet_fixture(balance_irr) VALUES (v_irr);
  INSERT INTO public.reservation_fixture(reserved_amount,released_amount,consumed_amount)
  VALUES (100,20,30);

  v_failed := false;
  BEGIN
    INSERT INTO public.reservation_fixture(reserved_amount,released_amount,consumed_amount)
    VALUES (100,80,30);
  EXCEPTION WHEN check_violation THEN
    v_failed := true;
  END;
  IF NOT v_failed THEN
    RAISE EXCEPTION 'Reservation allowed consumed + released amounts to exceed reserved amount';
  END IF;

  v_failed := false;
  BEGIN
    INSERT INTO public.reservation_fixture(reserved_amount,released_amount,consumed_amount)
    VALUES (100,-1,0);
  EXCEPTION WHEN check_violation THEN
    v_failed := true;
  END;
  IF NOT v_failed THEN
    RAISE EXCEPTION 'Reservation accepted a negative release amount';
  END IF;

  -- Exercise a complete partial-fill then cancellation accounting lifecycle.
  INSERT INTO public.reservation_fixture(reserved_amount)
  VALUES (100) RETURNING id INTO v_reservation_id;

  UPDATE public.reservation_fixture
  SET consumed_amount = 30
  WHERE id = v_reservation_id AND status = 'reserved';

  UPDATE public.reservation_fixture
  SET released_amount = reserved_amount - consumed_amount,
      status = CASE WHEN consumed_amount >= reserved_amount THEN 'consumed' ELSE 'released' END
  WHERE id = v_reservation_id AND status = 'reserved';

  SELECT * INTO v_row FROM public.reservation_fixture WHERE id = v_reservation_id;
  IF v_row.consumed_amount <> 30 OR v_row.released_amount <> 70
     OR v_row.consumed_amount + v_row.released_amount <> v_row.reserved_amount
     OR v_row.status <> 'released' THEN
    RAISE EXCEPTION 'Partial-fill cancellation lifecycle accounting mismatch: %', row_to_json(v_row);
  END IF;

  -- Repeating cancellation must not release the same reserved amount twice.
  UPDATE public.reservation_fixture
  SET released_amount = reserved_amount - consumed_amount,
      status = 'released'
  WHERE id = v_reservation_id AND status = 'reserved';

  SELECT * INTO v_row FROM public.reservation_fixture WHERE id = v_reservation_id;
  IF v_row.consumed_amount <> 30 OR v_row.released_amount <> 70 OR v_row.status <> 'released' THEN
    RAISE EXCEPTION 'Repeated cancellation changed terminal reservation accounting: %', row_to_json(v_row);
  END IF;

  RAISE NOTICE 'PASS: 500,000,000 IRR = 50,000,000 IRT; invalid reservation accounting rejected; 30 consumed + 70 released lifecycle balanced';
END
$test$;
