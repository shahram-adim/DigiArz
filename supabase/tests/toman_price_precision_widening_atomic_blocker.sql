-- Disposable PostgreSQL atomicity fixture only.
-- This dependent view intentionally causes the second ALTER TABLE to fail,
-- after the first target table has been altered inside the migration transaction.
CREATE VIEW public.toman_history_precision_blocker AS
SELECT price_toman FROM public.market_toman_price_history;
