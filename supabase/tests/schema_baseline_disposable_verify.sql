DO $$
DECLARE
  table_count integer;
  routine_count integer;
  policy_count integer;
  trigger_count integer;
  view_count integer;
  sequence_count integer;
  owned_sequence_count integer;
  invoker_view_count integer;
BEGIN
  SELECT count(*) INTO table_count
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname IN ('public','private') AND c.relkind='r';
  SELECT count(*) INTO routine_count
  FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname IN ('public','private');
  SELECT count(*) INTO policy_count
  FROM pg_policy p JOIN pg_class c ON c.oid=p.polrelid
  JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname IN ('public','private');
  SELECT count(*) INTO trigger_count
  FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid
  JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname IN ('public','private') AND NOT t.tgisinternal;
  SELECT count(*) INTO view_count
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname IN ('public','private') AND c.relkind='v';
  SELECT count(*) INTO sequence_count
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname IN ('public','private') AND c.relkind='S';
  SELECT count(*) INTO owned_sequence_count
  FROM pg_depend d
  JOIN pg_class s ON s.oid=d.objid AND s.relkind='S'
  JOIN pg_namespace n ON n.oid=s.relnamespace
  WHERE n.nspname IN ('public','private')
    AND d.classid='pg_class'::regclass
    AND d.refclassid='pg_class'::regclass
    AND d.deptype='a';
  SELECT count(*) INTO invoker_view_count
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='public' AND c.relkind='v'
    AND c.reloptions @> ARRAY['security_invoker=true'];

  RAISE NOTICE 'schema replay counts: tables=%, routines=%, policies=%, triggers=%, views=%, sequences=%, owned_sequences=%, security_invoker_views=%',
    table_count,routine_count,policy_count,trigger_count,view_count,sequence_count,owned_sequence_count,invoker_view_count;

  IF table_count <> 36 OR routine_count <> 56 OR policy_count <> 21
     OR trigger_count <> 5 OR view_count <> 2 OR sequence_count <> 4
     OR owned_sequence_count <> 4 OR invoker_view_count <> 2 THEN
    RAISE EXCEPTION 'Disposable schema replay inventory mismatch';
  END IF;
END $$;
