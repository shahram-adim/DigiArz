DO $verify$
DECLARE v_bad integer;
BEGIN
  SELECT count(*) INTO v_bad
  FROM information_schema.columns
  WHERE table_schema='public'
    AND ((table_name='market_toman_prices' AND column_name IN ('price_toman','bid_toman','ask_toman','high_24h_toman','low_24h_toman'))
      OR (table_name='market_toman_price_history' AND column_name IN ('price_toman','bid_toman','ask_toman')))
    AND (numeric_precision <> 30 OR numeric_scale <> 10);
  IF v_bad <> 0 THEN RAISE EXCEPTION 'A failed widening attempt partially changed column types'; END IF;
END
$verify$;
