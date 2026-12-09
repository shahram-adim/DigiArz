\set ON_ERROR_STOP on
-- This file runs ONLY against the disposable PostgreSQL service in GitHub Actions.
-- Never point this script at Supabase or any persistent database.

CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE SCHEMA auth;
CREATE FUNCTION auth.uid() RETURNS uuid
LANGUAGE sql STABLE
AS $$
  SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
GRANT USAGE ON SCHEMA auth TO authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;
GRANT USAGE ON SCHEMA public TO authenticated;

\echo 'Applying schema prototype to disposable PostgreSQL 17'
\i tests/fixtures/canonical-pair-schema-prototype.sql
\echo 'Applying RPC prototype to disposable PostgreSQL 17'
\i tests/fixtures/canonical-pair-rpc-prototype.sql
\echo 'Applying private market-depth evidence contract to disposable PostgreSQL 17'
\i tests/fixtures/canonical-market-depth-evidence.sql

DO $$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='public' AND c.relkind='r'
    AND c.relname IN (
      'canonical_demo_pairs','canonical_provider_asset_mappings','canonical_market_quotes',
      'canonical_demo_wallets','canonical_asset_balances','canonical_demo_orders',
      'canonical_order_outbox','canonical_order_reservations','canonical_conditional_orders',
      'canonical_stop_limit_orders','canonical_demo_trades','canonical_demo_ledger_entries'
    );
  IF v_count <> 12 THEN RAISE EXCEPTION 'Expected 12 canonical tables, got %',v_count; END IF;

  SELECT count(*) INTO v_count
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='public' AND c.relkind='r' AND c.relname LIKE 'canonical_%'
    AND c.relrowsecurity;
  IF v_count <> 12 THEN RAISE EXCEPTION 'RLS is not enabled on all 12 canonical tables'; END IF;

  IF has_function_privilege('anon','public.get_my_demo_wallet_summary()','EXECUTE') THEN
    RAISE EXCEPTION 'anon unexpectedly has wallet summary execute privilege';
  END IF;
  IF NOT has_function_privilege('authenticated','public.get_my_demo_wallet_summary()','EXECUTE') THEN
    RAISE EXCEPTION 'authenticated is missing wallet summary execute privilege';
  END IF;
END $$;

-- Security-definer hardening: every prototype SECURITY DEFINER function must pin
-- search_path and deny execution to anon/PUBLIC; authenticated may execute only
-- the four intentionally exposed RPCs.
DO $security_check$
DECLARE
  f record;
  v_authenticated boolean;
BEGIN
  FOR f IN
    SELECT p.oid, p.proname, p.proconfig,
           pg_get_function_identity_arguments(p.oid) AS identity_args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public' AND p.prosecdef
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM unnest(coalesce(f.proconfig, ARRAY[]::text[])) cfg
      WHERE cfg = 'search_path=pg_catalog, public'
    ) THEN
      RAISE EXCEPTION 'SECURITY DEFINER function % lacks pinned search_path',f.proname;
    END IF;
    IF has_function_privilege('anon',f.oid,'EXECUTE') THEN
      RAISE EXCEPTION 'anon can execute SECURITY DEFINER function %',f.proname;
    END IF;
    IF EXISTS (
      SELECT 1
      FROM aclexplode(coalesce(
        (SELECT proacl FROM pg_proc WHERE oid=f.oid),
        acldefault('f',(SELECT proowner FROM pg_proc WHERE oid=f.oid))
      )) a
      WHERE a.grantee=0 AND a.privilege_type='EXECUTE'
    ) THEN
      RAISE EXCEPTION 'PUBLIC can execute SECURITY DEFINER function %',f.proname;
    END IF;
    v_authenticated := has_function_privilege('authenticated',f.oid,'EXECUTE');
    IF f.proname IN (
      'get_my_demo_wallet_summary','place_canonical_market_order',
      'place_canonical_limit_order','cancel_canonical_limit_order'
    ) AND NOT v_authenticated THEN
      RAISE EXCEPTION 'authenticated cannot execute intended RPC %',f.proname;
    END IF;
  END LOOP;
