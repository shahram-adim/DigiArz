-- TEST ONLY: disposable PostgreSQL venue-evidence fixture. Never apply to Supabase/Production.
DROP SCHEMA IF EXISTS venue_fixture CASCADE;
CREATE SCHEMA venue_fixture;
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE TABLE venue_fixture.intents(
 order_id text PRIMARY KEY,
 idempotency_key text NOT NULL UNIQUE,
 canonical_pair_id text NOT NULL,
 base_asset_id text NOT NULL,
 quote_asset_id text NOT NULL,
 side text NOT NULL CHECK(side IN ('buy','sell')),
 requested_base numeric(38,18) NOT NULL CHECK(requested_base>0),
 venue_provider text NOT NULL,
 venue_symbol text NOT NULL,
 provider_event_at timestamptz NOT NULL,
 observed_at timestamptz NOT NULL,
 snapshot_hash text NOT NULL CHECK(snapshot_hash ~ '^[0-9a-f]{64}$'),
 policy_id text NOT NULL,
 dispatchable boolean NOT NULL DEFAULT false CHECK(dispatchable=false),
 submission_enabled boolean NOT NULL DEFAULT false CHECK(submission_enabled=false),
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','filled','cancelled')),
 filled_base numeric(38,18) NOT NULL DEFAULT 0 CHECK(filled_base>=0),
 filled_quote numeric(38,18) NOT NULL DEFAULT 0 CHECK(filled_quote>=0),
 fee_paid numeric(38,18) NOT NULL DEFAULT 0 CHECK(fee_paid>=0),
 reserved_amount numeric(38,18) NOT NULL CHECK(reserved_amount>0),
 consumed_amount numeric(38,18) NOT NULL DEFAULT 0 CHECK(consumed_amount>=0),
 released_amount numeric(38,18) NOT NULL DEFAULT 0 CHECK(released_amount>=0),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 CHECK(base_asset_id<>quote_asset_id),
 CHECK(consumed_amount+released_amount<=reserved_amount)
);
CREATE TABLE venue_fixture.fills(
 order_id text NOT NULL REFERENCES venue_fixture.intents(order_id),
 fill_index integer NOT NULL CHECK(fill_index>0),
 base_quantity numeric(38,18) NOT NULL CHECK(base_quantity>0),
 quote_quantity numeric(38,18) NOT NULL CHECK(quote_quantity>0),
 exact_price numeric(38,18) NOT NULL CHECK(exact_price>0),
 quote_fee numeric(38,18) NOT NULL CHECK(quote_fee>=0),
 snapshot_hash text NOT NULL CHECK(snapshot_hash ~ '^[0-9a-f]{64}$'),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 PRIMARY KEY(order_id,fill_index)
);
CREATE OR REPLACE FUNCTION venue_fixture.bind_review_intent(
 p_order_id text,p_idempotency_key text,p_pair text,p_base text,p_quote text,p_side text,p_qty numeric,
 p_provider text,p_symbol text,p_event_at timestamptz,p_observed_at timestamptz,p_snapshot_hash text,
 p_policy text,p_now timestamptz,p_max_age interval,p_reserved numeric
) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
 IF p_order_id IS NULL OR p_order_id='' OR p_idempotency_key IS NULL OR p_idempotency_key='' THEN RAISE EXCEPTION 'invalid_identity'; END IF;
 IF p_pair IS NULL OR p_base IS NULL OR p_quote IS NULL OR p_base=p_quote OR p_side NOT IN ('buy','sell') OR p_qty<=0 THEN RAISE EXCEPTION 'invalid_canonical_intent'; END IF;
 IF p_provider IS NULL OR p_symbol IS NULL OR p_policy IS NULL OR p_snapshot_hash !~ '^[0-9a-f]{64}$' THEN RAISE EXCEPTION 'invalid_venue_evidence'; END IF;
 IF p_event_at IS NULL OR p_observed_at IS NULL OR p_max_age IS NULL OR p_max_age<interval '0' OR
    p_event_at>p_now OR p_observed_at>p_now OR p_now-p_event_at>p_max_age OR p_now-p_observed_at>p_max_age THEN
   RAISE EXCEPTION 'venue_evidence_stale_future_or_missing';
 END IF;
 IF p_reserved IS NULL OR p_reserved<=0 THEN RAISE EXCEPTION 'invalid_reservation'; END IF;
 INSERT INTO venue_fixture.intents(order_id,idempotency_key,canonical_pair_id,base_asset_id,quote_asset_id,side,requested_base,
  venue_provider,venue_symbol,provider_event_at,observed_at,snapshot_hash,policy_id,reserved_amount)
 VALUES(p_order_id,p_idempotency_key,p_pair,p_base,p_quote,p_side,p_qty,p_provider,p_symbol,p_event_at,p_observed_at,p_snapshot_hash,p_policy,p_reserved);
 RETURN 'ready_for_review';
