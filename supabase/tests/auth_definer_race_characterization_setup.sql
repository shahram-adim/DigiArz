\set ON_ERROR_STOP on
DROP TABLE IF EXISTS public.race_orders CASCADE;
DROP TABLE IF EXISTS public.race_conditionals CASCADE;
DROP TABLE IF EXISTS public.race_refresh_control CASCADE;
DROP TABLE IF EXISTS public.race_profiles CASCADE;
CREATE TABLE public.race_profiles(user_id integer PRIMARY KEY,is_active boolean NOT NULL);
CREATE TABLE public.race_orders(id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,user_id integer NOT NULL,status text NOT NULL);
CREATE TABLE public.race_conditionals(id integer PRIMARY KEY,order_id integer NOT NULL,status text NOT NULL);
CREATE TABLE public.race_refresh_control(id boolean PRIMARY KEY CHECK(id),last_requested_at timestamptz);
INSERT INTO public.race_profiles VALUES(1,true);
INSERT INTO public.race_orders(user_id,status) VALUES(1,'pending');
INSERT INTO public.race_conditionals VALUES(1,1,'pending');
INSERT INTO public.race_refresh_control VALUES(true,NULL);
