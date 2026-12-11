#!/usr/bin/env bash
set -euo pipefail
export PGPASSWORD="${PGPASSWORD:-postgres}"
DB_NAME="${DB_NAME:-venue_stage_d_test}"
PSQL=(psql -X -h "${DB_HOST:-localhost}" -p "${DB_PORT:-5432}" -U "${DB_USER:-postgres}" -d "$DB_NAME" -v ON_ERROR_STOP=1)
"${PSQL[@]}" -f supabase/tests/venue_review_plan_binding_stage_d_fixture.sql
"${PSQL[@]}" <<'SQL'
DO $$
DECLARE
  p jsonb;
  bad jsonb;
  k text;
  message text;
  keys text[] := ARRAY[
    'pair_id','base_identity','quote_identity','side','quantity','provider',
    'venue_symbol','venue_instrument_id','policy_id','event_at','observed_at',
    'snapshot_sha256','quantity_step','price_step'
  ];
BEGIN
  p := jsonb_build_object(
    'pair_id','sol-usdt','base_identity','solana:native:SOL',
    'quote_identity','ethereum:contract:0x1111111111111111111111111111111111111111',
    'side','buy','quantity','1.25','provider','Gate.io','venue_symbol','SOL_USDT',
    'venue_instrument_id','gateio:spot:SOL_USDT','policy_id','review-policy-v1',
    'event_at',(clock_timestamp()-interval '2 seconds')::text,
    'observed_at',clock_timestamp()::text,
    'snapshot_sha256',repeat('a',64),'quantity_step','0.01','price_step','0.001'
  );
  INSERT INTO review_plan_fixture.plans(plan_id,payload,payload_sha256)
  VALUES ('plan-valid',p,encode(digest(convert_to(p::text,'UTF8'),'sha256'),'hex'));
  PERFORM review_plan_fixture.bind_reviewed_intent('plan-valid','order-valid','idem-valid',p);
  IF (SELECT count(*) FROM review_plan_fixture.intents WHERE order_id='order-valid') <> 1 THEN
    RAISE EXCEPTION 'valid_review_plan_not_bound';
  END IF;
  IF (SELECT payload_sha256 FROM review_plan_fixture.intents WHERE order_id='order-valid')
     <> (SELECT payload_sha256 FROM review_plan_fixture.plans WHERE plan_id='plan-valid') THEN
    RAISE EXCEPTION 'bound_payload_hash_mismatch';
  END IF;

  FOREACH k IN ARRAY keys LOOP
    bad := jsonb_set(p,ARRAY[k],to_jsonb('tampered-value'::text));
    BEGIN
      PERFORM review_plan_fixture.bind_reviewed_intent('plan-valid','order-'||k,'idem-'||k,bad);
      RAISE EXCEPTION 'mismatch_accepted:%',k;
    EXCEPTION WHEN OTHERS THEN
      GET STACKED DIAGNOSTICS message = MESSAGE_TEXT;
      IF message <> 'review_plan_payload_mismatch' THEN RAISE; END IF;
    END;
  END LOOP;

  BEGIN
    UPDATE review_plan_fixture.plans SET payload = '{}'::jsonb WHERE plan_id='plan-valid';
    RAISE EXCEPTION 'plan_mutation_accepted';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS message = MESSAGE_TEXT;
    IF message <> 'immutable_review_plan_binding' THEN RAISE; END IF;
  END;
  BEGIN
    DELETE FROM review_plan_fixture.intents WHERE order_id='order-valid';
    RAISE EXCEPTION 'intent_delete_accepted';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS message = MESSAGE_TEXT;
    IF message <> 'immutable_review_plan_binding' THEN RAISE; END IF;
  END;
END $$;
SQL
echo "Stage D immutable review-plan binding assertions passed."
