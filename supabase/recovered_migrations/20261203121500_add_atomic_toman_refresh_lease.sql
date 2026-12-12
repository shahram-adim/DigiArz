-- RECOVERED SOURCE SNAPSHOT 20261203121500 (add_atomic_toman_refresh_lease), captured 2026-12-04 from the approved Toman rollout branch.
-- DO NOT REPLAY: this is an evidence archive, not a Production migration replay instruction.
-- The Production ledger records version/name, not SQL bytes; exact deployed statement parity is unverified.
-- Atomic singleton lease for the Toman market refresh Edge Function.
-- Additive and isolated from the order engine and existing Cron jobs.
-- The table is private; only service_role may call the narrowly-scoped RPCs.

CREATE TABLE IF NOT EXISTS public.toman_market_refresh_lease (
  singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton),
  lease_token uuid NOT NULL,
  lease_until timestamptz NOT NULL,
  acquired_at timestamptz NOT NULL DEFAULT pg_catalog.clock_timestamp()
);

ALTER TABLE public.toman_market_refresh_lease ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.toman_market_refresh_lease FROM PUBLIC, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.try_acquire_toman_market_refresh_lease(
  p_lease_token uuid,
  p_lease_seconds integer DEFAULT 120
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_acquired boolean := false;
BEGIN
  IF p_lease_token IS NULL
     OR p_lease_seconds IS NULL
     OR p_lease_seconds < 30
     OR p_lease_seconds > 300 THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'Invalid refresh lease arguments';
  END IF;

  INSERT INTO public.toman_market_refresh_lease (
    singleton, lease_token, lease_until, acquired_at
  )
  VALUES (
    true, p_lease_token,
    pg_catalog.clock_timestamp() + pg_catalog.make_interval(secs => p_lease_seconds),
    pg_catalog.clock_timestamp()
  )
  ON CONFLICT (singleton) DO UPDATE
    SET lease_token = EXCLUDED.lease_token,
        lease_until = EXCLUDED.lease_until,
        acquired_at = EXCLUDED.acquired_at
    WHERE public.toman_market_refresh_lease.lease_until <= pg_catalog.clock_timestamp()
  RETURNING true INTO v_acquired;

  RETURN COALESCE(v_acquired, false);
END;
$function$;

CREATE OR REPLACE FUNCTION public.release_toman_market_refresh_lease(
  p_lease_token uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_released boolean := false;
BEGIN
  IF p_lease_token IS NULL THEN
    RETURN false;
  END IF;

  DELETE FROM public.toman_market_refresh_lease
  WHERE singleton = true
    AND lease_token = p_lease_token
  RETURNING true INTO v_released;

  RETURN COALESCE(v_released, false);
END;
$function$;

ALTER FUNCTION public.try_acquire_toman_market_refresh_lease(uuid, integer) OWNER TO postgres;
ALTER FUNCTION public.release_toman_market_refresh_lease(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.try_acquire_toman_market_refresh_lease(uuid, integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.release_toman_market_refresh_lease(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.try_acquire_toman_market_refresh_lease(uuid, integer) TO service_role;
GRANT EXECUTE ON FUNCTION public.release_toman_market_refresh_lease(uuid) TO service_role;

COMMENT ON TABLE public.toman_market_refresh_lease IS
  'Private operational lease row; only service_role may claim or release through RPCs.';
COMMENT ON FUNCTION public.try_acquire_toman_market_refresh_lease(uuid, integer) IS
  'Atomically claims the singleton Toman refresh lease if no unexpired lease exists.';
COMMENT ON FUNCTION public.release_toman_market_refresh_lease(uuid) IS
  'Releases only the lease owned by the supplied token; stale workers cannot release a newer lease.';
