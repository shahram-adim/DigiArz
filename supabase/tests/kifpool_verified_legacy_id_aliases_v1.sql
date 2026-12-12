-- Disposable PostgreSQL contract test for the five Kifpool legacy-ID aliases.
-- This tests the exact four-part identity gate used by process_iran_exchange_asset_sync:
-- source nameId + current CoinGecko ID + normalized source name + normalized current name,
-- additionally constrained by the observed market symbol.

DO $kifpool_verified_legacy_id_aliases$
DECLARE
  v_resolved integer;
  v_distinct integer;
BEGIN
  WITH aliases(source_id,coingecko_id,legacy_name,current_name) AS (
    VALUES
      ('Aleph.im','aleph','alephim','alephcloud'),
      ('dexe-protocol','dexe','dexeprotocol','dexe'),
      ('fetch','fetch-ai','fetchai','artificialsuperintelligencealliance'),
      ('gala-games-meme','gala','galagames','gala'),
      ('kava-io','kava','kavaio','kava')
  ),
  observations(source_id,base_symbol,asset_name) AS (
    VALUES
      ('Aleph.im','ALEPH','Aleph.im'),
      ('dexe-protocol','DEXE','DeXe Protocol'),
      ('fetch','FET','Fetch.ai'),
      ('gala-games-meme','GALA','Gala Games'),
      ('kava-io','KAVA','Kava.io'),
      -- Negative controls: ticker-only and source-ID-only matches must not resolve.
      ('wrong-fetch-id','FET','Fetch.ai'),
      ('fetch','OTHER','Fetch.ai')
  ),
  assets(coingecko_id,symbol,name) AS (
    VALUES
      ('aleph','ALEPH','Aleph Cloud'),
      ('dexe','DEXE','DeXe'),
      ('fetch-ai','FET','Artificial Superintelligence Alliance'),
      ('gala','GALA','GALA'),
      ('kava','KAVA','Kava'),
      ('unrelated-fetch','FET','Fetch.ai')
  ),
  resolved AS (
    SELECT o.source_id,ca.coingecko_id
    FROM observations o
    JOIN assets ca ON upper(ca.symbol)=upper(o.base_symbol)
    JOIN aliases a
      ON a.source_id=o.source_id
     AND a.coingecko_id=ca.coingecko_id
     AND a.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
     AND a.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
  )
  SELECT count(*),count(distinct coingecko_id)
    INTO v_resolved,v_distinct
  FROM resolved;

  IF v_resolved<>5 OR v_distinct<>5 THEN
    RAISE EXCEPTION 'Expected five unique verified Kifpool mappings, got rows %, ids %',
      v_resolved,v_distinct;
  END IF;
END
$kifpool_verified_legacy_id_aliases$;
