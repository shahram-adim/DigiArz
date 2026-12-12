\set ON_ERROR_STOP on
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,quote_asset,display_symbol)
VALUES ('11111111-1111-4111-8111-111111111111','asset-alpha','USDT','ALPHA/USDT')
ON CONFLICT (pair_id) DO NOTHING;

-- Runs only after canonical_pair_schema_verify.sql in disposable PostgreSQL.
-- The queue has no client grants/policies; only a future least-privilege worker may claim rows.
DO $$
DECLARE
  v_order uuid := '99999999-9999-4999-8999-999999999991';
  v_user uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  v_pair uuid := '11111111-1111-4111-8111-111111111111';
  v_job uuid;
  v_token uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01';
  v_token2 uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02';
  v_attempts integer;
  v_status text;
  v_rows integer;
  v_current_token uuid;
BEGIN
  INSERT INTO public.canonical_demo_orders(
    id,user_id,pair_id,base_coingecko_id,side,order_type,amount,
    remaining_amount,status,idempotency_key
  ) VALUES (
    v_order,v_user,v_pair,'asset-alpha','buy','market',1,1,'pending',
    '99999999-9999-4999-8999-999999999992'
  );

  INSERT INTO public.canonical_order_outbox(order_id,user_id,event_key)
  VALUES (v_order,v_user,'canonical-market-order:'||v_order::text)
  RETURNING id INTO v_job;

  -- Duplicate delivery/intake cannot enqueue a second event for this order.
  BEGIN
    INSERT INTO public.canonical_order_outbox(order_id,user_id,event_key)
    VALUES (v_order,v_user,'duplicate:'||v_order::text);
    RAISE EXCEPTION 'Duplicate outbox row for one order unexpectedly accepted';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  -- Claim one pending job using the same short-lease / SKIP LOCKED shape
  -- intended for the future worker. This is a SQL rehearsal, not a worker.
  WITH candidate AS (
    SELECT id
      FROM public.canonical_order_outbox
     WHERE id=v_job AND status='pending' AND available_at <= now()
     ORDER BY available_at,created_at,id
     FOR UPDATE SKIP LOCKED
     LIMIT 1
  )
  UPDATE public.canonical_order_outbox q
     SET status='leased', attempts=q.attempts+1,
         lease_token=v_token, lease_until=now()+interval '30 seconds',
         updated_at=now()
    FROM candidate c
   WHERE q.id=c.id
  RETURNING q.attempts INTO v_attempts;
  IF v_attempts <> 1 THEN RAISE EXCEPTION 'Initial claim did not increment attempts exactly once'; END IF;

  -- Simulate worker crash: expired lease can be reclaimed with a fresh token.
  UPDATE public.canonical_order_outbox
     SET lease_until=now()-interval '1 second'
   WHERE id=v_job AND status='leased' AND lease_token=v_token;

  WITH candidate AS (
    SELECT id
      FROM public.canonical_order_outbox
     WHERE id=v_job AND status='leased' AND lease_until < now() AND attempts < max_attempts
     ORDER BY lease_until,id
     FOR UPDATE SKIP LOCKED
     LIMIT 1
  )
  UPDATE public.canonical_order_outbox q
     SET attempts=q.attempts+1, lease_token=v_token2,
         lease_until=now()+interval '30 seconds', updated_at=now()
    FROM candidate c
   WHERE q.id=c.id
  RETURNING q.attempts INTO v_attempts;
  IF v_attempts <> 2 THEN RAISE EXCEPTION 'Expired lease was not safely reclaimed'; END IF;

  -- Fencing: the previous worker's stale token must not complete the reclaimed job.
  UPDATE public.canonical_order_outbox
     SET status='completed',lease_token=NULL,lease_until=NULL,
         completed_at=now(),updated_at=now()
   WHERE id=v_job AND status='leased' AND lease_token=v_token;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'Stale worker token unexpectedly completed a reclaimed job'; END IF;

  SELECT status,lease_token INTO v_status,v_current_token
    FROM public.canonical_order_outbox WHERE id=v_job;
  IF v_status <> 'leased' OR v_current_token <> v_token2 THEN
    RAISE EXCEPTION 'Stale worker attempt changed the current lease';
  END IF;

  -- Only the current lease token may complete the job.
  UPDATE public.canonical_order_outbox
     SET status='completed',lease_token=NULL,lease_until=NULL,
         completed_at=now(),updated_at=now()
   WHERE id=v_job AND status='leased' AND lease_token=v_token2;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 1 THEN RAISE EXCEPTION 'Current lease token could not complete its job'; END IF;

  SELECT status INTO v_status FROM public.canonical_order_outbox WHERE id=v_job;
  IF v_status <> 'completed' THEN RAISE EXCEPTION 'Worker completion did not persist'; END IF;

  -- Client roles cannot inspect or mutate the worker queue.
  IF has_table_privilege('authenticated','public.canonical_order_outbox','SELECT')
     OR has_table_privilege('authenticated','public.canonical_order_outbox','INSERT')
     OR has_table_privilege('anon','public.canonical_order_outbox','SELECT') THEN
    RAISE EXCEPTION 'Client role unexpectedly has canonical outbox privileges';
  END IF;
