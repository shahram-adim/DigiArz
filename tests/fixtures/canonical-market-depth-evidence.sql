-- Draft-only trusted market-depth evidence contract.
-- Apply ONLY in disposable PostgreSQL 17 tests. Never run on Production.
-- Private tables are not exposed to anon/authenticated. No ingestion credentials,
-- workers, RPC grants, order intake, reservations, fills or settlement are created.

CREATE SCHEMA canonical_private;
REVOKE ALL ON SCHEMA canonical_private FROM PUBLIC, anon, authenticated;

CREATE TABLE canonical_private.provider_market_crosswalk (
  market_mapping_id uuid PRIMARY KEY,
  provider_key text NOT NULL,
  provider_market_id text NOT NULL CHECK (length(trim(provider_market_id)) > 0),
  mapping_id uuid NOT NULL,
  provider_asset_id text NOT NULL,
  pair_id uuid NOT NULL,
  quote_asset text NOT NULL CHECK (quote_asset='USDT'),
  status text NOT NULL CHECK (status IN ('pending','verified','disabled')),
  source_reference text NOT NULL CHECK (length(trim(source_reference)) > 0),
  reviewed_by uuid,
  reviewed_at timestamptz,
  FOREIGN KEY (mapping_id,pair_id,provider_key,provider_asset_id)
    REFERENCES public.canonical_provider_asset_mappings(mapping_id,pair_id,provider_key,provider_asset_id)
    ON DELETE RESTRICT,
  UNIQUE (provider_key,provider_market_id,quote_asset),
  UNIQUE (market_mapping_id,pair_id,mapping_id,provider_key,provider_asset_id,provider_market_id,quote_asset),
  CHECK ((status='verified' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)
      OR (status<>'verified' AND reviewed_at IS NULL))
);

CREATE TABLE canonical_private.market_book_snapshots (
  snapshot_id uuid PRIMARY KEY,
  pair_id uuid NOT NULL REFERENCES public.canonical_demo_pairs(pair_id) ON DELETE RESTRICT,
  mapping_id uuid NOT NULL,
  market_mapping_id uuid NOT NULL,
  provider_key text NOT NULL,
  provider_asset_id text NOT NULL,
  provider_market_id text NOT NULL CHECK (length(trim(provider_market_id)) > 0),
  quote_asset text NOT NULL CHECK (quote_asset = 'USDT'),
  observed_at timestamptz NOT NULL,
  received_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  source_sequence text NOT NULL CHECK (length(trim(source_sequence)) > 0),
  source_payload_sha256 text NOT NULL
    CHECK (source_payload_sha256 ~ '^[0-9a-f]{64}$'),
  source_reference text NOT NULL CHECK (length(trim(source_reference)) > 0),
  FOREIGN KEY (mapping_id,pair_id,provider_key,provider_asset_id)
    REFERENCES public.canonical_provider_asset_mappings
      (mapping_id,pair_id,provider_key,provider_asset_id) ON DELETE RESTRICT,
  FOREIGN KEY (market_mapping_id,pair_id,mapping_id,provider_key,provider_asset_id,provider_market_id,quote_asset)
    REFERENCES canonical_private.provider_market_crosswalk
      (market_mapping_id,pair_id,mapping_id,provider_key,provider_asset_id,provider_market_id,quote_asset) ON DELETE RESTRICT,
  UNIQUE (snapshot_id,pair_id,mapping_id),
  UNIQUE (provider_market_id,source_sequence)
);

CREATE TABLE canonical_private.market_book_levels (
  snapshot_id uuid NOT NULL REFERENCES canonical_private.market_book_snapshots(snapshot_id) ON DELETE RESTRICT,
  book_side text NOT NULL CHECK (book_side IN ('bid','ask')),
  level_index integer NOT NULL CHECK (level_index > 0),
  price numeric(50,24) NOT NULL CHECK (price > 0),
  quantity numeric(50,24) NOT NULL CHECK (quantity > 0),
  PRIMARY KEY (snapshot_id,book_side,level_index)
);