END $security_check$;

-- Synthetic-only fixtures. No production data or secrets are used.
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,quote_asset,display_symbol,is_enabled)
VALUES ('11111111-1111-4111-8111-111111111111','bitcoin','USDT','BTC/USDT',true);

INSERT INTO public.canonical_provider_asset_mappings(
  mapping_id,provider_key,provider_asset_id,network_key,pair_id,status,source_reference,reviewed_at
) VALUES (
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','test-provider','btc-usdt','',
  '11111111-1111-4111-8111-111111111111','verified','synthetic-fixture',clock_timestamp()
);

INSERT INTO public.canonical_market_quotes(pair_id,mapping_id,price,provider,provider_asset_id,observed_at)
VALUES (
  '11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  10,'test-provider','btc-usdt',clock_timestamp()
);

INSERT INTO public.canonical_demo_wallets(user_id,balance)
VALUES
 ('22222222-2222-4222-8222-222222222222',100),
 ('33333333-3333-4333-8333-333333333333',500);

-- Trusted market-depth evidence contract: synthetic private snapshots only.
-- Exact provider market identity is separately reviewed and tied to the asset mapping.
INSERT INTO canonical_private.provider_market_crosswalk(
 market_mapping_id,provider_key,provider_market_id,mapping_id,pair_id,
 provider_asset_id,quote_asset,status,source_reference,reviewed_by,reviewed_at
) VALUES (
 '99999999-9999-4999-8999-999999999999','test-provider','BTC-USDT',
 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','11111111-1111-4111-8111-111111111111',
 'btc-usdt','USDT','verified','synthetic-market-crosswalk',
 '88888888-8888-4888-8888-888888888888',clock_timestamp()
);

INSERT INTO canonical_private.market_book_snapshots(
  snapshot_id,pair_id,mapping_id,market_mapping_id,provider_key,provider_asset_id,
  provider_market_id,quote_asset,observed_at,source_sequence,source_payload_sha256,source_reference
) VALUES
 ('77777777-7777-4777-8777-777777777771','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','99999999-9999-4999-8999-999999999999',
  'test-provider','btc-usdt','BTC-USDT',
  'USDT',clock_timestamp(),'seq-1',repeat('a',64),'synthetic://book/1'),
 ('77777777-7777-4777-8777-777777777772','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','99999999-9999-4999-8999-999999999999',
  'test-provider','btc-usdt','BTC-USDT',
  'USDT',clock_timestamp(),'seq-2',repeat('b',64),'synthetic://book/2'),
 ('77777777-7777-4777-8777-777777777773','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','99999999-9999-4999-8999-999999999999',
  'test-provider','btc-usdt','BTC-USDT',
  'USDT',clock_timestamp()-interval '31 seconds','seq-3',repeat('c',64),'synthetic://book/3'),
 ('77777777-7777-4777-8777-777777777774','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','99999999-9999-4999-8999-999999999999',
  'test-provider','btc-usdt','BTC-USDT',
  'USDT',clock_timestamp(),'seq-4',repeat('d',64),'synthetic://book/4'),
 ('77777777-7777-4777-8777-777777777775','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','99999999-9999-4999-8999-999999999999',
  'test-provider','btc-usdt','BTC-USDT',
  'USDT',clock_timestamp(),'seq-5',repeat('e',64),'synthetic://book/5'),
 ('77777777-7777-4777-8777-777777777776','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','99999999-9999-4999-8999-999999999999',
  'test-provider','btc-usdt','BTC-USDT',
  'USDT',clock_timestamp(),'seq-6',repeat('f',64),'synthetic://book/6'),
 ('77777777-7777-4777-8777-777777777777','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','99999999-9999-4999-8999-999999999999',
  'test-provider','btc-usdt','BTC-USDT',
  'USDT',clock_timestamp(),'seq-7',repeat('1',64),'synthetic://book/7');

