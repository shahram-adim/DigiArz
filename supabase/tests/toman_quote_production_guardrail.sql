-- Disposable CI regression only. Mirrors the live quote/fee constraints captured
-- from DigiArz Production on 2026-12-24. Never run this file on Production.
CREATE TABLE public.crypto_assets (
  coingecko_id text PRIMARY KEY
);
CREATE TABLE public.demo_trading_pairs (
  pair_symbol text PRIMARY KEY,
  base_coingecko_id text NOT NULL REFERENCES public.crypto_assets(coingecko_id),
  quote_asset text NOT NULL DEFAULT 'USDT',
  is_enabled boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT demo_trading_pairs_quote_check CHECK (quote_asset = 'USDT'),
  CONSTRAINT demo_trading_pairs_symbol_format CHECK (pair_symbol ~ '^[A-Z0-9]{2,15}USDT$'),
  CONSTRAINT demo_trading_pairs_unique_base UNIQUE (base_coingecko_id)
);
CREATE TABLE public.demo_trading_fees (
  quote_asset text PRIMARY KEY CHECK (quote_asset ~ '^[A-Z0-9]{2,12}$'),
  maker_fee_rate numeric NOT NULL CHECK (maker_fee_rate >= 0 AND maker_fee_rate <= 0.05),
  taker_fee_rate numeric NOT NULL CHECK (taker_fee_rate >= 0 AND taker_fee_rate <= 0.05),
  is_enabled boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.crypto_assets(coingecko_id) VALUES ('fixture-coin');
INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id)
VALUES ('FIXTUREUSDT','fixture-coin');
INSERT INTO public.demo_trading_fees(quote_asset,maker_fee_rate,taker_fee_rate)
VALUES ('USDT',0.001,0.0013),('IRR',0.0025,0.0025);

CREATE FUNCTION public.fixture_fee_rate(p_quote_asset text,p_liquidity text)
RETURNS numeric LANGUAGE plpgsql STABLE SET search_path TO ''
AS $fn$
DECLARE v_rate numeric;
BEGIN
  SELECT CASE lower(p_liquidity)
    WHEN 'maker' THEN maker_fee_rate
    WHEN 'taker' THEN taker_fee_rate
    ELSE NULL
  END INTO v_rate
  FROM public.demo_trading_fees
  WHERE quote_asset=p_quote_asset AND is_enabled IS TRUE;
  IF v_rate IS NULL THEN
    RAISE EXCEPTION 'No enabled fee policy for quote asset %',p_quote_asset;
  END IF;
  RETURN v_rate;
END
$fn$;

DO $test$
DECLARE v_failed boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id,quote_asset)
    VALUES ('FIXTUREIRT','fixture-coin','IRT');
  EXCEPTION WHEN check_violation THEN
    v_failed := true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'IRT pair unexpectedly passed the captured Production quote constraint'; END IF;

  v_failed := false;
  BEGIN
    INSERT INTO public.demo_trading_pairs(pair_symbol,base_coingecko_id)
    VALUES ('FIXTURE2USDT','fixture-coin');
  EXCEPTION WHEN unique_violation THEN
    v_failed := true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'duplicate-base fixture was unexpectedly accepted'; END IF;

  IF public.fixture_fee_rate('USDT','maker') <> 0.001
     OR public.fixture_fee_rate('USDT','taker') <> 0.0013
     OR public.fixture_fee_rate('IRR','maker') <> 0.0025 THEN
    RAISE EXCEPTION 'Captured fee rates do not match expected Production snapshot';
  END IF;

  v_failed := false;
  BEGIN
    PERFORM public.fixture_fee_rate('IRT','taker');
  EXCEPTION WHEN raise_exception THEN
    v_failed := true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Missing IRT fee policy did not fail closed'; END IF;

  RAISE NOTICE 'PASS: current Production quote constraints and missing IRT fee policy fail closed';
END
$test$;