END $$;
CREATE OR REPLACE FUNCTION venue_fixture.apply_fill(
 p_order_id text,p_fill_index integer,p_base numeric,p_quote numeric,p_price numeric,p_fee numeric,p_snapshot_hash text
) RETURNS text LANGUAGE plpgsql AS $$
DECLARE i venue_fixture.intents%ROWTYPE;
BEGIN
 SELECT * INTO i FROM venue_fixture.intents WHERE order_id=p_order_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'unknown_review_intent'; END IF;
 IF i.status<>'open' THEN RAISE EXCEPTION 'review_intent_not_open'; END IF;
 IF p_snapshot_hash IS DISTINCT FROM i.snapshot_hash THEN RAISE EXCEPTION 'fill_snapshot_hash_mismatch'; END IF;
 IF p_base IS NULL OR p_quote IS NULL OR p_price IS NULL OR p_fee IS NULL OR p_base<=0 OR p_quote<=0 OR p_price<=0 OR p_fee<0 OR p_quote<>p_base*p_price THEN
  RAISE EXCEPTION 'invalid_fill_arithmetic';
 END IF;
 IF i.filled_base+p_base>i.requested_base THEN RAISE EXCEPTION 'fill_exceeds_requested_base'; END IF;
 IF i.consumed_amount+(CASE WHEN i.side='buy' THEN p_quote+p_fee ELSE p_base END)>i.reserved_amount THEN
  RAISE EXCEPTION 'fill_exceeds_reservation';
 END IF;
 INSERT INTO venue_fixture.fills(order_id,fill_index,base_quantity,quote_quantity,exact_price,quote_fee,snapshot_hash)
 VALUES(p_order_id,p_fill_index,p_base,p_quote,p_price,p_fee,p_snapshot_hash);
 UPDATE venue_fixture.intents SET filled_base=filled_base+p_base,filled_quote=filled_quote+p_quote,
  fee_paid=fee_paid+p_fee,
  consumed_amount=consumed_amount+(CASE WHEN side='buy' THEN p_quote+p_fee ELSE p_base END),
  status=CASE WHEN filled_base+p_base=requested_base THEN 'filled' ELSE 'open' END
 WHERE order_id=p_order_id;
 RETURN 'applied';
END $$;
CREATE OR REPLACE FUNCTION venue_fixture.release_remainder(p_order_id text) RETURNS numeric LANGUAGE plpgsql AS $$
DECLARE i venue_fixture.intents%ROWTYPE; v_remaining numeric(38,18);
BEGIN
 SELECT * INTO i FROM venue_fixture.intents WHERE order_id=p_order_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'unknown_review_intent'; END IF;
 v_remaining:=i.reserved_amount-i.consumed_amount-i.released_amount;
 UPDATE venue_fixture.intents SET released_amount=released_amount+v_remaining,
  status=CASE WHEN filled_base=requested_base THEN 'filled' ELSE 'cancelled' END
 WHERE order_id=p_order_id;
 RETURN v_remaining;
END $$;
