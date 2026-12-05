-- Draft-only canonical wallet summary RPC prototype.
-- Apply ONLY in disposable PostgreSQL 17 tests. Never run on Production.
-- Read-only RPC: derives the owner from auth.uid(); accepts no caller-supplied user ID.
CREATE OR REPLACE FUNCTION public.get_my_demo_wallet_summary()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $wallet_summary$
DECLARE
  v_user_id uuid;
  v_balance numeric(50,24) := 0;
  v_reserved numeric(50,24) := 0;
  v_available numeric(50,24) := 0;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT w.balance
    INTO v_balance
    FROM public.canonical_demo_wallets AS w
   WHERE w.user_id = v_user_id;

  v_balance := COALESCE(v_balance, 0);

  SELECT COALESCE(SUM(r.reserved_amount - r.consumed_amount - r.released_amount), 0)
    INTO v_reserved
    FROM public.canonical_order_reservations AS r
   WHERE r.user_id = v_user_id
     AND r.reserved_asset = 'USDT'
     AND r.status IN ('reserved', 'partially_consumed');

  v_available := GREATEST(v_balance - v_reserved, 0);

  RETURN jsonb_build_object(
    'balance_usdt', v_balance::text,
    'reserved_usdt', v_reserved::text,
    'available_usdt', v_available::text,
    'over_reserved', v_reserved > v_balance
  );
END;
$wallet_summary$;

REVOKE ALL ON FUNCTION public.get_my_demo_wallet_summary() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_demo_wallet_summary() TO authenticated;