INSERT INTO canonical_private.market_book_levels(snapshot_id,book_side,level_index,price,quantity) VALUES
 ('77777777-7777-4777-8777-777777777771','bid',1,99,2),
 ('77777777-7777-4777-8777-777777777771','ask',1,100,0.5),
 ('77777777-7777-4777-8777-777777777771','ask',2,100.4,1),
 ('77777777-7777-4777-8777-777777777772','bid',1,99,1),
 ('77777777-7777-4777-8777-777777777772','ask',1,100,0.5),
 ('77777777-7777-4777-8777-777777777772','ask',2,100.8,0.5),
 ('77777777-7777-4777-8777-777777777773','bid',1,99,2),
 ('77777777-7777-4777-8777-777777777773','ask',1,100,2),
 ('77777777-7777-4777-8777-777777777774','bid',1,99,1),
 ('77777777-7777-4777-8777-777777777774','ask',1,100,0.25),
 ('77777777-7777-4777-8777-777777777775','bid',1,99,2),
 ('77777777-7777-4777-8777-777777777775','ask',1,100,2),
 ('77777777-7777-4777-8777-777777777776','bid',1,101,2),
 ('77777777-7777-4777-8777-777777777776','ask',1,100,2),
 ('77777777-7777-4777-8777-777777777777','bid',1,99,2),
 ('77777777-7777-4777-8777-777777777777','ask',1,100.5,2),
 ('77777777-7777-4777-8777-777777777777','ask',2,100,2);

INSERT INTO canonical_private.market_depth_reviews(
 snapshot_id,is_low_depth,classification_source,threshold_key,reviewed_by,reviewed_at,valid_until
) VALUES
 ('77777777-7777-4777-8777-777777777771',false,'synthetic-review-v1','synthetic-threshold-v1',
  '88888888-8888-4888-8888-888888888888',clock_timestamp(),clock_timestamp()+interval '5 minutes'),
 ('77777777-7777-4777-8777-777777777772',true,'synthetic-review-v1','synthetic-threshold-v1',
  '88888888-8888-4888-8888-888888888888',clock_timestamp(),clock_timestamp()+interval '5 minutes'),
 ('77777777-7777-4777-8777-777777777773',false,'synthetic-review-v1','synthetic-threshold-v1',
  '88888888-8888-4888-8888-888888888888',clock_timestamp(),clock_timestamp()+interval '5 minutes'),
 ('77777777-7777-4777-8777-777777777774',false,'synthetic-review-v1','synthetic-threshold-v1',
  '88888888-8888-4888-8888-888888888888',clock_timestamp(),clock_timestamp()+interval '5 minutes'),
 ('77777777-7777-4777-8777-777777777776',false,'synthetic-review-v1','synthetic-threshold-v1',
  '88888888-8888-4888-8888-888888888888',clock_timestamp(),clock_timestamp()+interval '5 minutes'),
 ('77777777-7777-4777-8777-777777777777',false,'synthetic-review-v1','synthetic-threshold-v1',
  '88888888-8888-4888-8888-888888888888',clock_timestamp(),clock_timestamp()+interval '5 minutes');

DO $depth_contract$
DECLARE
 v jsonb;
 v_before_orders integer;
 v_before_reservations integer;
