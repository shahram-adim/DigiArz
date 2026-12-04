\set ON_ERROR_STOP on
-- Protocol-only fixture. This is deliberately not the canonical order schema/RPC.
-- It tests owner-scoped key arbitration without choosing financial execution semantics.
CREATE SCHEMA IF NOT EXISTS day13_idempotency_rehearsal;
CREATE TABLE day13_idempotency_rehearsal.requests (
  user_id uuid NOT NULL,
  idempotency_key uuid NOT NULL,
  canonical_request jsonb NOT NULL,
  order_id uuid NOT NULL DEFAULT gen_random_uuid(),
  PRIMARY KEY (user_id, idempotency_key),
  UNIQUE (order_id)
);
CREATE OR REPLACE FUNCTION day13_idempotency_rehearsal.submit(
  p_idempotency_key uuid,
  p_canonical_request jsonb
) RETURNS TABLE(outcome text, out_order_id uuid)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, day13_idempotency_rehearsal
AS $$
DECLARE
  v_owner uuid := auth.uid();
  v_order uuid;
  v_request jsonb;
BEGIN
  IF v_owner IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE='28000'; END IF;
  INSERT INTO day13_idempotency_rehearsal.requests(user_id,idempotency_key,canonical_request)
  VALUES (v_owner,p_idempotency_key,p_canonical_request)
  ON CONFLICT (user_id,idempotency_key) DO NOTHING
  RETURNING order_id INTO v_order;
  IF v_order IS NOT NULL THEN
    RETURN QUERY SELECT 'created'::text,v_order;
    RETURN;
  END IF;
  SELECT r.canonical_request,r.order_id INTO v_request,v_order
  FROM day13_idempotency_rehearsal.requests r
  WHERE r.user_id=v_owner AND r.idempotency_key=p_idempotency_key
  FOR UPDATE;
  IF v_request IS DISTINCT FROM p_canonical_request THEN
    RETURN QUERY SELECT 'conflict'::text,NULL::uuid;
  ELSE
    RETURN QUERY SELECT 'replay'::text,v_order;
  END IF;
END $$;

DO $$
DECLARE
  k uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  owner_a uuid := '11111111-1111-4111-8111-111111111111';
  owner_b uuid := '22222222-2222-4222-8222-222222222222';
  first_id uuid;
  replay_id uuid;
  other_owner_id uuid;
  result text;
  changed_payload jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',owner_a::text,true);
  SELECT outcome,out_order_id INTO result,first_id
  FROM day13_idempotency_rehearsal.submit(k,'{"pair":"BTC-USDT","qty":"0.0100","side":"buy"}');
  IF result <> 'created' OR first_id IS NULL THEN RAISE EXCEPTION 'first request was not created'; END IF;
  SELECT outcome,out_order_id INTO result,replay_id
  FROM day13_idempotency_rehearsal.submit(k,'{"pair":"BTC-USDT","qty":"0.0100","side":"buy"}');
  IF result <> 'replay' OR replay_id IS DISTINCT FROM first_id THEN RAISE EXCEPTION 'same-payload replay did not return stable order id'; END IF;
  SELECT outcome INTO result
  FROM day13_idempotency_rehearsal.submit(k,'{"pair":"BTC-USDT","qty":"0.0101","side":"buy"}');
  IF result <> 'conflict' THEN RAISE EXCEPTION 'changed payload did not conflict'; END IF;
  -- Every execution-affecting field must participate in conflict detection.
  FOR changed_payload IN
    SELECT payload FROM (VALUES
      ('{"pair":"ETH-USDT","qty":"0.0100","side":"buy"}'::jsonb),
      ('{"pair":"BTC-USDT","qty":"0.0100","side":"sell"}'::jsonb),
      ('{"pair":"BTC-USDT","qty":"0.0100","side":"buy","type":"limit"}'::jsonb),
      ('{"pair":"BTC-USDT","qty":"0.0100","side":"buy","price":"65000"}'::jsonb),
      ('{"pair":"BTC-USDT","qty":"0.0100","side":"buy","trigger":"64000"}'::jsonb)
    ) AS changed(payload)
  LOOP
    SELECT outcome INTO result
    FROM day13_idempotency_rehearsal.submit(k,changed_payload);
    IF result <> 'conflict' THEN
      RAISE EXCEPTION 'changed pair/side/type/price/trigger did not conflict';
    END IF;
  END LOOP;
  IF (SELECT canonical_request FROM day13_idempotency_rehearsal.requests
      WHERE user_id=owner_a AND idempotency_key=k)
      IS DISTINCT FROM '{"pair":"BTC-USDT","qty":"0.0100","side":"buy"}'::jsonb THEN
    RAISE EXCEPTION 'conflicting replay mutated the original canonical request';
  END IF;
  IF (SELECT count(*) FROM day13_idempotency_rehearsal.requests WHERE user_id=owner_a AND idempotency_key=k) <> 1 THEN
    RAISE EXCEPTION 'same-owner key created duplicate request';
  END IF;
  PERFORM set_config('request.jwt.claim.sub',owner_b::text,true);
  SELECT outcome,out_order_id INTO result,other_owner_id
  FROM day13_idempotency_rehearsal.submit(k,'{"pair":"BTC-USDT","qty":"0.0100","side":"buy"}');
  IF result <> 'created' OR other_owner_id IS NULL OR other_owner_id=first_id THEN
    RAISE EXCEPTION 'same key was not isolated across owners';
  END IF;
END $$;

-- A rolled-back transaction must not retain its key claim.
BEGIN;
SELECT set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',false);
SELECT * FROM day13_idempotency_rehearsal.submit(
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
  '{"pair":"ETH-USDT","qty":"1.00","side":"sell"}'
);
ROLLBACK;
BEGIN;
SELECT set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',false);
DO $$
DECLARE outcome text; order_id uuid;
BEGIN
  SELECT s.outcome,s.out_order_id INTO outcome,order_id
  FROM day13_idempotency_rehearsal.submit(
    'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    '{"pair":"ETH-USDT","qty":"1.00","side":"sell"}'
  ) s;
  IF outcome <> 'created' OR order_id IS NULL THEN RAISE EXCEPTION 'retry after rollback did not create cleanly'; END IF;
END $$;
COMMIT;

DO $$
BEGIN
  IF (SELECT count(*) FROM day13_idempotency_rehearsal.requests) <> 3 THEN
    RAISE EXCEPTION 'unexpected durable request count';
  END IF;
END $$;
DROP SCHEMA day13_idempotency_rehearsal CASCADE;
