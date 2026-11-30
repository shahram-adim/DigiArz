-- Isolated rehearsal of the documented post-Stage-3 rollback.
-- ACCESS EXCLUSIVE is acquired before checking for new-provider rows so an
-- insert cannot race between the check and installation of the restrictive CHECK.
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '60s';
LOCK TABLE public.exchange_asset_observations IN ACCESS EXCLUSIVE MODE;

DO $b1$
DECLARE d text; a text[]; e text[]; v boolean;
BEGIN
 SELECT pg_get_constraintdef(oid),convalidated INTO d,v
 FROM pg_constraint WHERE conrelid='public.exchange_asset_observations'::regclass
 AND conname='exchange_asset_observations_exchange_check' AND contype='c';
 IF d IS NULL OR v IS DISTINCT FROM true THEN
   RAISE EXCEPTION 'Expected validated 17-provider CHECK';
 END IF;
 IF EXISTS(SELECT 1 FROM public.exchange_asset_observations WHERE exchange IN ('raastin','sarrafex','phinix','arzinja')) THEN
   RAISE EXCEPTION 'Rollback blocked: new-provider observations exist';
 END IF;
 IF EXISTS(SELECT 1 FROM pg_constraint WHERE conrelid='public.exchange_asset_observations'::regclass
   AND conname='exchange_asset_observations_exchange_check_v2') THEN
   RAISE EXCEPTION 'Temporary rollback constraint name already exists';
 END IF;
 SELECT array_agg(captures[1] ORDER BY captures[1]) INTO a
 FROM regexp_matches(d,'''([^'']+)''','g') AS matches(captures);
 SELECT array_agg(provider ORDER BY provider) INTO e FROM unnest(ARRAY[
  'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
  'bit24','balinex','abantether','okex','tetherland','kifpool','raastin','sarrafex','phinix','arzinja'
 ]::text[]) AS provider;
 IF a IS DISTINCT FROM e THEN RAISE EXCEPTION 'Expected exact 17-provider CHECK; got %',a; END IF;
END;
$b1$;

ALTER TABLE public.exchange_asset_observations
 ADD CONSTRAINT exchange_asset_observations_exchange_check_v2
 CHECK (exchange = ANY(ARRAY[
  'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
  'bit24','balinex','abantether','okex','tetherland','kifpool'
 ]::text[])) NOT VALID;
COMMIT;

BEGIN;
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='5min';
ALTER TABLE public.exchange_asset_observations
 VALIDATE CONSTRAINT exchange_asset_observations_exchange_check_v2;
COMMIT;

BEGIN;
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='60s';
DO $b3$
DECLARE d text; current_d text; a text[]; e text[]; v boolean; current_v boolean;
BEGIN
 SELECT pg_get_constraintdef(oid),convalidated INTO d,v
 FROM pg_constraint WHERE conrelid='public.exchange_asset_observations'::regclass
 AND conname='exchange_asset_observations_exchange_check_v2' AND contype='c';
 SELECT pg_get_constraintdef(oid),convalidated INTO current_d,current_v
 FROM pg_constraint WHERE conrelid='public.exchange_asset_observations'::regclass
 AND conname='exchange_asset_observations_exchange_check' AND contype='c';
 IF d IS NULL OR current_d IS NULL OR v IS DISTINCT FROM true OR current_v IS DISTINCT FROM true THEN
   RAISE EXCEPTION 'Expected both current 17-provider and rollback 13-provider CHECKs validated';
 END IF;
 SELECT array_agg(captures[1] ORDER BY captures[1]) INTO a
 FROM regexp_matches(current_d,'''([^'']+)''','g') AS matches(captures);
 SELECT array_agg(provider ORDER BY provider) INTO e FROM unnest(ARRAY[
  'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
  'bit24','balinex','abantether','okex','tetherland','kifpool','raastin','sarrafex','phinix','arzinja'
 ]::text[]) AS provider;
 IF a IS DISTINCT FROM e THEN RAISE EXCEPTION 'Current CHECK is not exact 17-provider set: %',a; END IF;
 SELECT array_agg(captures[1] ORDER BY captures[1]) INTO a
 FROM regexp_matches(d,'''([^'']+)''','g') AS matches(captures);
 SELECT array_agg(provider ORDER BY provider) INTO e FROM unnest(ARRAY[
  'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
  'bit24','balinex','abantether','okex','tetherland','kifpool'
 ]::text[]) AS provider;
 IF a IS DISTINCT FROM e THEN RAISE EXCEPTION 'Rollback CHECK is not exact 13-provider set: %',a; END IF;
