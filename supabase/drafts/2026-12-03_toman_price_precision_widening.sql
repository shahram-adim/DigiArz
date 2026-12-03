-- DRAFT ONLY — DO NOT APPLY TO PRODUCTION.
-- Preserve provider decimal strings with up to 22 fractional digits.
-- Current Kifpool matched-catalog read-only audit found 244/1,120 prices
-- with >10 fractional digits; the live public feed reaches 21 fractional digits. numeric(30,10) silently rounds them.
-- numeric(40,22) supports 18 integer digits and 22 fractional digits, leaving one digit of headroom over the live 21-digit observation; the audited maximum integer magnitude is 11 digits.
-- Preconditions: disposable PostgreSQL rehearsal, immediate Production rescan,
-- independent migration/security review, and explicit release approval.

BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

LOCK TABLE public.market_toman_prices, public.market_toman_price_history
  IN ACCESS EXCLUSIVE MODE;

DO $preflight$
DECLARE
  v_table text;
  v_column text;
  v_columns text[];
  v_precision integer;
  v_scale integer;
  v_invalid boolean;
BEGIN
  FOREACH v_table IN ARRAY ARRAY['market_toman_prices','market_toman_price_history'] LOOP
    IF pg_catalog.to_regclass('public.' || v_table) IS NULL THEN
      RAISE EXCEPTION 'Required table public.% is missing', v_table;
    END IF;

    IF v_table = 'market_toman_prices' THEN
      v_columns := ARRAY['price_toman','bid_toman','ask_toman','high_24h_toman','low_24h_toman'];
    ELSE
      v_columns := ARRAY['price_toman','bid_toman','ask_toman'];
    END IF;

    FOREACH v_column IN ARRAY v_columns LOOP
      SELECT c.numeric_precision, c.numeric_scale
      INTO v_precision, v_scale
      FROM information_schema.columns AS c
      WHERE c.table_schema='public' AND c.table_name=v_table AND c.column_name=v_column
        AND c.data_type='numeric';

      IF NOT FOUND THEN
        RAISE EXCEPTION 'Required numeric column public.%.% is missing or has an unexpected type', v_table, v_column;
      END IF;
      IF v_precision <> 30 OR v_scale <> 10 THEN
        RAISE EXCEPTION 'Unexpected type for public.%.%: numeric(%,%)', v_table, v_column, v_precision, v_scale;
      END IF;

      EXECUTE pg_catalog.format(
        'SELECT EXISTS (SELECT 1 FROM public.%I WHERE %I IS NOT NULL AND (abs(%I) >= 1000000000000000000::numeric OR scale(%I) > 22))',
        v_table, v_column, v_column, v_column
      ) INTO v_invalid;
      IF v_invalid THEN
        RAISE EXCEPTION 'Values in public.%.% exceed numeric(40,22) capacity', v_table, v_column;
      END IF;
    END LOOP;
  END LOOP;
END
$preflight$;

ALTER TABLE public.market_toman_prices
  ALTER COLUMN price_toman TYPE numeric(40,22) USING price_toman::numeric(40,22),
  ALTER COLUMN bid_toman TYPE numeric(40,22) USING bid_toman::numeric(40,22),
  ALTER COLUMN ask_toman TYPE numeric(40,22) USING ask_toman::numeric(40,22),
  ALTER COLUMN high_24h_toman TYPE numeric(40,22) USING high_24h_toman::numeric(40,22),
  ALTER COLUMN low_24h_toman TYPE numeric(40,22) USING low_24h_toman::numeric(40,22);

ALTER TABLE public.market_toman_price_history
  ALTER COLUMN price_toman TYPE numeric(40,22) USING price_toman::numeric(40,22),
  ALTER COLUMN bid_toman TYPE numeric(40,22) USING bid_toman::numeric(40,22),
  ALTER COLUMN ask_toman TYPE numeric(40,22) USING ask_toman::numeric(40,22);

COMMIT;
