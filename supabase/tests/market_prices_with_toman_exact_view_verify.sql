DO $verify$
DECLARE
  v_exact numeric;
  v_legacy numeric;
  v_owner text;
  v_options text[];
  v_acl text;
  v_columns text[];
BEGIN
  SELECT price_toman_exact INTO v_exact
  FROM public.market_prices_with_toman_exact WHERE symbol='MICROUSDT';
  IF v_exact IS DISTINCT FROM 0.000000001::numeric THEN
    RAISE EXCEPTION 'Versioned view lost fractional Toman precision: %',v_exact;
  END IF;

  -- Compatibility guarantee: old contract still returns its original whole-Toman value.
  SELECT price_toman INTO v_legacy
  FROM public.market_prices_with_toman WHERE symbol='MICROUSDT';
  IF v_legacy IS DISTINCT FROM 0::numeric THEN
    RAISE EXCEPTION 'Legacy view semantics unexpectedly changed: %',v_legacy;
  END IF;

  SELECT pg_catalog.pg_get_userbyid(c.relowner),c.reloptions,c.relacl::text
    INTO v_owner,v_options,v_acl
  FROM pg_catalog.pg_class c
  WHERE c.oid='public.market_prices_with_toman_exact'::regclass;
  IF v_owner <> 'postgres' THEN RAISE EXCEPTION 'New view owner changed: %',v_owner; END IF;
  IF NOT ('security_invoker=true'=ANY(v_options)) THEN
    RAISE EXCEPTION 'security_invoker option missing: %',v_options;
  END IF;
  IF v_acl NOT LIKE '%anon=%' OR v_acl NOT LIKE '%authenticated=%' OR v_acl NOT LIKE '%service_role=%' THEN
    RAISE EXCEPTION 'New view grants missing: %',v_acl;
  END IF;

  SELECT array_agg(a.attname::text ORDER BY a.attnum)
    INTO v_columns
  FROM pg_catalog.pg_attribute a
  WHERE a.attrelid='public.market_prices_with_toman_exact'::regclass
    AND a.attnum > 0 AND NOT a.attisdropped;
  IF v_columns IS DISTINCT FROM ARRAY[
    'symbol','price_usd','price_toman_exact','usd_rate_toman',
    'source','updated_at','fx_updated_at','fx_is_stale'
  ]::text[] THEN
    RAISE EXCEPTION 'Versioned view contract changed: %',v_columns;
  END IF;
END
$verify$;


-- Exercise the view as real API roles. This catches missing grants on the
-- underlying RLS-protected tables, not just ACL metadata on the view itself.
SET ROLE anon;
DO $anon_access$
DECLARE v_exact numeric;
BEGIN
  SELECT price_toman_exact INTO v_exact
  FROM public.market_prices_with_toman_exact WHERE symbol='MICROUSDT';
  IF v_exact IS DISTINCT FROM 0.000000001::numeric THEN
    RAISE EXCEPTION 'anon cannot read exact Toman view through base-table RLS: %',v_exact;
  END IF;
END
$anon_access$;
RESET ROLE;

SET ROLE authenticated;
DO $authenticated_access$
DECLARE v_exact numeric;
BEGIN
  SELECT price_toman_exact INTO v_exact
  FROM public.market_prices_with_toman_exact WHERE symbol='MICROUSDT';
  IF v_exact IS DISTINCT FROM 0.000000001::numeric THEN
    RAISE EXCEPTION 'authenticated cannot read exact Toman view through base-table RLS: %',v_exact;
  END IF;
END
$authenticated_access$;
RESET ROLE;

-- Prove that RLS is actually evaluated under each API role, not bypassed by
-- the table/view owner or a BYPASSRLS role. Add a deny policy temporarily,
-- query as the role, then remove it before the disposable test ends.
RESET ROLE;
CREATE POLICY market_prices_anon_deny_probe ON public.market_prices
  AS RESTRICTIVE FOR SELECT TO anon USING (false);
SET ROLE anon;
DO $anon_rls$
DECLARE v_count integer;
BEGIN
  IF current_user <> 'anon' THEN RAISE EXCEPTION 'anon probe did not SET ROLE'; END IF;
  SELECT count(*) INTO v_count FROM public.market_prices_with_toman_exact
  WHERE symbol='MICROUSDT';
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'anon RLS deny policy was bypassed; rows=%',v_count;
  END IF;
END
$anon_rls$;
RESET ROLE;
DROP POLICY market_prices_anon_deny_probe ON public.market_prices;

CREATE POLICY market_prices_authenticated_deny_probe ON public.market_prices
  AS RESTRICTIVE FOR SELECT TO authenticated USING (false);
SET ROLE authenticated;
DO $authenticated_rls$
DECLARE v_count integer;
BEGIN
  IF current_user <> 'authenticated' THEN
    RAISE EXCEPTION 'authenticated probe did not SET ROLE';
  END IF;
  SELECT count(*) INTO v_count FROM public.market_prices_with_toman_exact
  WHERE symbol='MICROUSDT';
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'authenticated RLS deny policy was bypassed; rows=%',v_count;
  END IF;
END
$authenticated_rls$;
RESET ROLE;
DROP POLICY market_prices_authenticated_deny_probe ON public.market_prices;
