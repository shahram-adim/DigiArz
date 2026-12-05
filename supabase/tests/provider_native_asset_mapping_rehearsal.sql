\set ON_ERROR_STOP on
-- Isolated provider-native identity mapping rehearsal. Disposable PostgreSQL only.
CREATE SCHEMA provider_mapping_rehearsal;

CREATE TABLE provider_mapping_rehearsal.canonical_pairs (
  pair_id uuid PRIMARY KEY,
  coingecko_id text NOT NULL UNIQUE
);

CREATE TABLE provider_mapping_rehearsal.asset_mappings (
  mapping_id uuid PRIMARY KEY,
  provider_key text NOT NULL CHECK (provider_key = lower(trim(provider_key)) AND provider_key <> ''),
  provider_asset_id text NOT NULL CHECK (trim(provider_asset_id) <> ''),
  network_key text NOT NULL DEFAULT '',
  pair_id uuid NOT NULL REFERENCES provider_mapping_rehearsal.canonical_pairs(pair_id) ON DELETE RESTRICT,
  status text NOT NULL CHECK (status IN ('pending','verified','disabled')),
  source_reference text NOT NULL CHECK (trim(source_reference) <> ''),
  reviewed_at timestamptz,
  UNIQUE (provider_key, provider_asset_id, network_key),
  UNIQUE (mapping_id, pair_id, provider_key, provider_asset_id),
  CHECK ((status = 'verified' AND reviewed_at IS NOT NULL)
      OR (status <> 'verified' AND reviewed_at IS NULL))
);

CREATE TABLE provider_mapping_rehearsal.quotes (
  quote_id uuid PRIMARY KEY,
  mapping_id uuid NOT NULL,
  pair_id uuid NOT NULL,
  provider_key text NOT NULL,
  provider_asset_id text NOT NULL,
  price numeric(50,24) NOT NULL CHECK (price > 0),
  observed_at timestamptz NOT NULL,
  FOREIGN KEY (mapping_id, pair_id, provider_key, provider_asset_id)
    REFERENCES provider_mapping_rehearsal.asset_mappings
      (mapping_id, pair_id, provider_key, provider_asset_id) ON DELETE RESTRICT
);

CREATE FUNCTION provider_mapping_rehearsal.require_verified_mapping()
RETURNS trigger LANGUAGE plpgsql
SET search_path = pg_catalog, provider_mapping_rehearsal
AS $mapping_guard$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM provider_mapping_rehearsal.asset_mappings m
    WHERE m.mapping_id = NEW.mapping_id
      AND m.pair_id = NEW.pair_id
      AND m.provider_key = NEW.provider_key
      AND m.provider_asset_id = NEW.provider_asset_id
      AND m.status = 'verified'
  ) THEN
    RAISE EXCEPTION 'quote requires an exact verified provider-asset mapping'
      USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$mapping_guard$;

CREATE TRIGGER quotes_require_verified_mapping
BEFORE INSERT OR UPDATE ON provider_mapping_rehearsal.quotes
FOR EACH ROW EXECUTE FUNCTION provider_mapping_rehearsal.require_verified_mapping();

INSERT INTO provider_mapping_rehearsal.canonical_pairs VALUES
 ('11111111-1111-4111-8111-111111111111','asset-alpha'),
 ('22222222-2222-4222-8222-222222222222','asset-beta');

-- Same native ID across different provider namespaces is valid and unambiguous.
INSERT INTO provider_mapping_rehearsal.asset_mappings VALUES
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','exchange_a','native-42','', '11111111-1111-4111-8111-111111111111','verified','https://example.invalid/a','2026-12-04T00:00:00Z'),
 ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','exchange_b','native-42','', '22222222-2222-4222-8222-222222222222','verified','https://example.invalid/b','2026-12-04T00:00:00Z'),
 ('cccccccc-cccc-4ccc-8ccc-cccccccccccc','exchange_a','pending-9','', '22222222-2222-4222-8222-222222222222','pending','https://example.invalid/pending',NULL),
 ('dddddddd-dddd-4ddd-8ddd-dddddddddddd','exchange_a','disabled-7','', '11111111-1111-4111-8111-111111111111','disabled','https://example.invalid/disabled',NULL),
 ('abababab-abab-4bab-8bab-abababababab','exchange_a','native-42','network-b', '22222222-2222-4222-8222-222222222222','verified','https://example.invalid/a-network-b','2026-12-04T00:00:00Z');

DO $positive$
BEGIN
  INSERT INTO provider_mapping_rehearsal.quotes
  VALUES ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '11111111-1111-4111-8111-111111111111','exchange_a','native-42',12.5,now());
  IF (SELECT count(*) FROM provider_mapping_rehearsal.quotes) <> 1 THEN
    RAISE EXCEPTION 'verified mapping quote was not accepted';
  END IF;
END;
$positive$;

DO $negative$
BEGIN
  -- Same provider/native/network identity cannot point to a second canonical asset.
  BEGIN
    INSERT INTO provider_mapping_rehearsal.asset_mappings VALUES
      ('ffffffff-ffff-4fff-8fff-ffffffffffff','exchange_a','native-42','',
       '22222222-2222-4222-8222-222222222222','verified','https://example.invalid/duplicate','2026-12-04T00:00:00Z');
    RAISE EXCEPTION 'duplicate provider-native identity unexpectedly accepted';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  -- The BEFORE trigger rejects a pair mismatch before the composite FK is evaluated.
  BEGIN
    INSERT INTO provider_mapping_rehearsal.quotes
    VALUES ('12121212-1212-4212-8212-121212121212',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
      '22222222-2222-4222-8222-222222222222','exchange_a','native-42',12.5,now());
    RAISE EXCEPTION 'wrong-pair quote unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- Pending and disabled mappings cannot authorize quote ingestion.
  BEGIN
    INSERT INTO provider_mapping_rehearsal.quotes
    VALUES ('13131313-1313-4313-8313-131313131313',
      'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
      '22222222-2222-4222-8222-222222222222','exchange_a','pending-9',1,now());
    RAISE EXCEPTION 'pending mapping unexpectedly authorized a quote';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    INSERT INTO provider_mapping_rehearsal.quotes
    VALUES ('14141414-1414-4414-8414-141414141414',
      'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
      '11111111-1111-4111-8111-111111111111','exchange_a','disabled-7',1,now());
    RAISE EXCEPTION 'disabled mapping unexpectedly authorized a quote';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END;
$negative$;

SELECT 'provider-native identity mapping rehearsal: PASS' AS result;
DROP SCHEMA provider_mapping_rehearsal CASCADE;
