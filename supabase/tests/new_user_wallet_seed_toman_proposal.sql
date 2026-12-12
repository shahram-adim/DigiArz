-- Isolated regression for the proposed new-user demo wallet seed.
-- Disposable PostgreSQL only. Mirrors the complete live function body,
-- changing ONLY balance_irr from 1,000,000,000 to 500,000,000.
\set ON_ERROR_STOP on

BEGIN;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    CREATE ROLE service_role NOLOGIN;
  END IF;
END $$;
CREATE SCHEMA auth;
CREATE TABLE auth.users (id uuid PRIMARY KEY, email text UNIQUE);
CREATE TABLE public.profiles (id uuid PRIMARY KEY, email text);
CREATE TABLE public.wallets (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id),
  balance_usdt numeric NOT NULL,
  balance_irr numeric NOT NULL
);

-- Pre-existing unrelated account: signup must never update it.
INSERT INTO public.profiles VALUES
 ('00000000-0000-0000-0000-000000000001','existing@example.test');
INSERT INTO public.wallets VALUES
 ('00000000-0000-0000-0000-000000000001', 77, 123456789);

-- Exact live Production function body; only the approved new-user IRR
-- seed value differs. SECURITY DEFINER and empty search_path are preserved.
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

ALTER FUNCTION public.new_user_setup() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.new_user_setup() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.new_user_setup() TO service_role;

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
  v_config text[];
  v_owner text;
  v_acl text;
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

  SELECT p.prosecdef,p.proconfig,pg_get_userbyid(p.proowner),p.proacl::text
    INTO v_secdef,v_config,v_owner,v_acl
  FROM pg_proc p
  WHERE p.oid='public.new_user_setup()'::regprocedure;

  IF NOT v_secdef OR v_config IS DISTINCT FROM ARRAY['search_path=""']::text[] THEN
    RAISE EXCEPTION 'SECURITY DEFINER/search_path contract changed: %, %',v_secdef,v_config;
  END IF;
  IF v_owner IS DISTINCT FROM 'postgres' THEN
    RAISE EXCEPTION 'unexpected function owner: %',v_owner;
  END IF;
  IF v_acl IS DISTINCT FROM '{postgres=X/postgres,service_role=X/postgres}' THEN
    RAISE EXCEPTION 'unexpected function ACL: %',v_acl;
  END IF;

  SELECT count(*) INTO v_trigger_count
  FROM pg_trigger t
  WHERE t.tgrelid='auth.users'::regclass
    AND t.tgname='on_auth_user_created'
    AND t.tgfoid='public.new_user_setup()'::regprocedure
    AND NOT t.tgisinternal;

  IF v_trigger_count <> 1 THEN
    RAISE EXCEPTION 'expected exactly one bound signup trigger, got %',v_trigger_count;
  END IF;
END $$;

-- The auth.users primary key rejects a repeated signup ID before firing
-- the trigger; verify no duplicate profile or wallet can be created.
DO $$
BEGIN
  BEGIN
    INSERT INTO auth.users VALUES
      ('00000000-0000-0000-0000-000000000002','new@example.test');
    RAISE EXCEPTION 'expected duplicate auth user rejection';
  EXCEPTION WHEN unique_violation THEN
    NULL;
  END;

  IF (SELECT count(*) FROM public.profiles WHERE id='00000000-0000-0000-0000-000000000002') <> 1
     OR (SELECT count(*) FROM public.wallets WHERE user_id='00000000-0000-0000-0000-000000000002') <> 1 THEN
    RAISE EXCEPTION 'duplicate signup changed profile/wallet cardinality';
  END IF;
END $$;

-- Force failure AFTER the profile insert but DURING the wallet insert.
-- The entire auth.users insert and trigger side effects must roll back.
CREATE FUNCTION public.reject_test_wallet_insert()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.user_id='00000000-0000-0000-0000-000000000003' THEN
    RAISE EXCEPTION 'intentional wallet insert failure';
  END IF;
  RETURN NEW;
END;
$$;
CREATE TRIGGER reject_test_wallet_insert
BEFORE INSERT ON public.wallets
FOR EACH ROW EXECUTE FUNCTION public.reject_test_wallet_insert();

DO $$
BEGIN
  BEGIN
    INSERT INTO auth.users VALUES
      ('00000000-0000-0000-0000-000000000003','rollback@example.test');
    RAISE EXCEPTION 'expected wallet insert failure did not occur';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'intentional wallet insert failure' THEN
      RAISE;
    END IF;
  END;

  IF EXISTS (SELECT 1 FROM auth.users WHERE id='00000000-0000-0000-0000-000000000003')
     OR EXISTS (SELECT 1 FROM profiles WHERE id='00000000-0000-0000-0000-000000000003')
     OR EXISTS (SELECT 1 FROM wallets WHERE user_id='00000000-0000-0000-0000-000000000003') THEN
    RAISE EXCEPTION 'failed signup left partial auth/profile/wallet state';
  END IF;
END $$;

ROLLBACK;
