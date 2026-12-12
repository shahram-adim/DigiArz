

SET ROLE anon;
DO $anon_read$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.market_prices_with_toman_exact;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'anon must read only the one fresh enabled-pair fallback row; got %',v_count;
  END IF;
END
$anon_read$;
RESET ROLE;

SET ROLE authenticated;
DO $authenticated_read$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.market_prices_with_toman_exact;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'authenticated must read only the one fresh enabled-pair fallback row; got %',v_count;
  END IF;
END
$authenticated_read$;
RESET ROLE;

DO $verify$
DECLARE
  v_count integer;
  v_id text;
  v_price numeric;
  v_options text[];
BEGIN
  SELECT count(*),min(coingecko_id),min(price_toman_exact)
    INTO v_count,v_id,v_price
  FROM public.market_prices_with_toman_exact;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'Expected only one eligible fallback row; got %',v_count;
  END IF;
  IF v_id <> 'micro-coin' THEN
    RAISE EXCEPTION 'Unexpected canonical ID in fallback view: %',v_id;
  END IF;
  IF v_price IS DISTINCT FROM 0.000000001::numeric THEN
    RAISE EXCEPTION 'Fractional Toman value was rounded or changed: %',v_price;
  END IF;

  UPDATE public.market_fx_rates
  SET updated_at=now()-interval '31 minutes',is_stale=false
  WHERE symbol='USD_IRT';
  SELECT count(*) INTO v_count FROM public.market_prices_with_toman_exact;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'Stale USD_IRT rate must exclude all fallback rows; got %',v_count;
  END IF;

  UPDATE public.market_fx_rates
  SET updated_at=now(),is_stale=true
  WHERE symbol='USD_IRT';
  SELECT count(*) INTO v_count FROM public.market_prices_with_toman_exact;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'Explicitly stale USD_IRT rate must exclude all fallback rows; got %',v_count;
  END IF;

  SELECT pg_catalog.pg_get_userbyid(c.relowner),c.reloptions
    INTO v_id,v_options
  FROM pg_catalog.pg_class c
  WHERE c.oid='public.market_prices_with_toman_exact'::regclass;
  IF v_id <> 'postgres' THEN
    RAISE EXCEPTION 'Unexpected view owner: %',v_id;
  END IF;
  IF NOT ('security_invoker=true'=ANY(v_options)) THEN
    RAISE EXCEPTION 'Expected security_invoker view option, got %',v_options;
  END IF;
END
$verify$;
