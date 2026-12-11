-- TEST ONLY: isolated venue-evidence ledger fixture. Never apply to Supabase/Production.
CREATE SCHEMA venue_fixture;

CREATE TABLE venue_fixture.wallets (
  owner_id text NOT NULL,
  asset_id text NOT NULL,
  available numeric(38,18) NOT NULL CHECK (available >= 0),
  PRIMARY KEY (owner_id, asset_id)
);

CREATE TABLE venue_fixture.intents (
  order_id text PRIMARY KEY,
  idempotency_key text NOT NULL UNIQUE,
  canonical_pair_id text NOT NULL,
  base_asset_id text NOT NULL,
  quote_asset_id text NOT NULL,
  side text NOT NULL CHECK (side IN ('buy','sell')),
  requested_base numeric(38,18) NOT NULL CHECK (requested_base > 0),
  filled_base numeric(38,18) NOT NULL DEFAULT 0 CHECK (filled_base >= 0),
  remaining_base numeric(38,18) NOT NULL CHECK (remaining_base >= 0),
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','partial','filled','cancelled')),
  CHECK (base_asset_id <> quote_asset_id),
  CHECK (filled_base + remaining_base = requested_base)
);

CREATE TABLE venue_fixture.evidence (
  order_id text PRIMARY KEY REFERENCES venue_fixture.intents(order_id),
  provider text NOT NULL,
  venue_symbol text NOT NULL,
  provider_event_at timestamptz NOT NULL,
  observed_at timestamptz NOT NULL,
  snapshot_sha256 text NOT NULL CHECK (snapshot_sha256 ~ '^[0-9a-f]{64}$'),
  policy_id text NOT NULL,
  quantity_step numeric(38,18) NOT NULL CHECK (quantity_step > 0),
  price_step numeric(38,18) NOT NULL CHECK (price_step > 0),
  CHECK (provider_event_at <= observed_at)
);

CREATE TABLE venue_fixture.reservations (
  order_id text PRIMARY KEY REFERENCES venue_fixture.intents(order_id),
  asset_id text NOT NULL,
  reserved numeric(38,18) NOT NULL CHECK (reserved > 0),
  consumed numeric(38,18) NOT NULL DEFAULT 0 CHECK (consumed >= 0),
  released numeric(38,18) NOT NULL DEFAULT 0 CHECK (released >= 0),
  remaining numeric(38,18) NOT NULL CHECK (remaining >= 0),
  CHECK (consumed + released + remaining = reserved)
);

CREATE TABLE venue_fixture.fills (
  order_id text NOT NULL REFERENCES venue_fixture.intents(order_id),
  fill_index integer NOT NULL CHECK (fill_index > 0),
  provider_fill_id text NOT NULL UNIQUE,
  base_quantity numeric(38,18) NOT NULL CHECK (base_quantity > 0),
  quote_quantity numeric(38,18) NOT NULL CHECK (quote_quantity > 0),
  exact_price numeric(38,18) NOT NULL CHECK (exact_price > 0),
  quote_fee numeric(38,18) NOT NULL CHECK (quote_fee >= 0),
  snapshot_sha256 text NOT NULL CHECK (snapshot_sha256 ~ '^[0-9a-f]{64}$'),
  PRIMARY KEY (order_id, fill_index)
);

-- Test-only immutability guards: lifecycle counters may change, but bound
-- intent identity, evidence, and accepted fill records cannot be rewritten.
CREATE FUNCTION venue_fixture.reject_immutable_mutation() RETURNS trigger
LANGUAGE plpgsql AS $immutable$ BEGIN RAISE EXCEPTION 'immutable_venue_evidence_record'; END $immutable$;
CREATE FUNCTION venue_fixture.protect_intent_identity() RETURNS trigger
LANGUAGE plpgsql AS $identity$ BEGIN
 IF ROW(NEW.order_id,NEW.idempotency_key,NEW.canonical_pair_id,NEW.base_asset_id,NEW.quote_asset_id,NEW.side,NEW.requested_base)
 IS DISTINCT FROM ROW(OLD.order_id,OLD.idempotency_key,OLD.canonical_pair_id,OLD.base_asset_id,OLD.quote_asset_id,OLD.side,OLD.requested_base)
 THEN RAISE EXCEPTION 'immutable_venue_intent_identity'; END IF; RETURN NEW; END $identity$;
