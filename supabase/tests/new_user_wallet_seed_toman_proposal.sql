-- Isolated regression for the proposed new-user demo wallet seed.
-- Disposable PostgreSQL only. Mirrors the live trigger body, changing ONLY
-- balance_irr from 1,000,000,000 to the approved 500,000,000 (50m toman).
\set ON_ERROR_STOP on

BEGIN;
CREATE SCHEMA auth;
CREATE TABLE auth.users (id uuid PRIMARY KEY, email text UNIQUE);
CREATE TABLE public.profiles (id uuid PRIMARY KEY, email text);
CREATE TABLE public.wallets (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id),
  balance_usdt numeric NOT NULL,
  balance_irr numeric NOT NULL
);

-- Pre-existing unrelated account: the signup trigger must never update it.
INSERT INTO public.profiles VALUES
 ('00000000-0000-0000-0000-000000000001','existing@example.test');
INSERT INTO public.wallets VALUES
 ('00000000-0000-0000-0000-000000000001', 77, 123456789);

CREATE FUNCTION public.new_user_setup()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    INSERT INTO public.profiles (id, email)
    VALUES (NEW.id, NEW.email);

    INSERT INTO public.wallets (user_id, balance_usdt, balance_irr)
    VALUES (NEW.id, 200, 500000000);

    RETURN NEW;
END;
$function$;

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.new_user_setup();

DO $$
DECLARE
  v_usdt numeric;
  v_irr numeric;
  v_existing_usdt numeric;
  v_existing_irr numeric;
  v_secdef boolean;
  v_search_path text[];
  v_trigger_count integer;
BEGIN
  INSERT INTO auth.users VALUES
   ('00000000-0000-0000-0000-000000000002','new@example.test');

  SELECT balance_usdt,balance_irr INTO v_usdt,v_irr
  FROM public.wallets
  WHERE user_id='00000000-0000-0000-0000-000000000002';

  IF v_usdt IS DISTINCT FROM 200 OR v_irr IS DISTINCT FROM 500000000 THEN
    RAISE EXCEPTION 'new-user seed mismatch: %, %',v_usdt,v_irr;
  END IF;

  SELECT balance_usdt,balance_irr INTO v_existing_usdt,v_existing_irr
  FROM public.wallets
  WHERE user_id='00000000-0000-0000-0000-000000000001';

  IF v_existing_usdt IS DISTINCT FROM 77 OR v_existing_irr IS DISTINCT FROM 123456789 THEN
    RAISE EXCEPTION 'existing wallet was altered';
  END IF;

  SELECT p.prosecdef,p.proconfig INTO v_secdef,v_search_path
  FROM pg_proc p
  WHERE p.oid='public.new_user_setup()'::regprocedure;

  IF NOT v_secdef OR v_search_path IS DISTINCT FROM ARRAY['search_path=""']::text[] THEN
    RAISE EXCEPTION 'SECURITY DEFINER/search_path contract changed: %, %',v_secdef,v_search_path;
  END IF;

  SELECT count(*) INTO v_trigger_count
  FROM pg_trigger t
  WHERE t.tgrelid='auth.users'::regclass
    AND t.tgname='on_auth_user_created'
    AND NOT t.tgisinternal;

  IF v_trigger_count <> 1 THEN
    RAISE EXCEPTION 'expected exactly one signup trigger, got %',v_trigger_count;
  END IF;
END $$;

-- Force a profile insert collision. The failed AFTER INSERT trigger must roll
-- back the auth.users row as well; no partial signup/profile/wallet is allowed.
INSERT INTO public.profiles VALUES
 ('00000000-0000-0000-0000-000000000003','collision@example.test');

DO $$
BEGIN
  BEGIN
    INSERT INTO auth.users VALUES
      ('00000000-0000-0000-0000-000000000003','collision@example.test');
    RAISE EXCEPTION 'expected signup trigger failure did not occur';
  EXCEPTION WHEN unique_violation THEN
    NULL;
  END;

  IF EXISTS (SELECT 1 FROM auth.users WHERE id='00000000-0000-0000-0000-000000000003') THEN
    RAISE EXCEPTION 'failed signup left an auth.users row behind';
  END IF;
  IF EXISTS (SELECT 1 FROM wallets WHERE user_id='00000000-0000-0000-0000-000000000003') THEN
    RAISE EXCEPTION 'failed signup left a wallet behind';
  END IF;
END $$;

ROLLBACK;
