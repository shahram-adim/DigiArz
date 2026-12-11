-- TEST ONLY: immutable review-plan to disposable intent binding. Never apply to Supabase/Production.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA review_plan_fixture;

CREATE TABLE review_plan_fixture.plans (
  plan_id text PRIMARY KEY,
  payload jsonb NOT NULL,
  payload_sha256 text NOT NULL CHECK (payload_sha256 ~ '^[0-9a-f]{64}$')
);
CREATE TABLE review_plan_fixture.intents (
  order_id text PRIMARY KEY,
  idempotency_key text NOT NULL UNIQUE,
  plan_id text NOT NULL REFERENCES review_plan_fixture.plans(plan_id),
  payload_sha256 text NOT NULL CHECK (payload_sha256 ~ '^[0-9a-f]{64}$'),
  pair_id text NOT NULL,
  base_identity text NOT NULL,
  quote_identity text NOT NULL,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  quantity numeric(38,18) NOT NULL CHECK (quantity > 0),
  provider text NOT NULL,
  venue_symbol text NOT NULL,
  venue_instrument_id text NOT NULL,
  policy_id text NOT NULL,
  event_at timestamptz NOT NULL,
  observed_at timestamptz NOT NULL,
  snapshot_sha256 text NOT NULL CHECK (snapshot_sha256 ~ '^[0-9a-f]{64}$'),
  quantity_step numeric(38,18) NOT NULL CHECK (quantity_step > 0),
  price_step numeric(38,18) NOT NULL CHECK (price_step > 0)
);

CREATE FUNCTION review_plan_fixture.reject_mutation() RETURNS trigger
LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'immutable_review_plan_binding'; END $$;
CREATE TRIGGER plans_immutable BEFORE UPDATE OR DELETE ON review_plan_fixture.plans
FOR EACH ROW EXECUTE FUNCTION review_plan_fixture.reject_mutation();
CREATE TRIGGER intents_immutable BEFORE UPDATE OR DELETE ON review_plan_fixture.intents
FOR EACH ROW EXECUTE FUNCTION review_plan_fixture.reject_mutation();

CREATE FUNCTION review_plan_fixture.bind_reviewed_intent(
  p_plan_id text, p_order_id text, p_idempotency_key text, p_payload jsonb
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_plan review_plan_fixture.plans%ROWTYPE;
BEGIN
  SELECT * INTO v_plan FROM review_plan_fixture.plans WHERE plan_id=p_plan_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'unknown_review_plan'; END IF;
  IF p_payload IS DISTINCT FROM v_plan.payload THEN
    RAISE EXCEPTION 'review_plan_payload_mismatch';
  END IF;
  IF encode(digest(convert_to(v_plan.payload::text,'UTF8'),'sha256'),'hex') <> v_plan.payload_sha256 THEN
    RAISE EXCEPTION 'review_plan_payload_hash_mismatch';
  END IF;
  IF NOT (v_plan.payload ?& ARRAY[
    'pair_id','base_identity','quote_identity','side','quantity','provider',
    'venue_symbol','venue_instrument_id','policy_id','event_at','observed_at',
    'snapshot_sha256','quantity_step','price_step'
  ]) THEN RAISE EXCEPTION 'review_plan_field_missing'; END IF;
  IF v_plan.payload->>'base_identity' = v_plan.payload->>'quote_identity'
     OR v_plan.payload->>'side' NOT IN ('buy','sell')
     OR (v_plan.payload->>'quantity')::numeric <= 0
     OR (v_plan.payload->>'quantity_step')::numeric <= 0
     OR (v_plan.payload->>'price_step')::numeric <= 0
     OR (v_plan.payload->>'event_at')::timestamptz > (v_plan.payload->>'observed_at')::timestamptz
     OR (v_plan.payload->>'observed_at')::timestamptz > clock_timestamp()
     OR clock_timestamp() - (v_plan.payload->>'event_at')::timestamptz > interval '60 seconds'
     OR v_plan.payload->>'snapshot_sha256' !~ '^[0-9a-f]{64}$'
  THEN RAISE EXCEPTION 'review_plan_payload_invalid_or_stale'; END IF;
  INSERT INTO review_plan_fixture.intents(
    order_id,idempotency_key,plan_id,payload_sha256,pair_id,base_identity,quote_identity,
    side,quantity,provider,venue_symbol,venue_instrument_id,policy_id,event_at,observed_at,
    snapshot_sha256,quantity_step,price_step
  ) VALUES (
    p_order_id,p_idempotency_key,p_plan_id,v_plan.payload_sha256,
    v_plan.payload->>'pair_id',v_plan.payload->>'base_identity',v_plan.payload->>'quote_identity',
    v_plan.payload->>'side',(v_plan.payload->>'quantity')::numeric,
    v_plan.payload->>'provider',v_plan.payload->>'venue_symbol',
    v_plan.payload->>'venue_instrument_id',v_plan.payload->>'policy_id',
    (v_plan.payload->>'event_at')::timestamptz,(v_plan.payload->>'observed_at')::timestamptz,
    v_plan.payload->>'snapshot_sha256',(v_plan.payload->>'quantity_step')::numeric,
    (v_plan.payload->>'price_step')::numeric
  );
END $$;
