-- Disposable PostgreSQL contract test for legacy ticker-balance reconciliation.
-- DRAFT/CI ONLY. Never execute against Production.
-- A current unique ticker is not historical identity evidence. Only an explicit,
-- independently verified user+legacy-ticker -> CoinGecko-ID mapping may migrate.
BEGIN;

CREATE TEMP TABLE candidate_assets (
  coingecko_id text PRIMARY KEY,
  ticker text NOT NULL,
  is_active boolean NOT NULL DEFAULT true
) ON COMMIT DROP;

CREATE TEMP TABLE legacy_balances (
  user_id uuid NOT NULL,
  asset text NOT NULL,
  balance numeric(38,18) NOT NULL CHECK (balance >= 0),
  PRIMARY KEY (user_id, asset)
) ON COMMIT DROP;

CREATE TEMP TABLE verified_identity_map (
  user_id uuid NOT NULL,
  legacy_asset text NOT NULL,
  coingecko_id text NOT NULL REFERENCES candidate_assets(coingecko_id),
  evidence_ref text NOT NULL CHECK (length(trim(evidence_ref)) > 0),
  verified_at timestamptz NOT NULL,
  PRIMARY KEY (user_id, legacy_asset),
  UNIQUE (user_id, legacy_asset, coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE migrated_balances (
  user_id uuid NOT NULL,
  coingecko_id text NOT NULL REFERENCES candidate_assets(coingecko_id),
  balance numeric(38,18) NOT NULL CHECK (balance >= 0),
  source_asset text NOT NULL,
  PRIMARY KEY (user_id, coingecko_id)
) ON COMMIT DROP;

CREATE TEMP TABLE quarantined_balances (
  user_id uuid NOT NULL,
  legacy_asset text NOT NULL,
  balance numeric(38,18) NOT NULL,
  reason text NOT NULL CHECK (reason IN ('ambiguous_ticker','unverified_identity')),
  candidate_count integer NOT NULL,
  PRIMARY KEY (user_id, legacy_asset)
) ON COMMIT DROP;

INSERT INTO candidate_assets(coingecko_id,ticker) VALUES
 ('aero','AERO'),
 ('aerodrome-finance','AERO'),
 ('bitcoin','BTC'),
 ('dogecoin','DOGE');

INSERT INTO legacy_balances(user_id,asset,balance) VALUES
 ('00000000-0000-0000-0000-000000000001','AERO',10),
 ('00000000-0000-0000-0000-000000000001','BTC',2),
 ('00000000-0000-0000-0000-000000000001','DOGE',5);

-- Only DOGE has external, explicit identity evidence. BTC being unique in
-- today's catalog is deliberately insufficient to prove historical identity.
INSERT INTO verified_identity_map(user_id,legacy_asset,coingecko_id,evidence_ref,verified_at)
VALUES
 ('00000000-0000-0000-0000-000000000001','DOGE','dogecoin',
  'review:exchange-deposit-record-2026-12-03',now());

-- Migration candidate: explicit verified mapping only. Never JOIN on ticker alone.
INSERT INTO migrated_balances(user_id,coingecko_id,balance,source_asset)
SELECT l.user_id,m.coingecko_id,l.balance,l.asset
FROM legacy_balances l
JOIN verified_identity_map m
  ON m.user_id=l.user_id
 AND m.legacy_asset=l.asset;

INSERT INTO quarantined_balances(user_id,legacy_asset,balance,reason,candidate_count)
SELECT l.user_id,l.asset,l.balance,
       CASE WHEN c.candidate_count > 1
            THEN 'ambiguous_ticker'
            ELSE 'unverified_identity' END,
       c.candidate_count
FROM legacy_balances l
LEFT JOIN LATERAL (
  SELECT count(*)::integer AS candidate_count
  FROM candidate_assets a
  WHERE a.is_active IS TRUE AND upper(a.ticker)=upper(l.asset)
) c ON true
WHERE NOT EXISTS (
  SELECT 1 FROM verified_identity_map m
  WHERE m.user_id=l.user_id AND m.legacy_asset=l.asset
);

DO $assert_reconciliation$
BEGIN
  IF (SELECT count(*) FROM migrated_balances) <> 1
     OR NOT EXISTS (
       SELECT 1 FROM migrated_balances
       WHERE coingecko_id='dogecoin' AND balance=5 AND source_asset='DOGE'
     ) THEN
    RAISE EXCEPTION 'Only the explicitly verified DOGE balance should migrate';
  END IF;

  IF (SELECT count(*) FROM quarantined_balances) <> 2
     OR NOT EXISTS (
       SELECT 1 FROM quarantined_balances
       WHERE legacy_asset='AERO' AND reason='ambiguous_ticker'
         AND candidate_count=2 AND balance=10
     )
     OR NOT EXISTS (
       SELECT 1 FROM quarantined_balances
       WHERE legacy_asset='BTC' AND reason='unverified_identity'
         AND candidate_count=1 AND balance=2
     ) THEN
    RAISE EXCEPTION 'Ambiguous or unverified legacy balances were not quarantined';
  END IF;

  IF (SELECT coalesce(sum(balance),0) FROM migrated_balances)
       + (SELECT coalesce(sum(balance),0) FROM quarantined_balances)
     <> (SELECT coalesce(sum(balance),0) FROM legacy_balances) THEN
    RAISE EXCEPTION 'Reconciliation lost or duplicated legacy balance value';
  END IF;

  IF EXISTS (
    SELECT 1 FROM migrated_balances m
    JOIN quarantined_balances q
      ON q.user_id=m.user_id AND q.legacy_asset=m.source_asset
  ) THEN
    RAISE EXCEPTION 'A legacy balance was both migrated and quarantined';
  END IF;
END
$assert_reconciliation$;

ROLLBACK;