CREATE TRIGGER immutable_intent_identity BEFORE UPDATE ON venue_fixture.intents FOR EACH ROW EXECUTE FUNCTION venue_fixture.protect_intent_identity();
CREATE TRIGGER immutable_intent_delete BEFORE DELETE ON venue_fixture.intents FOR EACH ROW EXECUTE FUNCTION venue_fixture.reject_immutable_mutation();
CREATE TRIGGER immutable_evidence_update BEFORE UPDATE OR DELETE ON venue_fixture.evidence FOR EACH ROW EXECUTE FUNCTION venue_fixture.reject_immutable_mutation();
CREATE TRIGGER immutable_fill_update BEFORE UPDATE OR DELETE ON venue_fixture.fills FOR EACH ROW EXECUTE FUNCTION venue_fixture.reject_immutable_mutation();

CREATE FUNCTION venue_fixture.bind_intent(
  p_order_id text, p_idempotency_key text, p_pair text, p_base text, p_quote text,
  p_side text, p_quantity numeric, p_provider text, p_symbol text,
  p_event_at timestamptz, p_observed_at timestamptz, p_max_age interval,
  p_hash text, p_policy text, p_qty_step numeric, p_price_step numeric,
  p_reserve_asset text, p_reserve_amount numeric
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_available numeric;
BEGIN
  IF p_order_id IS NULL OR p_idempotency_key IS NULL OR p_pair IS NULL OR
     p_base IS NULL OR p_quote IS NULL OR p_base = p_quote OR
     p_side NOT IN ('buy','sell') OR p_quantity <= 0 THEN
    RAISE EXCEPTION 'invalid_intent_identity_or_quantity';
  END IF;
  IF p_provider IS NULL OR p_symbol IS NULL OR p_event_at IS NULL OR p_observed_at IS NULL OR
     p_event_at > p_observed_at OR p_observed_at > clock_timestamp() OR
     clock_timestamp() - p_event_at > p_max_age THEN
    RAISE EXCEPTION 'stale_future_or_missing_snapshot';
  END IF;
  IF p_hash !~ '^[0-9a-f]{64}$' OR p_policy IS NULL OR
     p_qty_step IS NULL OR p_qty_step <= 0 OR p_price_step IS NULL OR p_price_step <= 0 THEN
    RAISE EXCEPTION 'invalid_snapshot_hash_policy_or_rules';
  END IF;
  INSERT INTO venue_fixture.intents(order_id,idempotency_key,canonical_pair_id,base_asset_id,quote_asset_id,side,requested_base,remaining_base)
  VALUES(p_order_id,p_idempotency_key,p_pair,p_base,p_quote,p_side,p_quantity,p_quantity);
  INSERT INTO venue_fixture.evidence(order_id,provider,venue_symbol,provider_event_at,observed_at,snapshot_sha256,policy_id,quantity_step,price_step)
  VALUES(p_order_id,p_provider,p_symbol,p_event_at,p_observed_at,p_hash,p_policy,p_qty_step,p_price_step);
  SELECT available INTO v_available FROM venue_fixture.wallets
    WHERE owner_id = split_part(p_order_id, ':', 1) AND asset_id = p_reserve_asset FOR UPDATE;
  IF NOT FOUND OR v_available < p_reserve_amount OR p_reserve_amount <= 0 THEN
    RAISE EXCEPTION 'insufficient_or_missing_fixture_balance';
  END IF;
  UPDATE venue_fixture.wallets SET available = available - p_reserve_amount
    WHERE owner_id = split_part(p_order_id, ':', 1) AND asset_id = p_reserve_asset;
  INSERT INTO venue_fixture.reservations(order_id,asset_id,reserved,remaining)
  VALUES(p_order_id,p_reserve_asset,p_reserve_amount,p_reserve_amount);
END $$;

CREATE FUNCTION venue_fixture.apply_fill(
  p_order_id text, p_fill_index integer, p_provider_fill_id text,
  p_base numeric, p_quote numeric, p_price numeric, p_fee numeric, p_hash text
) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_intent venue_fixture.intents%ROWTYPE;
DECLARE v_res venue_fixture.reservations%ROWTYPE;
DECLARE v_consume numeric;
BEGIN
  SELECT * INTO v_intent FROM venue_fixture.intents WHERE order_id=p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'unknown_intent'; END IF;
  SELECT * INTO v_res FROM venue_fixture.reservations WHERE order_id=p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'missing_reservation'; END IF;
  IF EXISTS (SELECT 1 FROM venue_fixture.fills WHERE provider_fill_id=p_provider_fill_id) THEN
    RETURN 'duplicate';
  END IF;
  IF p_base <= 0 OR p_base > v_intent.remaining_base OR p_quote <= 0 OR p_price <= 0 OR p_fee < 0 OR p_fee > p_quote THEN
    RAISE EXCEPTION 'invalid_fill_amount_or_price';
  END IF;
  IF p_hash IS DISTINCT FROM (SELECT snapshot_sha256 FROM venue_fixture.evidence WHERE order_id=p_order_id) THEN
    RAISE EXCEPTION 'fill_snapshot_hash_mismatch';
  END IF;
  v_consume := CASE WHEN v_intent.side='buy' THEN p_quote + p_fee ELSE p_base END;
  IF v_consume > v_res.remaining THEN RAISE EXCEPTION 'fill_exceeds_reserved_amount'; END IF;
  INSERT INTO venue_fixture.fills(order_id,fill_index,provider_fill_id,base_quantity,quote_quantity,exact_price,quote_fee,snapshot_sha256)
  VALUES(p_order_id,p_fill_index,p_provider_fill_id,p_base,p_quote,p_price,p_fee,p_hash);
  UPDATE venue_fixture.intents SET filled_base=filled_base+p_base, remaining_base=remaining_base-p_base,
    status=CASE WHEN remaining_base-p_base=0 THEN 'filled' ELSE 'partial' END
    WHERE order_id=p_order_id;
  UPDATE venue_fixture.reservations SET consumed=consumed+v_consume, remaining=remaining-v_consume
    WHERE order_id=p_order_id;
  IF v_intent.side='sell' THEN
    UPDATE venue_fixture.wallets SET available=available+(p_quote-p_fee)
      WHERE owner_id=split_part(p_order_id,':',1) AND asset_id=v_intent.quote_asset_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'missing_quote_proceeds_wallet'; END IF;
  END IF;
  RETURN 'applied';
END $$;

CREATE FUNCTION venue_fixture.close_intent(p_order_id text) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_res venue_fixture.reservations%ROWTYPE;
BEGIN
  SELECT * INTO v_res FROM venue_fixture.reservations WHERE order_id=p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'missing_reservation'; END IF;
  UPDATE venue_fixture.wallets w SET available=w.available+v_res.remaining
   FROM venue_fixture.intents i
   WHERE i.order_id=p_order_id AND w.owner_id=split_part(p_order_id,':',1) AND w.asset_id=v_res.asset_id;
  UPDATE venue_fixture.reservations SET released=released+remaining, remaining=0 WHERE order_id=p_order_id;
  UPDATE venue_fixture.intents SET status='cancelled' WHERE order_id=p_order_id AND status<>'filled';
END $$;
