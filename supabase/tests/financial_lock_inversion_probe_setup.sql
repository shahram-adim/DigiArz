-- Synthetic lock-order primitive only. Disposable PostgreSQL CI database.
-- This is NOT a source-faithful replay of DigiArz RPCs or a Production schema.
DROP TABLE IF EXISTS public.digiarz_lock_probe_reservations;
DROP TABLE IF EXISTS public.digiarz_lock_probe_orders;
CREATE TABLE public.digiarz_lock_probe_orders(id integer PRIMARY KEY);
CREATE TABLE public.digiarz_lock_probe_reservations(order_id integer PRIMARY KEY REFERENCES public.digiarz_lock_probe_orders(id));
INSERT INTO public.digiarz_lock_probe_orders VALUES (1);
INSERT INTO public.digiarz_lock_probe_reservations VALUES (1);