BEGIN
 IF has_schema_privilege('anon','canonical_private','USAGE')
    OR has_schema_privilege('authenticated','canonical_private','USAGE')
    OR has_function_privilege('anon','canonical_private.evaluate_market_depth(uuid,text,text)','EXECUTE')
    OR has_function_privilege('authenticated','canonical_private.evaluate_market_depth(uuid,text,text)','EXECUTE') THEN
   RAISE EXCEPTION 'Private market evidence is exposed to client roles';
 END IF;

 SELECT count(*) INTO v_before_orders FROM public.canonical_demo_orders;
 SELECT count(*) INTO v_before_reservations FROM public.canonical_order_reservations;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777771','buy','1');
 IF v->>'status'<>'accepted_for_policy_review'
    OR (v->>'slippage_cap_bps')::integer<>50
    OR abs((v->>'depth_vwap')::numeric-100.2)>0.000000000000000000000001 THEN
   RAISE EXCEPTION 'Valid BUY depth evaluation failed: %',v;
 END IF;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777771','sell','1');
 IF v->>'status'<>'accepted_for_policy_review'
    OR (v->>'depth_vwap')::numeric<>99 THEN
   RAISE EXCEPTION 'Valid SELL depth evaluation failed: %',v;
 END IF;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777772','buy','1');
 IF v->>'reason'<>'slippage_limit_exceeded' OR (v->>'cap_bps')::integer<>30 THEN
   RAISE EXCEPTION 'Low-depth 30 bps cap was not enforced: %',v;
 END IF;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777773','buy','1');
 IF v->>'reason'<>'quote_stale_or_invalid_timestamp' THEN
   RAISE EXCEPTION 'Stale market snapshot was not rejected: %',v;
 END IF;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777774','buy','1');
 IF v->>'reason'<>'insufficient_depth' THEN
   RAISE EXCEPTION 'Insufficient book depth was not rejected: %',v;
 END IF;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777775','buy','1');
 IF v->>'reason'<>'low_depth_classification_unverified' THEN
   RAISE EXCEPTION 'Missing low-depth review was not rejected: %',v;
 END IF;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777776','buy','1');
 IF v->>'reason'<>'crossed_or_locked_order_book' THEN
   RAISE EXCEPTION 'Crossed/locked order book was not rejected: %',v;
 END IF;

 v:=canonical_private.evaluate_market_depth(
   '77777777-7777-4777-8777-777777777777','buy','1');
 IF v->>'reason'<>'order_book_not_sorted' THEN
   RAISE EXCEPTION 'Unsorted order book was not rejected: %',v;
 END IF;

 BEGIN
   UPDATE canonical_private.market_book_snapshots
      SET source_sequence='tampered'
    WHERE snapshot_id='77777777-7777-4777-8777-777777777771';
   RAISE EXCEPTION 'Market evidence UPDATE unexpectedly succeeded';
 EXCEPTION WHEN SQLSTATE '55000' THEN NULL;
 END;

 IF (SELECT count(*) FROM public.canonical_demo_orders)<>v_before_orders
    OR (SELECT count(*) FROM public.canonical_order_reservations)<>v_before_reservations THEN
   RAISE EXCEPTION 'Market depth evaluator created order or reservation side effects';
 END IF;
END;
$depth_contract$;

\echo 'PASS: private immutable market-depth evidence and server-side policy evaluator'

-- Exercise authenticated ownership, exact decimal reservation, idempotency and cancel.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',false);

DO $$
DECLARE
  v_result jsonb;
  v_replay jsonb;
  v_summary jsonb;
  v_order_id uuid;
  v_visible_wallets integer;
  v_ledger_count integer;
  v_market_rejected boolean := false;