-- Draft-only Market intake RPC. This accepts and reserves a demo order; it does
-- NOT execute a fill. Apply only in disposable PostgreSQL 17 rehearsals.
-- The independent worker remains unimplemented and undeployed.
CREATE OR REPLACE FUNCTION public.place_canonical_market_order(
  p_pair_id uuid,
  p_side text,
  p_amount text,
  p_idempotency_key uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $market_intake$
DECLARE
  v_owner uuid := auth.uid();
  v_amount numeric(50,24);
  v_payload jsonb;
  v_existing_payload jsonb;
  v_order_id uuid;
  v_base_id text;
  v_symbol text;
  v_pair_enabled boolean;
  v_quote_price numeric(50,24);
  v_quote_observed_at timestamptz;
  v_reserved numeric(50,24);
  v_available numeric(50,24);
  v_wallet_balance numeric(50,24);
  v_asset_balance numeric(50,24);
  v_reserve_amount numeric(50,24);
  v_reserved_asset text;
  v_event_key text;
  v_max_slippage_bps integer := 100;
BEGIN
  IF v_owner IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;
  IF p_pair_id IS NULL OR p_idempotency_key IS NULL
     OR p_side IS NULL OR p_side NOT IN ('buy','sell')
     OR p_amount IS NULL
     OR p_amount !~ '^(0|[1-9][0-9]*)(\.[0-9]{1,24})?$' THEN
    RAISE EXCEPTION 'Invalid Market order parameters' USING ERRCODE = '22023';
  END IF;
  v_amount := p_amount::numeric(50,24);
  IF v_amount <= 0 THEN
    RAISE EXCEPTION 'Market amount must be positive' USING ERRCODE = '22023';
  END IF;

  v_payload := jsonb_build_object(
    'pair_id', p_pair_id::text,
    'side', p_side,
    'order_type', 'market',
    'amount', v_amount::text
  );

  -- Fast replay path: a committed request remains replayable even if its quote
  -- later expires or the pair is subsequently disabled.
  SELECT o.id, o.request_payload
    INTO v_order_id, v_existing_payload
    FROM public.canonical_demo_orders AS o
   WHERE o.user_id = v_owner
     AND o.idempotency_key = p_idempotency_key::text
   FOR UPDATE;
  IF FOUND THEN
    IF v_existing_payload IS DISTINCT FROM v_payload THEN
      RAISE EXCEPTION 'Idempotency key reused with a different Market payload'
        USING ERRCODE = '23505';
    END IF;
    RETURN jsonb_build_object(
      'success', true, 'order_id', v_order_id,
      'status', (SELECT status FROM public.canonical_demo_orders WHERE id = v_order_id AND user_id = v_owner),
      'replayed', true
    );
  END IF;

  SELECT p.base_coingecko_id, p.display_symbol, p.is_enabled
    INTO v_base_id, v_symbol, v_pair_enabled
    FROM public.canonical_demo_pairs AS p
   WHERE p.pair_id = p_pair_id
   FOR SHARE;
  IF NOT FOUND OR NOT v_pair_enabled THEN
    RAISE EXCEPTION 'Market pair is missing or disabled' USING ERRCODE = '22023';
  END IF;

  -- Serialize on the funds row BEFORE selecting the quote. Otherwise a
  -- transaction waiting behind another reservation can proceed with a quote
  -- that was fresh at selection time but stale by the time funds are locked.
  IF p_side = 'buy' THEN
    PERFORM 1 FROM public.canonical_demo_wallets AS w
     WHERE w.user_id = v_owner
     FOR UPDATE;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Demo USDT wallet not found' USING ERRCODE = 'P0001';
    END IF;
  ELSE
    PERFORM 1 FROM public.canonical_asset_balances AS b
     WHERE b.user_id = v_owner AND b.coingecko_id = v_base_id
     FOR UPDATE;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Demo base-asset balance not found' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  -- Hold the verified mapping row stable through order reservation/commit.
  -- A concurrent disable/re-pair update must wait, rather than invalidating
  -- the authorization decision between quote selection and order intake.
  SELECT q.price, q.observed_at
    INTO v_quote_price, v_quote_observed_at
    FROM public.canonical_market_quotes AS q
    JOIN public.canonical_provider_asset_mappings AS m
      ON m.mapping_id = q.mapping_id
     AND m.pair_id = q.pair_id
     AND m.provider_key = q.provider
     AND m.provider_asset_id = q.provider_asset_id
     AND m.status = 'verified'
     AND m.reviewed_at IS NOT NULL
   WHERE q.pair_id = p_pair_id
   ORDER BY q.observed_at DESC, q.id DESC
   LIMIT 1
   FOR SHARE OF m;
  IF NOT FOUND OR v_quote_price <= 0
     OR v_quote_observed_at < clock_timestamp() - interval '60 seconds'
     OR v_quote_observed_at > clock_timestamp() + interval '5 seconds' THEN
    RAISE EXCEPTION 'Market quote missing, stale, future-dated, or invalid'
      USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.canonical_demo_orders(
    user_id, pair_id, base_coingecko_id, display_symbol, side, order_type,
    amount, price, remaining_amount, status, idempotency_key, request_payload
  )
  VALUES (
    v_owner, p_pair_id, v_base_id, v_symbol, p_side, 'market',
    v_amount, v_quote_price, v_amount, 'pending', p_idempotency_key::text, v_payload
  )
  ON CONFLICT (user_id, idempotency_key) DO NOTHING
  RETURNING id INTO v_order_id;

  -- A concurrent request may have won the owner/key unique constraint.
  IF v_order_id IS NULL THEN
    SELECT o.id, o.request_payload
      INTO v_order_id, v_existing_payload
      FROM public.canonical_demo_orders AS o
     WHERE o.user_id = v_owner
       AND o.idempotency_key = p_idempotency_key::text
     FOR UPDATE;
    IF v_existing_payload IS DISTINCT FROM v_payload THEN
      RAISE EXCEPTION 'Idempotency key reused with a different Market payload'
        USING ERRCODE = '23505';
    END IF;
    RETURN jsonb_build_object(
      'success', true, 'order_id', v_order_id,
      'status', (SELECT status FROM public.canonical_demo_orders WHERE id = v_order_id AND user_id = v_owner),
      'replayed', true
    );
  END IF;

  IF p_side = 'buy' THEN
    -- Reserve the quote notional plus a fixed 100 bps safety buffer. The worker
    -- must independently enforce the same-or-tighter slippage ceiling.
    v_reserved_asset := 'USDT';
    -- The schema's supported quote quantum is 1e-24 USDT. Round UP
    -- explicitly so scale conversion can never under-reserve the buffered
    -- notional. Keep the intermediate as unconstrained numeric until ceil.
    v_reserve_amount := ceil(
      v_amount * v_quote_price
      * (1 + v_max_slippage_bps::numeric / 10000)
      * 1000000000000000000000000
    ) / 1000000000000000000000000;
    SELECT w.balance INTO v_wallet_balance
      FROM public.canonical_demo_wallets AS w
     WHERE w.user_id = v_owner
     FOR UPDATE;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Demo USDT wallet not found' USING ERRCODE = 'P0001';
    END IF;
    SELECT COALESCE(SUM(r.reserved_amount - r.consumed_amount - r.released_amount),0)
      INTO v_reserved
      FROM public.canonical_order_reservations AS r
     WHERE r.user_id = v_owner AND r.reserved_asset = 'USDT'
       AND r.status IN ('reserved','partially_consumed');
    v_available := v_wallet_balance - v_reserved;
    IF v_available < v_reserve_amount THEN
      RAISE EXCEPTION 'Insufficient available USDT for Market order' USING ERRCODE = 'P0001';
    END IF;
  ELSE
    v_reserved_asset := 'BASE';
    v_reserve_amount := v_amount;
    SELECT b.balance INTO v_asset_balance
      FROM public.canonical_asset_balances AS b
     WHERE b.user_id = v_owner AND b.coingecko_id = v_base_id
     FOR UPDATE;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Demo base-asset balance not found' USING ERRCODE = 'P0001';
    END IF;
    SELECT COALESCE(SUM(r.reserved_amount - r.consumed_amount - r.released_amount),0)
      INTO v_reserved
      FROM public.canonical_order_reservations AS r
     WHERE r.user_id = v_owner AND r.reserved_asset = 'BASE'
       AND r.reserved_coingecko_id = v_base_id
       AND r.status IN ('reserved','partially_consumed');
    v_available := v_asset_balance - v_reserved;
    IF v_available < v_reserve_amount THEN
      RAISE EXCEPTION 'Insufficient available base asset for Market order' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  INSERT INTO public.canonical_order_reservations(
    order_id,user_id,pair_id,purpose,reserved_asset,reserved_coingecko_id,
    reserved_amount,status
  )
  VALUES (
    v_order_id,v_owner,p_pair_id,'order_funds',v_reserved_asset,
    CASE WHEN v_reserved_asset = 'BASE' THEN v_base_id ELSE NULL END,
    v_reserve_amount,'reserved'
  );

  INSERT INTO public.canonical_demo_ledger_entries(
    user_id,order_id,asset_key,entry_type,amount,idempotency_key
  )
  VALUES (
    v_owner,v_order_id,
    CASE WHEN v_reserved_asset = 'USDT' THEN 'USDT' ELSE v_base_id END,
    'reserve',-v_reserve_amount,
    'market-reserve:' || v_order_id::text
  );

  v_event_key := 'market-order:' || v_order_id::text;
  INSERT INTO public.canonical_order_outbox(order_id,user_id,event_key)
  VALUES (v_order_id,v_owner,v_event_key);

  RETURN jsonb_build_object(
    'success', true,
    'order_id', v_order_id,
    'status', 'pending',
    'replayed', false,
    'reference_price', v_quote_price::text,
    'reserved_asset', v_reserved_asset,
    'reserved_amount', v_reserve_amount::text,
    'max_slippage_bps', v_max_slippage_bps
  );
END;
$market_intake$;

REVOKE ALL ON FUNCTION public.place_canonical_market_order(uuid,text,text,uuid)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.place_canonical_market_order(uuid,text,text,uuid)
  TO authenticated;