-- Classification is a separately reviewed private record, not a caller boolean.
CREATE TABLE canonical_private.market_depth_reviews (
  snapshot_id uuid PRIMARY KEY REFERENCES canonical_private.market_book_snapshots(snapshot_id) ON DELETE RESTRICT,
  is_low_depth boolean NOT NULL,
  classification_source text NOT NULL CHECK (length(trim(classification_source)) > 0),
  threshold_key text NOT NULL CHECK (length(trim(threshold_key)) > 0),
  reviewed_by uuid NOT NULL,
  reviewed_at timestamptz NOT NULL,
  valid_until timestamptz NOT NULL CHECK (valid_until > reviewed_at)
);

CREATE INDEX market_book_snapshots_pair_time_idx
  ON canonical_private.market_book_snapshots(pair_id,observed_at DESC);
CREATE INDEX market_book_levels_walk_idx
  ON canonical_private.market_book_levels(snapshot_id,book_side,level_index);

CREATE FUNCTION canonical_private.reject_evidence_mutation()
RETURNS trigger LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = pg_catalog, canonical_private
AS $immutable_evidence$
BEGIN
  RAISE EXCEPTION 'Market depth evidence is immutable; % is forbidden',TG_OP
    USING ERRCODE='55000';
END;
$immutable_evidence$;

REVOKE ALL ON FUNCTION canonical_private.reject_evidence_mutation()
  FROM PUBLIC,anon,authenticated;
CREATE TRIGGER provider_market_crosswalk_immutable
  BEFORE UPDATE OR DELETE ON canonical_private.provider_market_crosswalk
  FOR EACH ROW EXECUTE FUNCTION canonical_private.reject_evidence_mutation();
CREATE TRIGGER provider_market_crosswalk_no_truncate
  BEFORE TRUNCATE ON canonical_private.provider_market_crosswalk
  FOR EACH STATEMENT EXECUTE FUNCTION canonical_private.reject_evidence_mutation();
CREATE TRIGGER market_snapshots_immutable
  BEFORE UPDATE OR DELETE ON canonical_private.market_book_snapshots
  FOR EACH ROW EXECUTE FUNCTION canonical_private.reject_evidence_mutation();
CREATE TRIGGER market_snapshots_no_truncate
  BEFORE TRUNCATE ON canonical_private.market_book_snapshots
  FOR EACH STATEMENT EXECUTE FUNCTION canonical_private.reject_evidence_mutation();
CREATE TRIGGER market_levels_immutable
  BEFORE UPDATE OR DELETE ON canonical_private.market_book_levels
  FOR EACH ROW EXECUTE FUNCTION canonical_private.reject_evidence_mutation();
CREATE TRIGGER market_levels_no_truncate
  BEFORE TRUNCATE ON canonical_private.market_book_levels
  FOR EACH STATEMENT EXECUTE FUNCTION canonical_private.reject_evidence_mutation();
CREATE TRIGGER market_reviews_immutable
  BEFORE UPDATE OR DELETE ON canonical_private.market_depth_reviews
  FOR EACH ROW EXECUTE FUNCTION canonical_private.reject_evidence_mutation();
CREATE TRIGGER market_reviews_no_truncate
  BEFORE TRUNCATE ON canonical_private.market_depth_reviews
  FOR EACH STATEMENT EXECUTE FUNCTION canonical_private.reject_evidence_mutation();

ALTER TABLE canonical_private.provider_market_crosswalk ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical_private.market_book_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical_private.market_book_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE canonical_private.market_depth_reviews ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON ALL TABLES IN SCHEMA canonical_private FROM PUBLIC,anon,authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA canonical_private FROM PUBLIC,anon,authenticated;

