\set ON_ERROR_STOP on
CREATE SCHEMA day13_idempotency_race;
CREATE TABLE day13_idempotency_race.requests (
  user_id uuid NOT NULL,
  idempotency_key uuid NOT NULL,
  canonical_request jsonb NOT NULL,
  order_id uuid NOT NULL DEFAULT gen_random_uuid(),
  PRIMARY KEY (user_id,idempotency_key),
  UNIQUE(order_id)
);
CREATE FUNCTION day13_idempotency_race.delay_insert()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_sleep(1);
  RETURN NEW;
END $$;
CREATE TRIGGER delay_competing_claims
BEFORE INSERT ON day13_idempotency_race.requests
FOR EACH ROW EXECUTE FUNCTION day13_idempotency_race.delay_insert();