END $$;


-- Bounded retry/dead-letter rehearsal: an exhausted job is never claimed again,
-- and dead-lettering itself has no accounting side effects.
DO $$
DECLARE
  v_order uuid := '99999999-9999-4999-8999-999999999993';
  v_user uuid := 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  v_pair uuid := '11111111-1111-4111-8111-111111111111';
  v_job uuid;
  v_claimed uuid;
  v_status text;
  v_attempts integer;
  v_ledger_count integer;
  v_wallet_count integer;
  v_ledger_before integer;
  v_wallet_before integer;
BEGIN
  INSERT INTO public.canonical_demo_orders(
    id,user_id,pair_id,base_coingecko_id,side,order_type,amount,
    remaining_amount,status,idempotency_key
  ) VALUES (
    v_order,v_user,v_pair,'asset-alpha','buy','market',1,1,'pending',
    '99999999-9999-4999-8999-999999999994'
  );
  INSERT INTO public.canonical_order_outbox(
    order_id,user_id,event_key,attempts,max_attempts
  ) VALUES (
    v_order,v_user,'canonical-market-order:dead-letter:'||v_order::text,8,8
  ) RETURNING id INTO v_job;

  -- Exhausted jobs must be excluded from claim selection.
  WITH candidate AS (
    SELECT id
      FROM public.canonical_order_outbox
     WHERE id=v_job AND status='pending' AND available_at <= now()
       AND attempts < max_attempts
     ORDER BY available_at,created_at,id
     FOR UPDATE SKIP LOCKED
     LIMIT 1
  )
  UPDATE public.canonical_order_outbox q
     SET status='leased',attempts=q.attempts+1,
         lease_token=gen_random_uuid(),lease_until=now()+interval '30 seconds',
         updated_at=now()
    FROM candidate c
   WHERE q.id=c.id
  RETURNING q.id INTO v_claimed;
  IF v_claimed IS NOT NULL THEN
    RAISE EXCEPTION 'Exhausted retry job was unexpectedly claimable';
  END IF;

  -- Snapshot existing accounting rows for this fixture user before the transition;
  -- other rehearsal fixtures may legitimately have already created wallet rows.
  SELECT count(*) INTO v_ledger_before
    FROM public.canonical_demo_ledger_entries WHERE user_id=v_user;
  SELECT count(*) INTO v_wallet_before
    FROM public.canonical_demo_wallets WHERE user_id=v_user;

  UPDATE public.canonical_order_outbox
     SET status='dead_letter',updated_at=now(),
         last_error='retry budget exhausted in disposable rehearsal'
   WHERE id=v_job AND status='pending' AND attempts >= max_attempts;
  IF NOT FOUND THEN RAISE EXCEPTION 'Exhausted job did not enter dead-letter state'; END IF;

  SELECT status,attempts INTO v_status,v_attempts
    FROM public.canonical_order_outbox WHERE id=v_job;
  IF v_status <> 'dead_letter' OR v_attempts <> 8 THEN
    RAISE EXCEPTION 'Dead-letter state or bounded attempt count was not preserved';
  END IF;

  SELECT count(*) INTO v_ledger_count
    FROM public.canonical_demo_ledger_entries WHERE user_id=v_user;
  SELECT count(*) INTO v_wallet_count
    FROM public.canonical_demo_wallets WHERE user_id=v_user;
  IF v_ledger_count <> v_ledger_before OR v_wallet_count <> v_wallet_before THEN
    RAISE EXCEPTION 'Dead-letter transition unexpectedly changed wallet/accounting state';
  END IF;