-- Read-only evaluator. It trusts only persisted private evidence, never JSON
-- supplied by a caller. No order, reservation, ledger, outbox or fill side effect.
CREATE FUNCTION canonical_private.evaluate_market_depth(
  p_snapshot_id uuid,
  p_side text,
  p_amount text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = pg_catalog, public, canonical_private
AS $evaluate_depth$
DECLARE
  v_snapshot canonical_private.market_book_snapshots%ROWTYPE;
  v_review canonical_private.market_depth_reviews%ROWTYPE;
  v_amount numeric(50,24);
  v_best_bid numeric(50,24);
  v_best_ask numeric(50,24);
  v_previous numeric(50,24);
  v_price numeric(50,24);
  v_quantity numeric(50,24);
  v_remaining numeric(50,24);
  v_notional numeric(50,24) := 0;
  v_benchmark numeric(50,24);
  v_cap integer;
  v_level_count integer;
  v_index integer;
  v_expected integer;
  v_side text;
  v_reason text;
  v_level record;
BEGIN
  IF p_snapshot_id IS NULL OR p_side IS NULL OR p_side NOT IN ('buy','sell')
     OR p_amount IS NULL
     OR p_amount !~ '^(0|[1-9][0-9]*)(\.[0-9]{1,24})?$' THEN
    RETURN jsonb_build_object('status','rejected','reason','invalid_request');
  END IF;
  v_amount := p_amount::numeric(50,24);
  IF v_amount <= 0 THEN
    RETURN jsonb_build_object('status','rejected','reason','invalid_request');
  END IF;

  SELECT * INTO v_snapshot
  FROM canonical_private.market_book_snapshots
  WHERE snapshot_id=p_snapshot_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status','rejected','reason','snapshot_missing');
  END IF;

  IF v_snapshot.observed_at > clock_timestamp()
     OR v_snapshot.observed_at < clock_timestamp()-interval '30 seconds' THEN
    RETURN jsonb_build_object('status','rejected','reason','quote_stale_or_invalid_timestamp');
  END IF;
  IF v_snapshot.received_at < v_snapshot.observed_at
     OR v_snapshot.received_at > clock_timestamp()+interval '5 seconds' THEN
    RETURN jsonb_build_object('status','rejected','reason','invalid_receive_timestamp');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.canonical_demo_pairs p
    JOIN public.canonical_provider_asset_mappings m
      ON m.pair_id=p.pair_id
    WHERE p.pair_id=v_snapshot.pair_id AND p.is_enabled
      AND m.mapping_id=v_snapshot.mapping_id
      AND m.provider_key=v_snapshot.provider_key
      AND m.provider_asset_id=v_snapshot.provider_asset_id
      AND m.status='verified' AND m.reviewed_at IS NOT NULL
  ) THEN
    RETURN jsonb_build_object('status','rejected','reason','provider_mapping_unverified_or_mismatched');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM canonical_private.provider_market_crosswalk x
    WHERE x.market_mapping_id=v_snapshot.market_mapping_id
      AND x.pair_id=v_snapshot.pair_id
      AND x.mapping_id=v_snapshot.mapping_id
      AND x.provider_key=v_snapshot.provider_key
      AND x.provider_asset_id=v_snapshot.provider_asset_id
      AND x.provider_market_id=v_snapshot.provider_market_id
      AND x.quote_asset=v_snapshot.quote_asset
      AND x.status='verified'
      AND x.reviewed_by IS NOT NULL
      AND x.reviewed_at IS NOT NULL
  ) THEN
    RETURN jsonb_build_object('status','rejected','reason','provider_market_crosswalk_unverified');
  END IF;

  SELECT * INTO v_review
  FROM canonical_private.market_depth_reviews
  WHERE snapshot_id=p_snapshot_id;
  IF NOT FOUND OR v_review.reviewed_by IS NULL
     OR v_review.reviewed_at > clock_timestamp()
     OR v_review.valid_until <= clock_timestamp()
     OR length(trim(v_review.classification_source))=0
     OR length(trim(v_review.threshold_key))=0 THEN
    RETURN jsonb_build_object('status','rejected','reason','low_depth_classification_unverified');
  END IF;

  -- Validate both sides are contiguous and correctly sorted; then reject crossed books.
  FOREACH v_side IN ARRAY ARRAY['bid','ask'] LOOP
    v_previous := NULL;
    v_expected := 1;
    v_level_count := 0;
    FOR v_level IN
      SELECT l.level_index,l.price
      FROM canonical_private.market_book_levels l
      WHERE l.snapshot_id=p_snapshot_id AND l.book_side=v_side
      ORDER BY l.level_index
    LOOP
      v_level_count := v_level_count+1;
      IF v_level.level_index <> v_expected THEN
        RETURN jsonb_build_object('status','rejected','reason','order_book_levels_not_contiguous');
      END IF;
      IF v_previous IS NOT NULL AND
         ((v_side='bid' AND v_level.price > v_previous) OR
          (v_side='ask' AND v_level.price < v_previous)) THEN
        RETURN jsonb_build_object('status','rejected','reason','order_book_not_sorted');
      END IF;
      IF v_expected=1 THEN
        IF v_side='bid' THEN v_best_bid:=v_level.price; ELSE v_best_ask:=v_level.price; END IF;
      END IF;
      v_previous:=v_level.price;
      v_expected:=v_expected+1;
    END LOOP;
    IF v_level_count=0 THEN
      RETURN jsonb_build_object('status','rejected','reason','order_book_depth_missing');
    END IF;
  END LOOP;

  IF v_best_bid >= v_best_ask THEN
    RETURN jsonb_build_object('status','rejected','reason','crossed_or_locked_order_book');
  END IF;

  v_cap := CASE WHEN v_review.is_low_depth THEN 30 ELSE 50 END;
  v_remaining:=v_amount;
  v_side:=CASE WHEN p_side='buy' THEN 'ask' ELSE 'bid' END;
  FOR v_level IN
    SELECT l.price,l.quantity
    FROM canonical_private.market_book_levels l
    WHERE l.snapshot_id=p_snapshot_id AND l.book_side=v_side
    ORDER BY l.level_index
  LOOP
    EXIT WHEN v_remaining=0;
    IF v_level.quantity < v_remaining THEN
      v_notional:=v_notional+(v_level.price*v_level.quantity);
      v_remaining:=v_remaining-v_level.quantity;
    ELSE
      v_notional:=v_notional+(v_level.price*v_remaining);
      v_remaining:=0;
    END IF;
  END LOOP;
  IF v_remaining>0 THEN
    RETURN jsonb_build_object('status','rejected','reason','insufficient_depth',
      'unfilled_amount',v_remaining::text);
  END IF;

  IF p_side='buy' THEN
    v_benchmark:=v_best_ask*v_amount;
    IF v_notional < v_benchmark THEN
      RETURN jsonb_build_object('status','rejected','reason','invalid_depth_vwap');
    END IF;
  ELSE
    v_benchmark:=v_best_bid*v_amount;
    IF v_notional > v_benchmark THEN
      RETURN jsonb_build_object('status','rejected','reason','invalid_depth_vwap');
    END IF;
  END IF;
  IF abs(v_notional-v_benchmark)*10000 > v_benchmark*v_cap THEN
    RETURN jsonb_build_object('status','rejected','reason','slippage_limit_exceeded',
      'cap_bps',v_cap);
  END IF;

  RETURN jsonb_build_object(
    'status','accepted_for_policy_review',
    'snapshot_id',p_snapshot_id,
    'pair_id',v_snapshot.pair_id,
    'side',p_side,
    'amount',v_amount::text,
    'best_bid',v_best_bid::text,
    'best_ask',v_best_ask::text,
    'depth_vwap',(v_notional/v_amount)::text,
    'slippage_cap_bps',v_cap,
    'classification_source',v_review.classification_source,
    'classification_threshold',v_review.threshold_key,
    'quote_observed_at',v_snapshot.observed_at,
    'note','Evidence evaluation only; no order acceptance, reservation, fill or settlement.'
  );
END;
$evaluate_depth$;

REVOKE ALL ON FUNCTION canonical_private.evaluate_market_depth(uuid,text,text)
  FROM PUBLIC,anon,authenticated;