END;
$b3$;
ALTER TABLE public.exchange_asset_observations
 DROP CONSTRAINT exchange_asset_observations_exchange_check;
ALTER TABLE public.exchange_asset_observations
 RENAME CONSTRAINT exchange_asset_observations_exchange_check_v2
 TO exchange_asset_observations_exchange_check;
COMMIT;

DO $final$
DECLARE d text; a text[]; e text[]; v boolean; c text;
BEGIN
 SELECT pg_get_constraintdef(oid),convalidated INTO d,v
 FROM pg_constraint WHERE conrelid='public.exchange_asset_observations'::regclass
 AND conname='exchange_asset_observations_exchange_check' AND contype='c';
 IF d IS NULL OR v IS DISTINCT FROM true THEN RAISE EXCEPTION 'Final CHECK missing or unvalidated'; END IF;
 SELECT array_agg(captures[1] ORDER BY captures[1]) INTO a
 FROM regexp_matches(d,'''([^'']+)''','g') AS matches(captures);
 SELECT array_agg(provider ORDER BY provider) INTO e FROM unnest(ARRAY[
  'nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir',
  'bit24','balinex','abantether','okex','tetherland','kifpool'
 ]::text[]) AS provider;
 IF a IS DISTINCT FROM e THEN RAISE EXCEPTION 'Final allowlist mismatch: %',a; END IF;
 BEGIN
  INSERT INTO public.exchange_asset_observations
   (exchange,market_symbol,base_symbol,quote_symbol,source_url,source_payload,is_active)
  VALUES('raastin','ROLLBACK-RAASTIN','ROLLBACK','USDT','https://example.test','{}'::jsonb,false);
  RAISE EXCEPTION 'Raastin unexpectedly passed restored CHECK';
 EXCEPTION WHEN check_violation THEN
  GET STACKED DIAGNOSTICS c=CONSTRAINT_NAME;
  IF c<>'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
 END;
 BEGIN
  INSERT INTO public.exchange_asset_observations
   (exchange,market_symbol,base_symbol,quote_symbol,source_url,source_payload,is_active)
  VALUES('sarrafex','ROLLBACK-SARRAFEX','ROLLBACK','USDT','https://example.test','{}'::jsonb,false);
  RAISE EXCEPTION 'Sarrafex unexpectedly passed restored CHECK';
 EXCEPTION WHEN check_violation THEN
  GET STACKED DIAGNOSTICS c=CONSTRAINT_NAME;
  IF c<>'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
 END;
 BEGIN
  INSERT INTO public.exchange_asset_observations
   (exchange,market_symbol,base_symbol,quote_symbol,source_url,source_payload,is_active)
  VALUES('phinix','ROLLBACK-PHINIX','ROLLBACK','TMN','https://api.phinix.ir/v1/markets','{}'::jsonb,false);
  RAISE EXCEPTION 'Phinix unexpectedly passed restored CHECK';
 EXCEPTION WHEN check_violation THEN
  GET STACKED DIAGNOSTICS c=CONSTRAINT_NAME;
  IF c<>'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
 END;
 BEGIN
  INSERT INTO public.exchange_asset_observations
   (exchange,market_symbol,base_symbol,quote_symbol,source_url,source_payload,is_active)
  VALUES('arzinja','ROLLBACK-ARZINJA','ROLLBACK','IRT','https://api-v2.arzinja.app/api/v1/services/market/all-market','{}'::jsonb,false);
  RAISE EXCEPTION 'Arzinja unexpectedly passed restored CHECK';
 EXCEPTION WHEN check_violation THEN
  GET STACKED DIAGNOSTICS c=CONSTRAINT_NAME;
  IF c<>'exchange_asset_observations_exchange_check' THEN RAISE; END IF;
 END;
END;
$final$;

SELECT 'Provider allowlist rollback rehearsal: PASS' AS result;
