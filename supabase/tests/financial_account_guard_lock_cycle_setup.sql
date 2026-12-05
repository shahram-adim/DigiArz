-- Focused reproduction of the live account-guard lock edge.
-- Disposable PostgreSQL only; synthetic UUIDs and rows; not a full Production replay.
DROP TABLE IF EXISTS public.trades CASCADE;
DROP TABLE IF EXISTS public.order_reservations CASCADE;
DROP TABLE IF EXISTS public.orders CASCADE;
DROP TABLE IF EXISTS public.profiles CASCADE;
CREATE TABLE public.profiles(id uuid PRIMARY KEY, is_active boolean NOT NULL);
CREATE TABLE public.orders(id uuid PRIMARY KEY, user_id uuid NOT NULL REFERENCES public.profiles(id), status text NOT NULL);
CREATE TABLE public.order_reservations(order_id uuid PRIMARY KEY REFERENCES public.orders(id), user_id uuid NOT NULL REFERENCES public.profiles(id), status text NOT NULL);
CREATE TABLE public.trades(id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id uuid NOT NULL REFERENCES public.orders(id), user_id uuid NOT NULL REFERENCES public.profiles(id));
INSERT INTO public.profiles VALUES ('11111111-1111-4111-8111-111111111111', true);
INSERT INTO public.orders VALUES ('22222222-2222-4222-8222-222222222222','11111111-1111-4111-8111-111111111111','partially_filled');
INSERT INTO public.order_reservations VALUES ('22222222-2222-4222-8222-222222222222','11111111-1111-4111-8111-111111111111','reserved');
 

CREATE SCHEMA IF NOT EXISTS private;

-- Exact guard function body/lock target captured read-only from Production.
CREATE OR REPLACE FUNCTION private.guard_active_account_writes()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE v_active boolean;
BEGIN
  SELECT p.is_active INTO v_active
  FROM public.profiles p
  WHERE p.id = NEW.user_id
  FOR SHARE;
  IF COALESCE(v_active, false) IS NOT TRUE THEN
    RAISE EXCEPTION 'Account is inactive; reactivate the account before trading';
  END IF;
  RETURN NEW;
END;
$function$;
CREATE TRIGGER guard_active_account_trades
BEFORE INSERT ON public.trades
FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();

