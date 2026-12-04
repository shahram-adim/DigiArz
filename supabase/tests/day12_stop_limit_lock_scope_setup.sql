\set ON_ERROR_STOP on
DROP TABLE IF EXISTS public.day12_child_orders;
DROP TABLE IF EXISTS public.day12_conditional_orders;
DROP TABLE IF EXISTS public.day12_parent_orders;
CREATE TABLE public.day12_parent_orders(id integer PRIMARY KEY, status text NOT NULL);
CREATE TABLE public.day12_conditional_orders(id integer PRIMARY KEY, parent_id integer NOT NULL REFERENCES public.day12_parent_orders(id), child_id integer NOT NULL);
CREATE TABLE public.day12_child_orders(id integer PRIMARY KEY, status text NOT NULL);
INSERT INTO public.day12_parent_orders VALUES (1,'triggered');
INSERT INTO public.day12_child_orders VALUES (1,'open');
INSERT INTO public.day12_conditional_orders VALUES (1,1,1);
INSERT INTO public.day12_parent_orders VALUES (2,'triggered'), (3,'triggered');
INSERT INTO public.day12_child_orders VALUES (2,'open'), (3,'open');
INSERT INTO public.day12_conditional_orders VALUES (2,2,2), (3,3,3);
