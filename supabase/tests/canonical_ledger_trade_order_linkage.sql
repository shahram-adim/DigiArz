\set ON_ERROR_STOP on
DO $$
DECLARE
  v_trade_unique boolean;
  v_ledger_trade_order_fk boolean;
  v_trade_parent_side_fk boolean;
  v_trade_fee_requires_fill boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM pg_constraint c
    WHERE c.conrelid='public.canonical_demo_trades'::regclass
      AND c.contype='u'
      AND pg_get_constraintdef(c.oid) LIKE 'UNIQUE (id, order_id, user_id)%'
  ) INTO v_trade_unique;

  SELECT EXISTS (
    SELECT 1 FROM pg_constraint c
    WHERE c.conrelid='public.canonical_demo_trades'::regclass
      AND c.contype='f'
      AND pg_get_constraintdef(c.oid) LIKE 'FOREIGN KEY (order_id, user_id, pair_id, base_coingecko_id, side)%'
  ) INTO v_trade_parent_side_fk;

  SELECT EXISTS (
    SELECT 1 FROM pg_constraint c
    WHERE c.conrelid='public.canonical_demo_ledger_entries'::regclass
      AND c.contype='f'
      AND pg_get_constraintdef(c.oid) LIKE 'FOREIGN KEY (trade_id, order_id, user_id)%'
  ) INTO v_ledger_trade_order_fk;

  SELECT EXISTS (
    SELECT 1 FROM pg_constraint c
    WHERE c.conrelid='public.canonical_demo_ledger_entries'::regclass
      AND c.contype='c'
      AND pg_get_constraintdef(c.oid) LIKE '%entry_type%trade%fee%trade_id%'
  ) INTO v_trade_fee_requires_fill;

  IF NOT v_trade_unique OR NOT v_ledger_trade_order_fk OR NOT v_trade_parent_side_fk OR NOT v_trade_fee_requires_fill THEN
    RAISE EXCEPTION 'Trade/order linkage guard missing: trade unique %, ledger composite FK %, parent-side FK %, trade/fee fill CHECK %',
      v_trade_unique, v_ledger_trade_order_fk, v_trade_parent_side_fk, v_trade_fee_requires_fill;
  END IF;
END $$;
SELECT 'canonical ledger trade/order linkage constraints: PASS' AS result;