BEGIN
  SELECT count(*) INTO v_visible_wallets FROM public.canonical_demo_wallets;
  IF v_visible_wallets <> 1 THEN
    RAISE EXCEPTION 'RLS owner isolation failed: authenticated user sees % wallets',v_visible_wallets;
  END IF;

  v_summary := public.get_my_demo_wallet_summary();
  IF (v_summary->>'balance_usdt')::numeric <> 100 OR (v_summary->>'available_usdt')::numeric <> 100 THEN
    RAISE EXCEPTION 'Unexpected initial wallet summary: %',v_summary;
  END IF;

  -- A last-price-only quote must never authorize Market intake.
  BEGIN
    PERFORM public.place_canonical_market_order(
      '11111111-1111-4111-8111-111111111111','buy','1',
      '66666666-6666-4666-8666-666666666666'
    );
    RAISE EXCEPTION 'Market intake unexpectedly accepted a last-price-only quote';
  EXCEPTION WHEN SQLSTATE '0A000' THEN
    IF SQLERRM NOT LIKE 'Market intake disabled:%' THEN RAISE; END IF;
    v_market_rejected := true;
  END;
  IF NOT v_market_rejected
     OR EXISTS (SELECT 1 FROM public.canonical_demo_orders WHERE order_type='market')
     OR EXISTS (SELECT 1 FROM public.canonical_order_reservations r
                JOIN public.canonical_demo_orders o ON o.id=r.order_id
                WHERE o.order_type='market') THEN
    RAISE EXCEPTION 'Fail-closed Market intake invariant failed';
  END IF;

  v_result := public.place_canonical_limit_order(
    '11111111-1111-4111-8111-111111111111','buy','1','10',
    '44444444-4444-4444-8444-444444444444'
  );
  IF v_result->>'success' <> 'true' OR v_result->>'replayed' <> 'false' THEN
    RAISE EXCEPTION 'Limit order intake failed: %',v_result;
  END IF;
  v_order_id := (v_result->>'order_id')::uuid;

  v_replay := public.place_canonical_limit_order(
    '11111111-1111-4111-8111-111111111111','buy','1','10',
    '44444444-4444-4444-8444-444444444444'
  );
  IF v_replay->>'replayed' <> 'true' OR v_replay->>'order_id' <> v_order_id::text THEN
    RAISE EXCEPTION 'Idempotent replay failed: %',v_replay;
  END IF;

  v_summary := public.get_my_demo_wallet_summary();
  IF (v_summary->>'reserved_usdt')::numeric <> 10 OR (v_summary->>'available_usdt')::numeric <> 90 THEN
    RAISE EXCEPTION 'Reservation conservation failed: %',v_summary;
  END IF;

  v_result := public.cancel_canonical_limit_order(v_order_id);
  IF v_result->>'cancelled' <> 'true' OR (v_result->>'released_amount')::numeric <> 10 THEN
    RAISE EXCEPTION 'Limit cancellation/release failed: %',v_result;
  END IF;

  v_summary := public.get_my_demo_wallet_summary();
  IF (v_summary->>'reserved_usdt')::numeric <> 0 OR (v_summary->>'available_usdt')::numeric <> 100 THEN
    RAISE EXCEPTION 'Post-cancel wallet conservation failed: %',v_summary;
  END IF;

  SELECT count(*) INTO v_ledger_count FROM public.canonical_demo_ledger_entries;
  IF v_ledger_count <> 2 THEN
    RAISE EXCEPTION 'Expected reserve and release ledger entries, got %',v_ledger_count;
  END IF;
END $$;

RESET ROLE;

-- Append-only ledger must reject UPDATE and DELETE, including for the table owner.
DO $$
BEGIN
  BEGIN
    UPDATE public.canonical_demo_ledger_entries SET amount=0;
    RAISE EXCEPTION 'Ledger UPDATE unexpectedly succeeded';
  EXCEPTION WHEN SQLSTATE '55000' THEN NULL;
  END;
  BEGIN
    DELETE FROM public.canonical_demo_ledger_entries;
    RAISE EXCEPTION 'Ledger DELETE unexpectedly succeeded';
  EXCEPTION WHEN SQLSTATE '55000' THEN NULL;
  END;
END $$;

-- Unverified mappings must not be accepted for new quote evidence.
UPDATE public.canonical_provider_asset_mappings
SET status='disabled', reviewed_at=NULL
WHERE mapping_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

DO $$
BEGIN
  BEGIN
    INSERT INTO public.canonical_market_quotes(pair_id,mapping_id,price,provider,provider_asset_id,observed_at)
    VALUES (
      '11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
      11,'test-provider','btc-usdt',clock_timestamp()
    );
    RAISE EXCEPTION 'Quote with disabled mapping unexpectedly inserted';
  EXCEPTION WHEN SQLSTATE '23514' THEN NULL;
  END;
END $$;

\echo 'PASS: disposable canonical schema/RPC rehearsal'
