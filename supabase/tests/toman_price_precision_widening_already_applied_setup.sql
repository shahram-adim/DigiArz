-- Disposable-only simulation of Production's already-widened numeric schema.
-- Run after toman_price_precision_widening_setup.sql and before the migration.
ALTER TABLE public.market_toman_prices
  ALTER COLUMN price_toman TYPE numeric(40,22) USING price_toman::numeric(40,22),
  ALTER COLUMN bid_toman TYPE numeric(40,22) USING bid_toman::numeric(40,22),
  ALTER COLUMN ask_toman TYPE numeric(40,22) USING ask_toman::numeric(40,22),
  ALTER COLUMN high_24h_toman TYPE numeric(40,22) USING high_24h_toman::numeric(40,22),
  ALTER COLUMN low_24h_toman TYPE numeric(40,22) USING low_24h_toman::numeric(40,22);

ALTER TABLE public.market_toman_price_history
  ALTER COLUMN price_toman TYPE numeric(40,22) USING price_toman::numeric(40,22),
  ALTER COLUMN bid_toman TYPE numeric(40,22) USING bid_toman::numeric(40,22),
  ALTER COLUMN ask_toman TYPE numeric(40,22) USING ask_toman::numeric(40,22);
