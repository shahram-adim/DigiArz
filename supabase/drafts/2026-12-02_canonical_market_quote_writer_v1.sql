-- DRAFT ONLY — NOT A MIGRATION — DO NOT APPLY TO PRODUCTION.
-- Canonical CoinGecko response writer. It accepts CoinGecko asset IDs and
-- writes prices by pair_id; it never maps a ticker to an asset.
--
-- Call from the existing refresh_market_prices() response loop for
-- provider='CoinGecko'. The existing Cron cadence is unchanged.

BEGIN;

CREATE OR REPLACE FUNCTION private.upsert_canonical_quotes_from_coingecko_response(
  p_response jsonb,
  p_observed_at timestamptz DEFAULT now()
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_row record;
  v_price numeric;
  v_rows integer := 0;
  v_observed_at timestamptz := COALESCE(p_observed_at, now());
BEGIN
  IF p_response IS NULL OR jsonb_typeof(p_response) <> 'object' THEN
    RETURN 0;
  END IF;

  FOR v_row IN
    SELECT p.pair_id, p.base_coingecko_id,
           p_response -> p.base_coingecko_id ->> 'usd' AS price_text
    FROM public.canonical_demo_pairs p
    JOIN public.crypto_assets ca
      ON ca.coingecko_id = p.base_coingecko_id
    WHERE ca.is_active IS TRUE
      AND p_response ? p.base_coingecko_id
      AND jsonb_typeof(p_response -> p.base_coingecko_id) = 'object'
  LOOP
    BEGIN
      v_price := NULLIF(v_row.price_text, '')::numeric;
    EXCEPTION
      WHEN invalid_text_representation OR numeric_value_out_of_range THEN
        CONTINUE;
    END;

    IF v_price IS NULL OR v_price <= 0 THEN
      CONTINUE;
    END IF;

    INSERT INTO public.canonical_market_quotes (
      pair_id, provider, price, observed_at, received_at, provider_asset_id
    )
    VALUES (
      v_row.pair_id, 'CoinGecko', v_price, v_observed_at, now(),
      v_row.base_coingecko_id
    )
    ON CONFLICT (pair_id, provider)
    DO UPDATE SET
      price = EXCLUDED.price,
      observed_at = EXCLUDED.observed_at,
      received_at = EXCLUDED.received_at,
      provider_asset_id = EXCLUDED.provider_asset_id
    WHERE EXCLUDED.observed_at >= public.canonical_market_quotes.observed_at;

    GET DIAGNOSTICS v_rows = ROW_COUNT;
    -- Count only an inserted or newer quote. Stale responses are ignored.
    v_rows := v_rows;
  END LOOP;

  RETURN (
    SELECT count(*)::integer
    FROM public.canonical_market_quotes q
    WHERE q.provider = 'CoinGecko'
      AND q.observed_at = v_observed_at
      AND q.received_at >= v_observed_at - interval '1 minute'
  );
END;
$function$;

REVOKE ALL ON FUNCTION private.upsert_canonical_quotes_from_coingecko_response(jsonb,timestamptz)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.upsert_canonical_quotes_from_coingecko_response(jsonb,timestamptz)
  TO service_role;

COMMIT;
