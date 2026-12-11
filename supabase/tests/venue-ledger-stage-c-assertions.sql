-- TEST ONLY: assertions for disposable venue_fixture schema.
\set ON_ERROR_STOP on
\ir venue-ledger-stage-c-setup.sql
DO $$
DECLARE h text; r text; n integer; before_count integer;
BEGIN
 h:=encode(digest('immutable venue book evidence','sha256'),'hex');
 r:=venue_fixture.bind_review_intent('ord-1','idem-1','btc-usdt','btc','usdt','buy',0.01,
  'Gate.io','BTC_USDT',now()-interval '5 seconds',now()-interval '2 seconds',h,'policy-v1',now(),interval '60 seconds',1100);
 IF r<>'ready_for_review' THEN RAISE EXCEPTION 'valid binding failed'; END IF;
 IF (SELECT dispatchable OR submission_enabled FROM venue_fixture.intents WHERE order_id='ord-1') THEN RAISE EXCEPTION 'review plan became dispatchable'; END IF;
 BEGIN
  PERFORM venue_fixture.bind_review_intent('ord-2','idem-1','btc-usdt','btc','usdt','buy',0.01,'Gate.io','BTC_USDT',now(),now(),h,'policy-v1',now(),interval '60 seconds',1100);
  RAISE EXCEPTION 'duplicate idempotency key accepted';
 EXCEPTION WHEN unique_violation THEN NULL; END;
 BEGIN
  PERFORM venue_fixture.bind_review_intent('ord-stale','idem-stale','btc-usdt','btc','usdt','buy',0.01,'Gate.io','BTC_USDT',now()-interval '2 minutes',now(),h,'policy-v1',now(),interval '60 seconds',1100);
  RAISE EXCEPTION 'stale evidence accepted';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'venue_evidence_stale_future_or_missing' THEN RAISE; END IF; END;
 BEGIN
  PERFORM venue_fixture.bind_review_intent('ord-future','idem-future','btc-usdt','btc','usdt','buy',0.01,'Gate.io','BTC_USDT',now()+interval '1 second',now(),h,'policy-v1',now(),interval '60 seconds',1100);
  RAISE EXCEPTION 'future evidence accepted';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'venue_evidence_stale_future_or_missing' THEN RAISE; END IF; END;
 PERFORM venue_fixture.apply_fill('ord-1',1,0.004,400,100000,0.4,h);
 PERFORM venue_fixture.apply_fill('ord-1',2,0.006,600,100000,0.6,h);
 SELECT count(*) INTO n FROM venue_fixture.fills WHERE order_id='ord-1';
 IF n<>2 THEN RAISE EXCEPTION 'expected two fills'; END IF;
 IF (SELECT filled_base FROM venue_fixture.intents WHERE order_id='ord-1')<>0.01 THEN RAISE EXCEPTION 'base fill total mismatch'; END IF;
 IF (SELECT filled_quote FROM venue_fixture.intents WHERE order_id='ord-1')<>1000 THEN RAISE EXCEPTION 'quote fill total mismatch'; END IF;
 IF (SELECT fee_paid FROM venue_fixture.intents WHERE order_id='ord-1')<>1 THEN RAISE EXCEPTION 'fee total mismatch'; END IF;
 IF (SELECT consumed_amount FROM venue_fixture.intents WHERE order_id='ord-1')<>1001 THEN RAISE EXCEPTION 'consumed total mismatch'; END IF;
 PERFORM venue_fixture.bind_review_intent('ord-3','idem-3','sol-usdt','sol','usdt','buy',0.01,
  'Gate.io','SOL_USDT',now()-interval '1 second',now()-interval '1 second',h,'policy-v1',now(),interval '60 seconds',1100);
 PERFORM venue_fixture.apply_fill('ord-3',1,0.009,900,100000,0.9,h);
 SELECT count(*) INTO before_count FROM venue_fixture.fills WHERE order_id='ord-3';
 BEGIN
  PERFORM venue_fixture.apply_fill('ord-3',2,0.002,200,100000,0.2,h);
  RAISE EXCEPTION 'overfill accepted';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'fill_exceeds_requested_base' THEN RAISE; END IF; END;
 IF (SELECT count(*) FROM venue_fixture.fills WHERE order_id='ord-3')<>before_count THEN RAISE EXCEPTION 'rejected overfill mutated fixture'; END IF;
 PERFORM venue_fixture.bind_review_intent('ord-2','idem-2','eth-usdt','eth','usdt','buy',1,
  'Gate.io','ETH_USDT',now()-interval '1 second',now()-interval '1 second',h,'policy-v1',now(),interval '60 seconds',200);
 SELECT count(*) INTO before_count FROM venue_fixture.fills WHERE order_id='ord-2';
 BEGIN
  PERFORM venue_fixture.apply_fill('ord-2',1,0.1,10,100,0.01,repeat('0',64));
  RAISE EXCEPTION 'wrong snapshot hash accepted';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'fill_snapshot_hash_mismatch' THEN RAISE; END IF; END;
 IF (SELECT count(*) FROM venue_fixture.fills WHERE order_id='ord-2')<>before_count THEN RAISE EXCEPTION 'failed fill mutated fixture'; END IF;
 IF (SELECT venue_fixture.release_remainder('ord-2'))<>200 THEN RAISE EXCEPTION 'reservation remainder mismatch'; END IF;
 IF (SELECT reserved_amount-consumed_amount-released_amount FROM venue_fixture.intents WHERE order_id='ord-2')<>0 THEN RAISE EXCEPTION 'reservation conservation failed'; END IF;
 PERFORM venue_fixture.bind_review_intent('ord-sell','idem-sell','ada-usdt','ada','usdt','sell',2,
  'Gate.io','ADA_USDT',now()-interval '1 second',now()-interval '1 second',h,'policy-v1',now(),interval '60 seconds',2);
 PERFORM venue_fixture.apply_fill('ord-sell',1,0.4,40,100,0.04,h);
 PERFORM venue_fixture.apply_fill('ord-sell',2,0.6,60,100,0.06,h);
 IF (SELECT filled_base FROM venue_fixture.intents WHERE order_id='ord-sell')<>1 THEN RAISE EXCEPTION 'sell base fill total mismatch'; END IF;
 IF (SELECT filled_quote FROM venue_fixture.intents WHERE order_id='ord-sell')<>100 THEN RAISE EXCEPTION 'sell quote proceeds mismatch'; END IF;
 IF (SELECT fee_paid FROM venue_fixture.intents WHERE order_id='ord-sell')<>0.1 THEN RAISE EXCEPTION 'sell quote fee mismatch'; END IF;
 IF (SELECT consumed_amount FROM venue_fixture.intents WHERE order_id='ord-sell')<>1 THEN RAISE EXCEPTION 'sell base reservation consumption mismatch'; END IF;
 IF (SELECT venue_fixture.release_remainder('ord-sell'))<>1 THEN RAISE EXCEPTION 'sell base reservation remainder mismatch'; END IF;
 IF (SELECT reserved_amount-consumed_amount-released_amount FROM venue_fixture.intents WHERE order_id='ord-sell')<>0 THEN RAISE EXCEPTION 'sell reservation conservation failed'; END IF;
 BEGIN
  INSERT INTO venue_fixture.fills VALUES('ord-1',1,0.001,100,100000,0.1,h,now());
  RAISE EXCEPTION 'duplicate fill index accepted';
 EXCEPTION WHEN unique_violation THEN NULL; END;
END $$;
SELECT 'Stage C disposable venue evidence and accounting assertions passed.' AS result;