END $$;



-- An exhausted worker that crashes on its final lease must not remain leased forever.
-- The reaper transition must fence the expired lease and clear its token atomically.
DO $$
DECLARE
  v_order uuid := '99999999-9999-4999-8999-999999999995';
  v_user uuid := 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
  v_pair uuid := '11111111-1111-4111-8111-111111111111';
  v_job uuid;
  v_token uuid := 'cccccccc-cccc-4ccc-8ccc-cccccccccc01';
  v_rows integer;
  v_status text;
  v_attempts integer;
  v_lease_token uuid;
  v_lease_until timestamptz;
BEGIN
  INSERT INTO public.canonical_demo_orders(
    id,user_id,pair_id,base_coingecko_id,side,order_type,amount,
    remaining_amount,status,idempotency_key
  ) VALUES (
    v_order,v_user,v_pair,'asset-alpha','buy','market',1,1,'pending',
    '99999999-9999-4999-8999-999999999996'
  );
  INSERT INTO public.canonical_order_outbox(
    order_id,user_id,event_key,status,attempts,max_attempts,lease_token,lease_until
  ) VALUES (
    v_order,v_user,'canonical-market-order:expired-final-lease:'||v_order::text,
    'leased',8,8,v_token,now()-interval '1 second'
  ) RETURNING id INTO v_job;

  UPDATE public.canonical_order_outbox
     SET status='dead_letter',lease_token=NULL,lease_until=NULL,
         last_error='final lease expired; retry budget exhausted',
         updated_at=clock_timestamp()
   WHERE id=v_job
     AND status='leased'
     AND lease_until < clock_timestamp()
     AND attempts >= max_attempts
     AND lease_token=v_token;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 1 THEN
    RAISE EXCEPTION 'Expired final lease did not transition to dead-letter';
  END IF;

  SELECT status,attempts,lease_token,lease_until
    INTO v_status,v_attempts,v_lease_token,v_lease_until
    FROM public.canonical_order_outbox WHERE id=v_job;
  IF v_status <> 'dead_letter' OR v_attempts <> 8
     OR v_lease_token IS NOT NULL OR v_lease_until IS NOT NULL THEN
    RAISE EXCEPTION 'Expired final lease retained an invalid lease state';
  END IF;

  -- A stale final-lease token cannot resurrect or complete a dead-letter row.
  UPDATE public.canonical_order_outbox
     SET status='completed',lease_token=NULL,lease_until=NULL,
         completed_at=clock_timestamp(),updated_at=clock_timestamp()
   WHERE id=v_job AND status='leased' AND lease_token=v_token;
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'Stale final-lease token changed a dead-letter row';
  END IF;
END $$;

-- Invalid lifecycle combinations must fail closed.
DO $$
DECLARE
  v_order uuid := '99999999-9999-4999-8999-999999999991';
  v_user uuid := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
BEGIN
  BEGIN
    INSERT INTO public.canonical_order_outbox(order_id,user_id,event_key,status)
    VALUES (v_order,v_user,'invalid-leased-state','leased');
    RAISE EXCEPTION 'Leased row without lease token unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END $$;
